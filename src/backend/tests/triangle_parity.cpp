// Backend fixture for the triangle primitive forward (TS-3): synthetic
// triangle soup projected -> tile-binned -> rasterized on the GPU, compared
// against a CPU reference that brute-forces ray-triangle intersection per
// pixel. Self-contained: the launchers are Vulkan-only for now (the CUDA
// instantiations are the parity card's), so the CPU reference IS the
// reference. Scene shrunk per the card's fallback (CPU is O(px x tris)):
// N=300, 160x120, 1 PINHOLE camera, DistNone, SH degree 0.
//
// Tolerance: |d| <= 5e-3 + 2e-3 |ref|, violations capped at 1% (borderline
// hit/miss flips at triangle edges -- projection_parity precedent, widened
// for the shrunken scene). Run: ./triangle_parity (Vulkan build).

#include <backend/tests/DistortionFixture.h>
#include <engine/TriangleKernels.h>
#include <kernels/tile/IntersectTile.cuh>

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <random>
#include <stdexcept>
#include <vector>

using backend::MemcpyKind;

static constexpr int64_t N = 300;
static constexpr uint32_t C = 1;
static constexpr uint32_t W = 160, H = 120;
static constexpr int NUM_SH = 15;  // row exists; the fixture renders degree 0

template <typename T>
T* upload(const std::vector<T>& host) {
    T* d = (T*)backend::device_malloc(host.size() * sizeof(T));
    backend::memcpy_sync(d, host.data(), host.size() * sizeof(T),
                         MemcpyKind::HostToDevice);
    return d;
}

template <size_t R>
BufferView<(int)R> ttv(const void* p, const int64_t (&shape)[R]) {
    return BufferView<(int)R>(p, 4, shape);
}

int check_error() {
    if (const char* err = backend::last_error()) {
        std::fprintf(stderr, "backend error: %s\n", err);
        return 1;
    }
    return 0;
}

// ---------------------------------------------------------------------------
// CPU reference: plain-float ports of the triangle device math and the
// projection cull chain; compositing order follows the GPU's tile-sort key
// (per-splat sorting depth), not per-pixel hit t.
// ---------------------------------------------------------------------------
namespace cpu_ref {

struct V3 {
    float x, y, z;
};
V3 operator+(V3 a, V3 b) { return {a.x + b.x, a.y + b.y, a.z + b.z}; }
V3 operator-(V3 a, V3 b) { return {a.x - b.x, a.y - b.y, a.z - b.z}; }
V3 operator-(V3 a) { return {-a.x, -a.y, -a.z}; }
V3 operator*(V3 a, float s) { return {a.x * s, a.y * s, a.z * s}; }
float dot(V3 a, V3 b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
float len(V3 a) { return std::sqrt(dot(a, a)); }
V3 cross(V3 a, V3 b) {
    return {a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x};
}
V3 normalize(V3 a) {
    float l = len(a);
    return l > 0.0f ? a * (1.0f / l) : V3{0.0f, 0.0f, 0.0f};
}
// mul(M, v): matrix times column vector, M stored row-major.
V3 mul3(const float M[3][3], V3 v) {
    return {M[0][0] * v.x + M[0][1] * v.y + M[0][2] * v.z,
            M[1][0] * v.x + M[1][1] * v.y + M[1][2] * v.z,
            M[2][0] * v.x + M[2][1] * v.y + M[2][2] * v.z};
}
// mul(v, R) with R row-major: the row-vector times matrix the shader uses for
// ray_o / ray_d / undo_transform_ray_d's inputs.
V3 rmul(const float R[3][3], V3 v) {
    return {R[0][0] * v.x + R[1][0] * v.y + R[2][0] * v.z,
            R[0][1] * v.x + R[1][1] * v.y + R[2][1] * v.z,
            R[0][2] * v.x + R[1][2] * v.y + R[2][2] * v.z};
}

// normalized_quat_to_rotmat (projection_utils.slang:76), normalize included.
void quat_to_rotmat(const float q[4], float M[3][3]) {
    float w = q[0], x = q[1], y = q[2], z = q[3];
    float n = std::sqrt(w * w + x * x + y * y + z * z);
    if (n > 0.0f) {
        w /= n; x /= n; y /= n; z /= n;
    }
    float x2 = x * x, y2 = y * y, z2 = z * z;
    float xy = x * y, xz = x * z, yz = y * z;
    float wx = w * x, wy = w * y, wz = w * z;
    M[0][0] = 1.f - 2.f * (y2 + z2); M[0][1] = 2.f * (xy - wz); M[0][2] = 2.f * (xz + wy);
    M[1][0] = 2.f * (xy + wz);       M[1][1] = 1.f - 2.f * (x2 + z2); M[1][2] = 2.f * (yz - wx);
    M[2][0] = 2.f * (xz - wy);       M[2][1] = 2.f * (yz + wx);       M[2][2] = 1.f - 2.f * (x2 + y2);
}

// ray_triangle_intersection_uvt, verbatim port.
bool ray_tri(V3 ray_o, V3 ray_d, const V3 verts[3], float& u, float& v,
             float& t) {
    V3 v1v0 = verts[1] - verts[0];
    V3 v2v0 = verts[2] - verts[0];
    V3 rov0 = ray_o - verts[0];
    V3 n = cross(v1v0, v2v0);
    V3 q = cross(rov0, ray_d);
    float d = 1.0f / dot(ray_d, n);
    u = d * dot(-q, v2v0);
    v = d * dot(q, v1v0);
    t = d * dot(-n, rov0);
    return (u >= 0.0f && v >= 0.0f && (u + v) <= 1.0f && t >= 0.0f);
}

// evaluate_alpha_opaque_triangle's hardness curve, given the hit's (u, v).
float alpha_curve(float u, float v, const float hardness[2]) {
    float opac = std::min(std::min(u, v),
                          std::sqrt(0.5f) * (1.0f - u - v)) *
                 (2.0f + std::sqrt(2.0f));
    float h = std::clamp(hardness[1], 0.0f, 0.9999f);
    float w = 1.0f - std::pow(1.0f - opac, 1.0f / (1.0f - h));
    float o = hardness[0];
    return opac < 0.0f ? 0.0f : std::min(o * w, 0.995f);
}

struct Tri {
    V3 verts[3];
    float hardness[2];
    V3 rgbs[3];
    float sort_depth;  // get_sorting_depth of the vertex centroid (PINHOLE: z)
    bool visible;      // passed the projection's cull chain
};

}  // namespace cpu_ref

int main() {
    // --- deterministic inputs (render_parity's distributions, triangle-scaled)
    std::mt19937 rng(123456u);
    auto uf = [&](float lo, float hi) {
        return lo + (hi - lo) * (float)(rng() & 0xffffff) / 16777215.0f;
    };
    std::vector<float> means(N * 3), quats(N * 4), scales(N * 3), opac(N),
        dc(N * 3), sh(N * NUM_SH * 3), hardness(N * 2), ch(N * 6);
    for (int64_t i = 0; i < N; i++) {
        for (int k = 0; k < 3; k++) means[3 * i + k] = uf(-1.2f, 1.2f);
        means[3 * i + 2] = uf(-1.f, 5.f);
        float qn = 0.f;
        for (int k = 0; k < 4; k++) {
            quats[4 * i + k] = uf(-1.f, 1.f);
            qn += quats[4 * i + k] * quats[4 * i + k];
        }
        if (qn < 1e-6f) quats[4 * i] = 1.f;
        for (int k = 0; k < 2; k++) scales[3 * i + k] = uf(-2.2f, -0.8f);
        scales[3 * i + 2] = uf(-0.8f, 0.8f);
        opac[i] = 0.0f;  // unused by the triangle path
        for (int k = 0; k < 3; k++) dc[3 * i + k] = uf(-0.2f, 1.0f);
        for (int k = 0; k < NUM_SH * 3; k++) sh[i * NUM_SH * 3 + k] = 0.0f;
        hardness[2 * i] = uf(0.35f, 0.99f);
        hardness[2 * i + 1] = uf(0.0f, 0.85f);
        for (int k = 0; k < 6; k++) ch[6 * i + k] = uf(-0.25f, 0.25f);
    }

    // Camera: identity + z-offset (as render_parity's first camera). Row-major
    // [R|t]; intrinsics (fx, fy, cx, cy) for the 160x120 image.
    std::vector<float> vm = {1, 0, 0, 0,  0, 1, 0, 0,
                             0, 0, 1, 4,  0, 0, 0, 1};
    std::vector<float> intr = {140, 142, 80, 60};
    std::vector<float> dist = dist_fixture::distortion_rows(C);
    const int tier = dist_fixture::kTiers[0][0];  // DistNone

    float* d_means = upload(means);
    float* d_quats = upload(quats);
    float* d_scales = upload(scales);
    float* d_opac = upload(opac);
    float* d_dc = upload(dc);
    float* d_sh = upload(sh);
    float* d_hardness = upload(hardness);
    float* d_ch = upload(ch);
    float* d_vm = upload(vm);
    float* d_intr = upload(intr);
    float* d_dist = upload(dist);

    std::vector<DeviceTensorFloat2D> in_splats = {
        DeviceTensorFloat2D(ttv(d_means, {N, 3, 1})),
        DeviceTensorFloat2D(ttv(d_quats, {N, 4, 1})),
        DeviceTensorFloat2D(ttv(d_scales, {N, 3, 1})),
        DeviceTensorFloat2D(ttv(d_opac, {N, 1, 1})),
        DeviceTensorFloat2D(ttv(d_dc, {N, 3, 1})),
        DeviceTensorFloat2D(ttv(d_sh, {N, NUM_SH * 3, 1})),
        DeviceTensorFloat2D(ttv(d_hardness, {N, 2, 1})),
        DeviceTensorFloat2D(ttv(d_ch, {N, 6, 1})),
    };
    std::vector<DeviceTensorFloat2D> in_splats6(in_splats.begin(),
                                                in_splats.begin() + 6);

    auto dist_tv = ttv(d_dist + dist_fixture::row_offset(tier, C),
                       {(int64_t)C, kCameraDistortionParams});

    // --- projection ---
    auto [aabb_2d, depths_2d, splats_s] = projection_triangle_forward(
        N, ColorBasis{0, 0}, in_splats, ttv(d_vm, {(int64_t)C, 4, 4}),
        ttv(d_intr, {(int64_t)C, 4}), W, H, "PINHOLE",
        dist_fixture::kTierNames[tier], dist_tv, std::nullopt, std::nullopt,
        0, 32, 0);
    backend::device_synchronize();
    if (check_error()) return 1;

    // --- tile intersection: AABB-only binning (no ellipse, no footprint) ---
    int macro_log2 = kMacroLog2Default;
    ProjEllipseView ellipse{};
    FootprintView footprint{};
    auto intersections = do_intersect_tile_generic(
        aabb_2d, DeviceTensorFloat2D(depths_2d), ellipse, footprint, C,
        ttv(d_intr, {(int64_t)C, 4}), W, H,
        /*image_ids=*/nullptr, /*tile_active=*/nullptr, macro_log2);
    auto& flatten_ids = std::get<1>(intersections);
    auto& tile_offsets = std::get<2>(intersections);
    backend::device_synchronize();
    if (check_error()) return 1;

    // --- rasterization forward (RGB_DN renders, linear depth, no median) ---
    SplatScoreRender sr{};
    auto [renders, render_Ts, last_ids, distortions, render_median] =
        rasterize_to_pixels_triangle_fwd(
            N, in_splats, splats_s, DeviceVector<int32_t>(),
            ttv(d_vm, {(int64_t)C, 4, 4}), ttv(d_intr, {(int64_t)C, 4}),
            "PINHOLE", dist_fixture::kTierNames[tier], dist_tv, aabb_2d, W, H,
            tile_offsets, flatten_ids, macro_log2, DistortionType::None,
            false, true, sr);
    backend::device_synchronize();
    if (check_error()) return 1;
    (void)last_ids;
    (void)distortions;
    (void)render_median;

    const int64_t n_pix = (int64_t)C * H * W;
    std::vector<float> gpu_rgb(n_pix * 3), gpu_depth(n_pix), gpu_T(n_pix),
        gpu_normal(n_pix * 3);
    backend::memcpy_sync(gpu_rgb.data(), (const float*)std::get<0>(renders).data_ptr(),
                         n_pix * 3 * 4, MemcpyKind::DeviceToHost);
    backend::memcpy_sync(gpu_depth.data(), std::get<1>(renders).data_ptr(),
                         n_pix * 4, MemcpyKind::DeviceToHost);
    backend::memcpy_sync(gpu_T.data(), render_Ts.data_ptr(), n_pix * 4,
                         MemcpyKind::DeviceToHost);
    backend::memcpy_sync(gpu_normal.data(),
                         (const float*)std::get<2>(renders).data_ptr(),
                         n_pix * 3 * 4, MemcpyKind::DeviceToHost);

    // --- CPU reference ---
    using namespace cpu_ref;
    const float fx = intr[0], fy = intr[1], cx = intr[2], cy = intr[3];
    float Rm[3][3], tv[3];
    for (int r = 0; r < 3; r++) {
        for (int c = 0; c < 3; c++) Rm[r][c] = vm[4 * r + c];
        tv[r] = vm[4 * r + 3];
    }

    std::vector<Tri> tris(N);
    for (int64_t i = 0; i < N; i++) {
        Tri& tr = tris[i];
        V3 mean{means[3 * i], means[3 * i + 1], means[3 * i + 2]};
        float q[4] = {quats[4 * i], quats[4 * i + 1], quats[4 * i + 2],
                      quats[4 * i + 3]};
        V3 scale{scales[3 * i], scales[3 * i + 1], scales[3 * i + 2]};
        tr.hardness[0] = hardness[2 * i];
        tr.hardness[1] = hardness[2 * i + 1];

        // map_opaque_triangle (the parked-scale trick verbatim).
        float M[3][3];
        quat_to_rotmat(q, M);
        float sx = std::exp(scale.x), sy = std::exp(scale.y);
        float sz = scale.z - 0.5f * (scale.x + scale.y);
        V3 local[3] = {{sx, 0.0f, 0.0f},
                       {sx * (-0.5f + sz), sy, 0.0f},
                       {sx * (-0.5f - sz), -sy, 0.0f}};
        for (int k = 0; k < 3; k++) tr.verts[k] = mul3(M, local[k]) + mean;

        // The projection's cull chain for PINHOLE + DistNone.
        tr.visible = true;
        V3 mean_c = mul3(Rm, mean) + V3{tv[0], tv[1], tv[2]};
        if (mean_c.z < 0.0f || mean_c.z > 1e30f) tr.visible = false;
        V3 vert_c[3];
        for (int k = 0; k < 3; k++) {
            vert_c[k] = mul3(Rm, tr.verts[k]) + V3{tv[0], tv[1], tv[2]};
            if (vert_c[k].z < 0.0f || vert_c[k].z > 1e30f) tr.visible = false;
        }
        if (tr.visible) {
            V3 uv[3];
            for (int k = 0; k < 3; k++)
                uv[k] = V3{fx * vert_c[k].x / vert_c[k].z + cx,
                           fy * vert_c[k].y / vert_c[k].z + cy, 0.0f};
            // Tight bbox + the hardness.y offset, verbatim from upstream.
            V3 e0 = uv[1] - uv[0], e1 = uv[2] - uv[1], e2 = uv[0] - uv[2];
            float dmax = std::fabs(e0.x * e1.y - e0.y * e1.x) /
                         (len(e0) + len(e1) + len(e2));
            float offset =
                (1.0f / (1.0f - std::exp2(-1.0f / (1.0f - tr.hardness[1]))) -
                 1.0f) *
                dmax;
            float xmax = std::max({uv[0].x, uv[1].x, uv[2].x}) + offset;
            float xmin = std::min({uv[0].x, uv[1].x, uv[2].x}) - offset;
            float ymax = std::max({uv[0].y, uv[1].y, uv[2].y}) + offset;
            float ymin = std::min({uv[0].y, uv[1].y, uv[2].y}) - offset;
            // Upstream's image-region mask, incl. the y-vs-width quirk.
            bool in_image = !(
                xmax <= 0.0f || xmin >= (float)W || ymax <= 0.0f ||
                ymin >= (float)H ||
                (mean_c.z <= 0.0f &&
                 ((xmin <= 0.0f && xmax >= (float)W) ||
                  (ymin <= 0.0f && ymax >= (float)W))));
            xmax = std::clamp(xmax, 0.0f, (float)W);
            xmin = std::clamp(xmin, 0.0f, (float)W);
            ymax = std::clamp(ymax, 0.0f, (float)H);
            ymin = std::clamp(ymin, 0.0f, (float)H);
            if (!in_image || xmax - xmin <= 1e-3f || ymax - ymin <= 1e-3f)
                tr.visible = false;
            else {
                // PINHOLE sorting depth: the vertex centroid's z.
                tr.sort_depth =
                    (vert_c[0].z + vert_c[1].z + vert_c[2].z) / 3.0f;
                // Degree-0 base colour (the native colormap: max(raw + 0.5,
                // 0), applied once, in the projection) + the ch vertex
                // offsets, clamped like the colormap.
                V3 raw{0.2820947917738781f * dc[3 * i],
                       0.2820947917738781f * dc[3 * i + 1],
                       0.2820947917738781f * dc[3 * i + 2]};
                V3 base{std::max(raw.x + 0.5f, 0.0f),
                        std::max(raw.y + 0.5f, 0.0f),
                        std::max(raw.z + 0.5f, 0.0f)};
                V3 ch0{ch[6 * i], ch[6 * i + 1], ch[6 * i + 2]};
                V3 ch1{ch[6 * i + 3], ch[6 * i + 4], ch[6 * i + 5]};
                auto cmap = [](V3 c) {
                    return V3{std::max(c.x, 0.0f), std::max(c.y, 0.0f),
                              std::max(c.z, 0.0f)};
                };
                tr.rgbs[0] = cmap(base + ch0);
                tr.rgbs[1] = cmap(base - ch0 * 0.5f + ch1 * std::sqrt(0.75f));
                tr.rgbs[2] = cmap(base - ch0 * 0.5f - ch1 * std::sqrt(0.75f));
            }
        }
    }

    std::vector<float> cpu_rgb(n_pix * 3), cpu_depth(n_pix), cpu_T(n_pix),
        cpu_normal(n_pix * 3);
    struct Hit {
        float sort_depth, t, alpha, u, v;
        int tri;
    };
    for (uint32_t y = 0; y < H; y++)
        for (uint32_t x = 0; x < W; x++) {
            const int64_t pix = (int64_t)y * W + x;
            float px = (float)x + 0.5f, py = (float)y + 0.5f;
            V3 raydir = normalize(
                V3{(px - cx) / fx, (py - cy) / fy, 1.0f});
            // transform_ray_o / transform_ray_d (world-space ray).
            V3 ray_o = rmul(Rm, V3{-tv[0], -tv[1], -tv[2]});
            V3 ray_d = rmul(Rm, raydir);

            std::vector<Hit> hits;
            for (int64_t i = 0; i < N; i++) {
                const Tri& tr = tris[i];
                if (!tr.visible) continue;
                // The rasterizer's opac cull (SCRT base opacity = hardness.x).
                if (tr.hardness[0] <= 1.0f / 255.0f) continue;
                float u, v, t;
                if (!ray_tri(ray_o, ray_d, tr.verts, u, v, t)) continue;
                float alpha = alpha_curve(u, v, tr.hardness);
                if (alpha <= 1.0f / 255.0f) continue;
                if (t <= 0.0f) continue;
                hits.push_back({tr.sort_depth, t, alpha, u, v, (int)i});
            }
            // The GPU composites in tile-sort order = ascending sorting depth.
            std::sort(hits.begin(), hits.end(),
                      [](const Hit& a, const Hit& b) {
                          return a.sort_depth < b.sort_depth;
                      });

            float T = 1.0f, pix_depth = 0.0f;
            V3 pix_rgb{0, 0, 0}, pix_n{0, 0, 0};
            for (const Hit& h : hits) {
                const Tri& tr = tris[h.tri];
                float w = 1.0f - h.u - h.v;
                V3 color = tr.rgbs[0] * w + tr.rgbs[1] * h.u +
                           tr.rgbs[2] * h.v;
                // World-space plane normal flipped toward this pixel's ray.
                V3 n = normalize(cross(tr.verts[1] - tr.verts[0],
                                       tr.verts[2] - tr.verts[0]));
                if (dot(n, ray_d) > 0.0f) n = n * -1.0f;
                float next_T = T * (1.0f - h.alpha);
                if (next_T > 1e-4f) {
                    float vis = h.alpha * T;
                    pix_rgb = pix_rgb + color * vis;
                    pix_depth += h.t * vis;
                    pix_n = pix_n + n * vis;
                    T = next_T;
                } else {
                    break;
                }
            }
            float invW = 1.0f / std::max(1.0f - T, 1e-10f);
            cpu_rgb[3 * pix + 0] = pix_rgb.x;
            cpu_rgb[3 * pix + 1] = pix_rgb.y;
            cpu_rgb[3 * pix + 2] = pix_rgb.z;
            cpu_depth[pix] = pix_depth * invW;
            cpu_T[pix] = T;
            // undo_transform_ray_d stores the normal in camera space.
            V3 nc = mul3(Rm, pix_n);
            cpu_normal[3 * pix + 0] = nc.x;
            cpu_normal[3 * pix + 1] = nc.y;
            cpu_normal[3 * pix + 2] = nc.z;
        }

    // --- gating negatives: clear errors, not silent garbage ---
    bool cam_gated = false;
    try {
        rasterize_to_pixels_triangle_fwd(
            N, in_splats, splats_s, DeviceVector<int32_t>(),
            ttv(d_vm, {(int64_t)C, 4, 4}), ttv(d_intr, {(int64_t)C, 4}),
            "EQUISOLID", dist_fixture::kTierNames[tier], dist_tv, aabb_2d, W,
            H, tile_offsets, flatten_ids, macro_log2, DistortionType::None,
            false, true, SplatScoreRender{});
    } catch (const std::runtime_error&) {
        cam_gated = true;
    }
    if (!cam_gated) {
        std::fprintf(stderr, "triangle_parity: EQUISOLID was not rejected\n");
        return 1;
    }
    bool attrs_guarded = false;
    try {
        projection_triangle_forward(
            N, ColorBasis{0, 0}, in_splats6, ttv(d_vm, {(int64_t)C, 4, 4}),
            ttv(d_intr, {(int64_t)C, 4}), W, H, "PINHOLE",
            dist_fixture::kTierNames[tier], dist_tv, std::nullopt,
            std::nullopt, 0, 32, 0);
    } catch (const std::runtime_error&) {
        attrs_guarded = true;
    }
    if (!attrs_guarded) {
        std::fprintf(stderr,
                     "triangle_parity: missing triangle attributes were not "
                     "rejected\n");
        return 1;
    }

    // --- compare ---
    int64_t violations = 0;
    double max_abs = 0;
    int64_t chan_v[4] = {0, 0, 0, 0};  // rgb, depth, T, normal
    int dumped = 0;
    auto cmp = [&](const float* gpu, const std::vector<float>& cpu,
                   int64_t n, int chan) {
        for (int64_t i = 0; i < n; i++) {
            double d = std::fabs((double)gpu[i] - (double)cpu[i]);
            double tol = 5e-3 + 2e-3 * std::fabs((double)cpu[i]);
            max_abs = std::max(max_abs, d);
            if (d > tol) {
                violations++;
                chan_v[chan]++;
                if (dumped < 12) {
                    dumped++;
                    std::printf("violation chan=%d idx=%lld gpu=%.6f cpu=%.6f\n",
                                chan, (long long)i, gpu[i], cpu[i]);
                }
            }
        }
    };
    cmp(gpu_rgb.data(), cpu_rgb, n_pix * 3, 0);
    cmp(gpu_depth.data(), cpu_depth, n_pix, 1);
    cmp(gpu_T.data(), cpu_T, n_pix, 2);
    cmp(gpu_normal.data(), cpu_normal, n_pix * 3, 3);
    const int64_t n_cmp = n_pix * 8;
    double frac = (double)violations / (double)n_cmp;
    std::printf("triangle_parity: %lld floats (N=%lld, %ux%u, PINHOLE), "
                "max_abs %.3g, violations %lld (%.5f%%) "
                "[rgb %lld depth %lld T %lld normal %lld]\n",
                (long long)n_cmp, (long long)N, W, H, max_abs,
                (long long)violations, 100.0 * frac,
                (long long)chan_v[0], (long long)chan_v[1],
                (long long)chan_v[2], (long long)chan_v[3]);
    bool pass = frac <= 1e-2;
    std::printf(pass ? "triangle_parity: PASSED\n" : "triangle_parity: FAILED\n");
    return pass ? 0 : 1;
}
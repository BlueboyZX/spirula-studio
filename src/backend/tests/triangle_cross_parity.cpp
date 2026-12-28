// Backend-vs-backend dump/compare for the triangle primitive forward (TS-7):
// projection depths + quantized AABBs + raster RGB/depth/transmittance/
// normal on triangle_parity's deterministic scene (N=300, 160x120, PINHOLE,
// DistNone), same source under both backends:
//   CUDA build:   ./triangle_cross_parity dump ref.bin
//   Vulkan build: ./triangle_cross_parity compare ref.bin   (per device)
// Tolerance matches triangle_parity: |d| <= 5e-3 + 2e-3 |ref|, violations
// capped at 1% (fast-math chains + borderline edge flips across compilers).

#include <backend/tests/DistortionFixture.h>
#include <engine/TriangleKernels.h>
#include <kernels/tile/IntersectTile.cuh>

#include <cmath>
#include <cstdio>
#include <cstring>
#include <fstream>
#include <random>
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

// The AABB rides as 16-bit fixed point (core/AabbQuant.cuh); compare the
// quantized edges themselves, so a mismatch reads as whole steps.
void readback_aabb(std::vector<float>& acc, const uint2* d, int64_t n) {
    if (d == nullptr || n == 0) return;
    std::vector<uint2> q((size_t)n);
    backend::memcpy_sync(q.data(), d, q.size() * sizeof(uint2),
                         MemcpyKind::DeviceToHost);
    size_t o = acc.size();
    acc.resize(o + (size_t)n * 4);
    for (int64_t i = 0; i < n; i++) {
        acc[o + i * 4 + 0] = (float)(q[(size_t)i].x & 0xffffu);
        acc[o + i * 4 + 1] = (float)(q[(size_t)i].y & 0xffffu);
        acc[o + i * 4 + 2] = (float)(q[(size_t)i].x >> 16);
        acc[o + i * 4 + 3] = (float)(q[(size_t)i].y >> 16);
    }
}

void readback(std::vector<float>& acc, const float* d, int64_t n) {
    size_t off = acc.size();
    acc.resize(off + n);
    backend::memcpy_sync(acc.data() + off, d, n * sizeof(float),
                         MemcpyKind::DeviceToHost);
}

int main(int argc, char** argv) {
    if (argc != 3 ||
        (std::strcmp(argv[1], "dump") && std::strcmp(argv[1], "compare"))) {
        std::fprintf(stderr, "usage: %s dump|compare <ref.bin>\n", argv[0]);
        return 2;
    }
    const bool dumping = std::strcmp(argv[1], "dump") == 0;

    // --- deterministic inputs (triangle_parity's scene, verbatim) ---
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

    // Camera: identity + z-offset. Row-major [R|t]; intrinsics (fx, fy, cx,
    // cy) for the 160x120 image.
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
    auto dist_tv = ttv(d_dist + dist_fixture::row_offset(tier, C),
                       {(int64_t)C, kCameraDistortionParams});

    // --- projection ---
    auto [aabb_2d, depths_2d, splats_s] = projection_triangle_forward(
        N, ColorBasis{0, 0}, in_splats, ttv(d_vm, {(int64_t)C, 4, 4}),
        ttv(d_intr, {(int64_t)C, 4}), W, H, "PINHOLE",
        dist_fixture::kTierNames[tier], dist_tv, std::nullopt, std::nullopt,
        0, 32, 0);
    backend::device_synchronize();
    if (const char* err = backend::last_error()) {
        std::fprintf(stderr, "backend error (projection): %s\n", err);
        return 1;
    }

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
    if (const char* err = backend::last_error()) {
        std::fprintf(stderr, "backend error (intersect): %s\n", err);
        return 1;
    }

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
    if (const char* err = backend::last_error()) {
        std::fprintf(stderr, "backend error (raster): %s\n", err);
        return 1;
    }
    (void)last_ids;
    (void)distortions;
    (void)render_median;

    // --- gather: quantized AABBs, depths, then rgb / depth / T / normal ---
    std::vector<float> acc;
    readback_aabb(acc, aabb_2d.data_ptr(), (int64_t)C * N);
    readback(acc, depths_2d.data_ptr(), C * N);
    const int64_t n_pix = (int64_t)C * H * W;
    readback(acc, (const float*)std::get<0>(renders).data_ptr(), n_pix * 3);
    readback(acc, std::get<1>(renders).data_ptr(), n_pix);
    readback(acc, render_Ts.data_ptr(), n_pix);
    readback(acc, (const float*)std::get<2>(renders).data_ptr(), n_pix * 3);

    if (dumping) {
        std::ofstream f(argv[2], std::ios::binary);
        int64_t n = (int64_t)acc.size();
        f.write((const char*)&n, sizeof(n));
        f.write((const char*)acc.data(), acc.size() * sizeof(float));
        std::printf("triangle_cross_parity: dumped %lld floats to %s\n",
                    (long long)n, argv[2]);
        return 0;
    }

    std::ifstream f(argv[2], std::ios::binary);
    if (!f) {
        std::fprintf(stderr, "cannot open %s\n", argv[2]);
        return 2;
    }
    int64_t n = 0;
    f.read((char*)&n, sizeof(n));
    if (n != (int64_t)acc.size()) {
        std::fprintf(stderr, "size mismatch: ref %lld vs got %zu\n",
                     (long long)n, acc.size());
        return 1;
    }
    std::vector<float> ref(n);
    f.read((char*)ref.data(), n * sizeof(float));

    // Channel map for the violation breakdown: [aabb|depths) then the four
    // render channels, in gather order.
    const int64_t n_proj = 5 * N;
    int64_t bounds[6] = {0, n_proj, n_proj + 3 * n_pix,
                         n_proj + 4 * n_pix, n_proj + 5 * n_pix, n};
    int64_t chan_v[5] = {0, 0, 0, 0, 0};
    int64_t violations = 0;
    double max_abs = 0;
    for (int64_t i = 0; i < n; i++) {
        double d = std::fabs((double)acc[i] - (double)ref[i]);
        double tol = 5e-3 + 2e-3 * std::fabs((double)ref[i]);
        max_abs = std::max(max_abs, d);
        if (d > tol) {
            violations++;
            for (int k = 0; k < 5; k++)
                if (i >= bounds[k] && i < bounds[k + 1]) chan_v[k]++;
        }
    }
    double frac = (double)violations / (double)n;
    std::printf("triangle_cross_parity: %lld floats (N=%lld, %ux%u, PINHOLE), "
                "max_abs %.3g, violations %lld (%.5f%%) "
                "[aabb+depths %lld rgb %lld depth %lld T %lld normal %lld]\n",
                (long long)n, (long long)N, W, H, max_abs,
                (long long)violations, 100.0 * frac,
                (long long)chan_v[0], (long long)chan_v[1],
                (long long)chan_v[2], (long long)chan_v[3],
                (long long)chan_v[4]);
    bool pass = frac <= 1e-2;  // triangle_parity's edge-flip allowance
    std::printf(pass ? "triangle_cross_parity: PASSED\n"
                     : "triangle_cross_parity: FAILED\n");
    return pass ? 0 : 1;
}
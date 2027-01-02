// Triangle projection forward (Vulkan backend), TS-3 port of the Python-era
// projection_opaque_triangle_eval3d (origin/dev-mid2026): one thread per
// (camera, triangle). The vertex derivation stays inside the projection so
// TS-4's bwd_diff reaches mean/quat/scale (docs/notes/triangle-splatting.md).
// Mirrors projection_fwd.slang's epilogue (clamp, 1e-3 degenerate cull,
// aabb16); the SCRT row carries base opacity + braw colour only (QUAL-5 C4).
// PINHOLE/FISHEYE are lens-exact in ray space; the engine rejects other
// models (TS-1 gating). kDistortion declared last; params go through the ring.

#define CudaDeviceExport ForceInline
#include "int64_compat.slang"
#include "aabb16.slang"
#include "screen.slang"
#include "shaders/primitive_opaque_triangle.slang"
#include "shaders/harmonics.slang"
#undef CudaDeviceExport
#include "sh_quant.slang"
#include "sh_vjp.slang"
#include "view_color.slang"
#include "dist_spec.slang"

[SpecializationConstant]
const int kCameraModel = 0;
[SpecializationConstant]
const int kShDegree = 0;
[SpecializationConstant]
const int kShValueBits = 0;
[SpecializationConstant]
const int kSbLobes = 0;

// Duplicated from projection_fwd.slang (separate module: the triangle entry
// must not pull in the Gaussian projection machinery). QUAL-5 C4: returns
// braw = raw SH + 0.5 with NO clamp -- the rasterizer clamps once, after ch.
[ForceInline]
float3 eval_splat_color_braw(float3 mean, float3x3 R, float3 t, float3 dc,
                        float* features_sh, uint sh_stride, uint gid,
                        uint* sh_packed, float2* sh_bounds,
                        uint num_sh_buffer, gindex_t sh_bounds_stride,
                        uint sb_base) {
    ShAddrW a = sh_quant_addr_w(num_sh_buffer, sh_bounds_stride);
    ColorRow row;
    row.fp32 = elem_at(features_sh, (gindex_t)gid * (gindex_t)sh_stride);
    row.packed = sh_packed;
    row.bounds = sh_bounds;
    row.base = sh_addr_base(a, gid);
    row.bounds_stride = a.bounds_stride;
    row.pair_pitch = a.pair_pitch;
    float3 viewdir = mean_viewmat_to_unnormalized_viewdir(mean, R, t);
    float3 rgb;
    if (kShValueBits == 8) {
        ColorRowReader<8> C; C.row = row;
        rgb = _shv_forward(kShDegree, viewdir, dc, C);
        if (kSbLobes > 0)
            rgb += sb_row_color<8>(kSbLobes, int(sb_base),
                                   normalize(viewdir), row);
    } else if (kShValueBits == 16) {
        ColorRowReader<16> C; C.row = row;
        rgb = _shv_forward(kShDegree, viewdir, dc, C);
        if (kSbLobes > 0)
            rgb += sb_row_color<16>(kSbLobes, int(sb_base),
                                   normalize(viewdir), row);
    } else {
        ColorRowReader<0> C; C.row = row;
        rgb = _shv_forward(kShDegree, viewdir, dc, C);
        if (kSbLobes > 0)
            rgb += sb_row_color<0>(kSbLobes, int(sb_base),
                                   normalize(viewdir), row);
    }
    return rgb + 0.5;
}

struct ProjectionTriangleFwdParams {
    // in_splats rows: [N,3] [N,4] [N,3] [N,K*3] plus the triangle-only
    // [N, h_stride] hardness and [N, c_stride] ch_coeffs (indices 6/7).
    float* means;
    float* quats;
    float* scales;
    float* hardness;
    float* ch_coeffs;
    float* features_dc;
    float* features_sh;
    // cameras
    float* viewmats;      // [C,16] row-major
    float4* intrins;      // [C]
    float* dist_coeffs;   // [C,8] or null
    // outputs
    uint2* out_aabb;      // [C,N] packed, aabb16.slang
    float* out_depths;    // [C,N]
    float* s_screen;      // [C*N, SCRT_STRIDE]
    // SH value-quant (kShValueBits 8/16); null / 0 in the fp32 path.
    uint* sh_packed;
    float2* sh_bounds;
    i64mem_t sh_bounds_stride;  // cells per bound, resolved host-side
    uint32_t sh_stride;   // floats per splat in features_sh
    uint32_t h_stride;    // floats per splat in hardness
    uint32_t c_stride;    // floats per splat in ch_coeffs
    uint32_t C;
    uint32_t N;
    uint32_t width;
    uint32_t height;
    uint32_t wgs_per_row; // grid fold (flat id = wg.y * wgs_per_row*128 + x)
    uint32_t num_sh_buffer;
    uint32_t sb_base;     // float3 coefficient of the first lobe in a row
};

void run_projection_triangle<let cam: CameraModelType,
                             D : ICameraDistortion>(
    ProjectionTriangleFwdParams p, uint idx) {
    uint cid = (idx / p.N) % p.C;
    uint gid = idx % p.N;

    // camera
    float* vm = p.viewmats + cid * 16;
    float3x3 R;
    float3 t;
    [ForceUnroll]
    for (int r = 0; r < 3; r++) {
        R[r] = float3(vm[4 * r + 0], vm[4 * r + 1], vm[4 * r + 2]);
        t[r] = vm[4 * r + 3];
    }
    float4 intrin = p.intrins[cid];
    float dist[D.kNumParams];
    load_dist_coeffs<D>(p.dist_coeffs, cid, dist);

    // triangle world row
    float3 mean = float3(p.means[3 * gid], p.means[3 * gid + 1],
                         p.means[3 * gid + 2]);
    float4 quat = float4(p.quats[4 * gid], p.quats[4 * gid + 1],
                         p.quats[4 * gid + 2], p.quats[4 * gid + 3]);
    float3 scale = float3(p.scales[3 * gid], p.scales[3 * gid + 1],
                          p.scales[3 * gid + 2]);
    float2 hardness = float2(p.hardness[gid * p.h_stride],
                             p.hardness[gid * p.h_stride + 1]);
    float3 dc = float3(p.features_dc[3 * gid], p.features_dc[3 * gid + 1],
                       p.features_dc[3 * gid + 2]);

    float4 aabb = float4(0.0f);
    float depth = 0.0f;
    bool ok = false;

    if (cam == CameraModelType::PINHOLE || cam == CameraModelType::FISHEYE) {
        float3 mean_c;
        posW2C(R, t, mean, mean_c);
        float cull_zc = (cam == CameraModelType::FISHEYE) ? length(mean_c)
                                                          : mean_c.z;
        if (cull_zc >= kTriNearPlane && cull_zc <= kTriFarPlane) {
            // Vertex derivation lives here, inside the projection, so TS-4's
            // bwd_diff reaches mean/quat/scale.
            float3 vert0, vert1, vert2;
            map_opaque_triangle(mean, quat, scale, vert0, vert1, vert2);
            float3 vert0_c, vert1_c, vert2_c;
            posW2C(R, t, vert0, vert0_c);
            posW2C(R, t, vert1, vert1_c);
            posW2C(R, t, vert2, vert2_c);
            float3 cull_z = (cam == CameraModelType::FISHEYE)
                ? float3(length(vert0_c), length(vert1_c), length(vert2_c))
                : float3(vert0_c.z, vert1_c.z, vert2_c.z);
            bool z_ok = cull_z.x >= kTriNearPlane &&
                        cull_z.x <= kTriFarPlane &&
                        cull_z.y >= kTriNearPlane &&
                        cull_z.y <= kTriFarPlane &&
                        cull_z.z >= kTriNearPlane &&
                        cull_z.z <= kTriFarPlane;
            if (z_ok) {
                float2 uv0, uv1, uv2;
                bool all_valid = true;
                if (cam == CameraModelType::PINHOLE) {
                    all_valid &= persp_proj<D, false>(vert0_c, intrin, dist, uv0);
                    all_valid &= persp_proj<D, false>(vert1_c, intrin, dist, uv1);
                    all_valid &= persp_proj<D, false>(vert2_c, intrin, dist, uv2);
                } else {
                    all_valid &= fisheye_proj<D, false>(vert0_c, intrin, dist, uv0);
                    all_valid &= fisheye_proj<D, false>(vert1_c, intrin, dist, uv1);
                    all_valid &= fisheye_proj<D, false>(vert2_c, intrin, dist, uv2);
                }
                if (all_valid) {
                    // Tight rectangular bbox, verbatim from upstream incl. the
                    // quirk that the y-span mask compares against width.
                    float2 e0 = uv1 - uv0, e1 = uv2 - uv1, e2 = uv0 - uv2;
                    float dmax =
                        abs(det(e0, e1)) / (length(e0) + length(e1) + length(e2));
                    float offset = (1.0f / (1.0f - exp2(-1.0f / (1.0f - hardness.y)))
                                   - 1.0f) * dmax;
                    float xmax = max(max(uv0.x, uv1.x), uv2.x) + offset;
                    float xmin = min(min(uv0.x, uv1.x), uv2.x) - offset;
                    float ymax = max(max(uv0.y, uv1.y), uv2.y) + offset;
                    float ymin = min(min(uv0.y, uv1.y), uv2.y) - offset;
                    bool in_image = !(
                        xmax <= 0 || xmin >= float(p.width) ||
                        ymax <= 0 || ymin >= float(p.height) ||
                        (mean_c.z <= 0.0 &&
                         ((xmin <= 0 && xmax >= float(p.width)) ||
                          (ymin <= 0 && ymax >= float(p.width)))));
                    if (in_image) {
                        aabb = float4(xmin, ymin, xmax, ymax);
                        depth = get_sorting_depth(
                            cam, (vert0_c + vert1_c + vert2_c) / 3.0);
                        ok = true;
                    }
                }
            }
        }
    }
    // else: TS-1 gating rejects the camera model engine-side; empty by design.

    // braw = raw SH + 0.5, unclamped (QUAL-5 C4): the rasterizer adds the
    // per-vertex ch offsets and clamps once -- max(braw +/- ch, 0) is then
    // exactly the reference colormap(color + ch) (eval3d.slang:116-119).
    float3 rgb = float3(0.0f);
    if (ok)
        rgb = eval_splat_color_braw(mean, R, t, dc, p.features_sh, p.sh_stride,
                                    gid, p.sh_packed, p.sh_bounds,
                                    p.num_sh_buffer,
                                    i64mem_get(p.sh_bounds_stride),
                                    p.sb_base);

    // store (mirrors projection_fwd.slang: clamp, degenerate cull, encode)
    if (ok) {
        aabb.x = clamp(aabb.x, 0.0f, float(p.width));
        aabb.y = clamp(aabb.y, 0.0f, float(p.height));
        aabb.z = clamp(aabb.z, 0.0f, float(p.width));
        aabb.w = clamp(aabb.w, 0.0f, float(p.height));
    }
    if (ok && aabb.z - aabb.x > 1e-3f && aabb.w - aabb.y > 1e-3f) {
        if (!is_null(p.s_screen))
            scrt_store(scrt_row(p.s_screen, idx), hardness.x, rgb);
        p.out_aabb[idx] = aabb16_encode(aabb, p.width, p.height);
        p.out_depths[idx] = depth;
    } else {
        p.out_aabb[idx] = uint2(0u, 0u);
        p.out_depths[idx] = 0.0f;
    }
}

#define _pt_call(M, D) run_projection_triangle<M, D>(p, idx)

[shader("compute")]
[numthreads(128, 1, 1)]
void projection_fwd_triangle(uint3 wg: SV_GroupID, uint tid: SV_GroupThreadID,
                             uniform ProjectionTriangleFwdParams* pp) {
    ProjectionTriangleFwdParams p = *pp;
    uint idx = (wg.y * p.wgs_per_row + wg.x) * 128 + tid;
    if (idx >= p.C * p.N) return;
    SS_DISPATCH_CAM_DIST_FWD(_pt_call)
}
#undef _pt_call

// Declared last: spec IDs follow declaration order (see dist_spec.slang).
[SpecializationConstant]
const int kDistortion = 0;
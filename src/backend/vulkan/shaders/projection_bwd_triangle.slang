// Projection backward, triangle (TS-4): the colour chain only. The triangle
// projection writes aabb + depth (both discontinuous — binning and sorting
// take no gradient) and the SCRT row's base colour; the geometry gradient
// (mean/quat/scale) and hardness/ch land in the world from the raster
// backward. What is left is the base colour's chain: pb_color_vjp over the
// dc/SH bands + the viewdir (mean -> R/t), scattered into vw_means / vw_dc /
// vw_sh / v_viewmats. Non-packed only. proj_bwd_common.slang needs
// primitive_3dgs / sh_quant / sh_vjp / view_color / atomic_float parsed first.

#define CudaDeviceExport ForceInline
#include "aabb16.slang"
#include "int64_compat.slang"
#include "screen.slang"
#include "shaders/primitive_3dgs.slang"
#include "shaders/harmonics.slang"
#undef CudaDeviceExport
#include "sh_quant.slang"
#include "sh_vjp.slang"
#include "view_color.slang"
#include "atomic_float.slang"
#include "proj_bwd_common.slang"
#include "proj_bwd_cas.slang"

[SpecializationConstant]
const int kViewmatGrad = 0;

struct ProjectionBwdTriangleParams {
    // splat world source values ([N,3] mean, [N,3] dc, [N,K3] sh)
    float* means;
    float* features_dc;
    float* features_sh;
    // cameras
    float* viewmats;     // [C,16] row-major
    float4* intrins;     // [C]
    float* dist_coeffs;  // [C,8] or fallback zeros
    uint2* aabb;         // [C,N] packed cull marker
    // screen-space gradients (inputs)
    float* vs_screen;  // [C*N, SCRT_STRIDE]
    // world-space gradients (outputs, CAS accumulate)
    float* vw_means;
    float* vw_dc;
    float* vw_sh;
    float* v_viewmats;  // [C,16] (kViewmatGrad; fallback otherwise)
    // SH value-quant source (kShValueBits 8/16)
    uint* sh_packed;
    float2* sh_bounds;
    i64mem_t sh_bounds_stride;
    uint32_t sh_stride_src;  // floats per splat in features_sh
    uint32_t sh_stride_v;    // floats per splat in vw_sh
    uint32_t C;
    uint32_t N;
    uint32_t wgs_per_row;
    uint32_t num_sh_buffer;
    uint32_t sb_base;  // float3 coefficient of the first lobe in a row
    uint32_t _pad0;
};

// The colour VJP needs only the mean (viewdir) and dc; quat/scale/opacity are
// unread, and world.opacities is unallocated for the primitive -- pb_load_splat
// would dereference null (hardness.x's gradient is the raster backward's).
[ForceInline]
PbSplat _pb_load_splat_triangle(float* means, float* features_dc, uint gid) {
    PbSplat s;
    s.mean = float3(means[3 * gid], means[3 * gid + 1], means[3 * gid + 2]);
    s.quat = float4(1.0f, 0.0f, 0.0f, 0.0f);
    s.scale = float3(0.0f);
    s.in_opacity = 0.0f;
    s.dc = float3(features_dc[3 * gid], features_dc[3 * gid + 1],
                  features_dc[3 * gid + 2]);
    return s;
}

void _pb_run_triangle<let cam : CameraModelType, D : ICameraDistortion>(
    ProjectionBwdTriangleParams p, uint idx) {
    // Non-packed only: one thread per (camera, splat) intersection.
    if (aabb16_is_empty(p.aabb[idx]))
        return;
    uint cid = (idx / p.N) % p.C;
    uint gid = idx % p.N;

    PbCamera<D> c = pb_load_camera<D>(p.viewmats, p.intrins, p.dist_coeffs,
                                      cid);
    PbSplat s = _pb_load_splat_triangle(p.means, p.features_dc, gid);

    // SCRT row {opac, rgb}: opac is a culling copy of hardness.x (no gradient
    // here). QUAL-5 C4: rgb is braw (raw + 0.5, unclamped) -- the projection
    // stage is linear; the rasterizer's per-vertex clamp carries the +0.5.
    float* v_row = scrt_row(p.vs_screen, idx);
    float3 v_rgb = scrt_rgb(v_row);

    PbGrads g = pb_grads_zero();
    ShAddrW a = sh_quant_addr_w(p.num_sh_buffer,
                                i64mem_get(p.sh_bounds_stride));
    gindex_t sh_out = (gindex_t)gid * (gindex_t)p.sh_stride_v;
    ColorRow row;
    row.fp32 =
        elem_at(p.features_sh, (gindex_t)gid * (gindex_t)p.sh_stride_src);
    row.packed = p.sh_packed;
    row.bounds = p.sh_bounds;
    row.base = sh_addr_base(a, gid);
    row.bounds_stride = a.bounds_stride;
    row.pair_pitch = a.pair_pitch;
    pb_color_vjp<D>(s, c, row, int(p.sb_base), v_rgb, 0, g);

    pb_add3(p.vw_means + 3 * gid, g.v_mean);
    pb_add3(p.vw_dc + 3 * gid, g.v_dc);
    pb_scatter_color(elem_at(p.vw_sh, sh_out), g, int(p.sb_base));

    if (kViewmatGrad != 0)
        pb_scatter_viewmat(p.v_viewmats, cid, g.v_R, g.v_t);
}

#define _pb_call_tri(M, D) _pb_run_triangle<M, D>(p, idx)

[shader("compute")]
[numthreads(128, 1, 1)]
void projection_bwd_triangle(uint3 wg: SV_GroupID, uint tid: SV_GroupThreadID,
                             uniform ProjectionBwdTriangleParams* pp) {
    ProjectionBwdTriangleParams p = *pp;
    uint idx = (wg.y * p.wgs_per_row + wg.x) * 128 + tid;
    uint total = p.C * p.N;
    if (idx >= total) return;
    SS_DISPATCH_CAM_DIST(_pb_call_tri)
}
#undef _pb_call_tri

// Declared last: spec IDs follow declaration order (see dist_spec.slang).
[SpecializationConstant]
const int kDistortion = 0;
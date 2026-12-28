// Vulkan implementation of the triangle projection-backward launch API
// (engine/TriangleKernels.h): the colour chain of ProjectionBwd.cpp's
// launch_projection_bwd_vk, specialised for the triangle world row (8 entries,
// no WorldBuffer) and the SCRT screen row. The device work runs
// shaders/projection_bwd_triangle.slang. Geometry, hardness and ch_coeffs
// gradients are delivered by the raster backward (RasterizeBwdTriangle.cpp);
// this launcher only backprops the base colour through the dc/SH bands and the
// viewdir (mean -> R/t). Non-packed only.

#include <engine/TriangleKernels.h>

#include "backend/vulkan/kernels/KernelCommon.h"

namespace {

// Mirrors ProjectionBwdTriangleParams in shaders/projection_bwd_triangle.slang.
struct ProjectionBwdTriangleParams {
    uint64_t means, features_dc, features_sh;
    uint64_t viewmats, intrins, dist_coeffs, aabb;
    uint64_t vs_screen;
    uint64_t vw_means, vw_dc, vw_sh, v_viewmats;
    uint64_t sh_packed, sh_bounds;
    int64_t sh_bounds_stride;
    uint32_t sh_stride_src, sh_stride_v;
    uint32_t C, N;
    uint32_t wgs_per_row;
    uint32_t num_sh_buffer;
    uint32_t sb_base, _pad0;
};
static_assert(sizeof(ProjectionBwdTriangleParams) == 14 * 8 + 8 + 8 * 4,
              "params layout must match the slang struct");

using vkk::resolve_sh_quant;

}  // namespace

/* API definition matching engine/TriangleKernels.h */

void projection_triangle_backward(
    const int64_t num_splats,
    const ColorBasis color,
    const std::vector<DeviceTensorFloat2D>& splats_world,
    const DeviceTensor2D<float4>& viewmats,
    const DeviceVector<float4>& intrins,
    const std::string camera_model,
    const std::string distortion,
    const DeviceTensor2D<float>& dist_coeffs,
    const DeviceTensor2D<uint2>& aabb,
    const std::vector<DeviceTensorFloat2D>& v_splats_screen,
    const std::vector<DeviceTensorFloat2D>& v_splats_world,
    DeviceTensor2D<float>* v_viewmats,
    const std::optional<DeviceVector<uint8_t>>& sh_value_packed,
    const std::optional<DeviceVector<float2>>& sh_value_bounds,
    const uint32_t num_sh_buffer,
    const int sh_value_bits,
    const int64_t sh_bounds_stride) {
    if (splats_world.size() < 6 || !splats_world[0].data_ptr() ||
        !splats_world[4].data_ptr())
        throw std::runtime_error(
            "projection_triangle_backward: splats_world needs rows 0 (mean), "
            "4 (dc) and 5 (sh) allocated");
    if (v_splats_world.size() < 6 || !v_splats_world[0].data_ptr() ||
        !v_splats_world[4].data_ptr())
        throw std::runtime_error(
            "projection_triangle_backward: v_splats_world needs rows 0 "
            "(mean), 4 (dc) and 5 (sh) allocated");

    const uint32_t C = (uint32_t)viewmats.size<0>();
    const uint32_t N = (uint32_t)num_splats;  // non-packed only
    if ((int64_t)C * (int64_t)N == 0)
        return;
    // A null aabb means the forward projected nothing into these cameras.
    if (aabb.data_ptr() == nullptr)
        return;

    uint64_t q_packed, q_bounds;
    int64_t q_stride;
    const uint32_t spec_bits =
        resolve_sh_quant(sh_value_packed, sh_value_bounds, num_sh_buffer,
                         sh_value_bits, sh_bounds_stride, &q_packed,
                         &q_bounds, &q_stride);

    const vkk::CamDistSpec cd = vkk::cam_dist_spec(camera_model, distortion);
    // row_coeffs mirrors vkk::row_coeffs without a WorldBuffer: the triangle
    // world row has 8 entries, past TensorArray<6>'s reach (as in the forward).
    const int64_t sh_row_floats = splats_world[5].cols();
    const int64_t row_coeffs =
        sh_row_floats > 0 ? sh_row_floats / 3 : (int64_t)num_sh_buffer;
    const ColorSpec cs = color_spec(color, row_coeffs);

    const bool viewmat_grad = (v_viewmats != nullptr);
    const uint64_t total = (uint64_t)C * (uint64_t)N;
    vkk::Fold f = vkk::fold_1d(total, 128);

    // Spec IDs as in projection_bwd.slang: proj_bwd_common.slang owns 0-5 (cam,
    // sh degree, antialiased, value bits, packed, SB lobes); this module adds
    // viewmat-grad (6) and distortion (7). Triangle: not antialiased, non-packed.
    backend::vk::SpecList spec{cd.cam,          cs.sh_degree,
                               0u,              spec_bits,
                               0u,              cs.sb_lobes,
                               viewmat_grad ? 1u : 0u, cd.dist};

    PackedTensorArray<SCRT_STRIDE> vsb(v_splats_screen);
    ProjectionBwdTriangleParams p{};
    p.means = (uint64_t)splats_world[0].data_ptr();
    p.features_dc = (uint64_t)splats_world[4].data_ptr();
    p.features_sh = vkk::or_fallback((uint64_t)splats_world[5].data_ptr());
    p.sh_stride_src = (uint32_t)sh_row_floats;
    p.viewmats = (uint64_t)viewmats.data_ptr();
    p.intrins = (uint64_t)intrins.data_ptr();
    p.dist_coeffs = vkk::or_fallback(dist_coeffs.data_ptr());
    p.aabb = (uint64_t)aabb.data_ptr();
    p.vs_screen = (uint64_t)vsb.raw_data();
    p.vw_means = (uint64_t)v_splats_world[0].data_ptr();
    p.vw_dc = (uint64_t)v_splats_world[4].data_ptr();
    p.vw_sh = vkk::or_fallback((uint64_t)v_splats_world[5].data_ptr());
    p.sh_stride_v = (uint32_t)v_splats_world[5].cols();
    p.v_viewmats = vkk::or_fallback(
        (uint64_t)(viewmat_grad ? v_viewmats->data_ptr() : nullptr));
    p.sh_packed = q_packed;
    p.sh_bounds = q_bounds;
    p.sh_bounds_stride = q_stride;
    p.num_sh_buffer = num_sh_buffer;
    p.sb_base = cs.sb_base;
    p.C = C;
    p.N = N;
    p.wgs_per_row = f.per_row;
    vkk::dispatch_ring("projection_bwd_triangle.projection_bwd_triangle", spec,
                       f.per_row, f.rows, 1, &p, sizeof(p));
}
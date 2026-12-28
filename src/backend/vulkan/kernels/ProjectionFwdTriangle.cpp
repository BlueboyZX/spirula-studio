// Vulkan implementation of the triangle projection-forward launch API
// (engine/TriangleKernels.h). Mirrors ProjectionFwd.cpp's projection_eval3d_forward
// launcher; the device work runs shaders/projection_fwd_triangle.slang with
// camera model / SH degree / SH value bits / SB lobes / distortion tier as
// specialization constants. The triangle-only world rows ride in_splats[6]
// (hardness) + in_splats[7] (ch_coeffs); there is no radii output (a
// triangle has no footprint radius).

#include <engine/TriangleKernels.h>

#include "backend/vulkan/kernels/KernelCommon.h"

namespace {

// Mirrors ProjectionTriangleFwdParams in shaders/projection_fwd_triangle.slang.
struct ProjectionTriangleFwdParams {
    uint64_t means, quats, scales, hardness, ch_coeffs, features_dc,
        features_sh;
    uint64_t viewmats, intrins, dist_coeffs;
    uint64_t out_aabb, out_depths, s_screen;
    uint64_t sh_packed, sh_bounds;
    int64_t sh_bounds_stride;
    uint32_t sh_stride, h_stride, c_stride;
    uint32_t C, N;
    uint32_t width, height;
    uint32_t wgs_per_row;
    uint32_t num_sh_buffer;
    uint32_t sb_base;
};
static_assert(sizeof(ProjectionTriangleFwdParams) == 15 * 8 + 8 + 10 * 4,
              "params layout must match the slang struct");

using vkk::resolve_sh_quant;

}  // namespace

std::tuple<DeviceTensor2D<uint2>, DeviceTensor2D<float>,
           std::vector<DeviceTensorFloat2D>>
projection_triangle_forward(
    const int64_t num_splats, const ColorBasis color,
    const std::vector<DeviceTensorFloat2D> &in_splats,
    const DeviceTensor2D<float4>& viewmats, const DeviceVector<float4>& intrins,
    const uint32_t image_width, const uint32_t image_height,
    const std::string camera_model, const std::string distortion,
    const DeviceTensor2D<float>& dist_coeffs,
    const std::optional<DeviceVector<uint8_t>>& sh_value_packed,
    const std::optional<DeviceVector<float2>>& sh_value_bounds,
    const uint32_t num_sh_buffer,
    const int sh_value_bits,
    const int64_t sh_bounds_stride
) {
    if (in_splats.size() < 8 || !in_splats[6].data_ptr() ||
        !in_splats[7].data_ptr())
        throw std::runtime_error(
            "projection_triangle_forward: in_splats needs 8 rows with "
            "hardness [6] + ch_coeffs [7] allocated");

    uint64_t q_packed, q_bounds;
    int64_t q_stride;
    const uint32_t spec_bits =
        resolve_sh_quant(sh_value_packed, sh_value_bounds, num_sh_buffer,
                         sh_value_bits, sh_bounds_stride, &q_packed,
                         &q_bounds, &q_stride);

    const vkk::CamDistSpec cd = vkk::cam_dist_spec(camera_model, distortion,
                                                   false);

    const int64_t N = num_splats;
    // row_coeffs mirrors vkk::row_coeffs without a WorldBuffer: the triangle
    // world row has 8 entries, past TensorArray<6>'s reach.
    const int64_t sh_row_floats = in_splats[5].cols();
    const int64_t row_coeffs =
        sh_row_floats > 0 ? sh_row_floats / 3 : (int64_t)num_sh_buffer;
    const ColorSpec cs = color_spec(color, row_coeffs);

    const uint32_t C = (uint32_t)viewmats.size<0>();

    DeviceTensor2D<uint2> aabb;
    aabb.resize(PoolSlot::ProjAabb, C, N);
    DeviceTensor2D<float> sorting_depths;
    sorting_depths.resize(PoolSlot::ProjDepths, C, N);
    // Triangle screen rows: SCRT_STRIDE (base opacity + colour), a
    // PackedTensorArray so the engine's "<slot>." prefix teardown still
    // frees them.
    std::vector<DeviceTensorFloat2D> splats_screen =
        PackedTensorArray<SCRT_STRIDE>::empty_pool(C * N, PoolSlot::ProjScreen);
    PackedTensorArray<SCRT_STRIDE> sb(splats_screen);

    const uint64_t total_threads = (uint64_t)C * (uint64_t)N;
    const uint32_t wgs = (uint32_t)((total_threads + 127) / 128);
    const uint32_t per_row = std::min(wgs, 65535u);
    const uint32_t rows = (wgs + per_row - 1) / per_row;

    ProjectionTriangleFwdParams p{};
    p.means = (uint64_t)in_splats[0].data_ptr();
    p.quats = (uint64_t)in_splats[1].data_ptr();
    p.scales = (uint64_t)in_splats[2].data_ptr();
    p.hardness = (uint64_t)in_splats[6].data_ptr();
    p.ch_coeffs = (uint64_t)in_splats[7].data_ptr();
    p.features_dc = (uint64_t)in_splats[4].data_ptr();
    p.features_sh = (uint64_t)in_splats[5].data_ptr();
    p.sh_stride = (uint32_t)sh_row_floats;
    p.h_stride = (uint32_t)in_splats[6].cols();
    p.c_stride = (uint32_t)in_splats[7].cols();
    p.viewmats = (uint64_t)viewmats.data_ptr();
    p.intrins = (uint64_t)intrins.data_ptr();
    p.dist_coeffs = vkk::or_fallback(dist_coeffs.data_ptr());
    p.out_aabb = (uint64_t)aabb.data_ptr();
    p.out_depths = (uint64_t)sorting_depths.data_ptr();
    p.s_screen = (uint64_t)sb.raw_data();
    p.sh_packed = q_packed;
    p.sh_bounds = q_bounds;
    p.sh_bounds_stride = q_stride;
    p.num_sh_buffer = num_sh_buffer;
    p.sb_base = cs.sb_base;
    p.C = C;
    p.N = (uint32_t)N;
    p.width = image_width;
    p.height = image_height;
    p.wgs_per_row = per_row;

    // Spec IDs (shader declaration order): 0 camera model, 1 SH degree,
    // 2 SH value bits, 3 SB lobes, 4 distortion tier (declared last).
    backend::vk::SpecList spec{cd.cam,      cs.sh_degree, spec_bits,
                               cs.sb_lobes, cd.dist};
    vkk::dispatch_ring("projection_fwd_triangle.projection_fwd_triangle",
                       spec, per_row, rows, 1, &p, sizeof(p));

    return std::make_tuple(aabb, sorting_depths, splats_screen);
}
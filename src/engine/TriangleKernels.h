// Launch API for the triangle primitive (TS-3): the projection entry + the
// tile-raster entry, mirroring the shapes of
// kernels/projection/ProjectionFwd.cuh and
// kernels/raster/RasterizationEval3DFwd.cuh. The forward entries are
// dual-backend (the CUDA launchers + generated instantiations are TS-7's);
// the backward entries are Vulkan-only (CUDA backward unported, TS-4 scope;
// docs/notes/triangle-splatting.md). Triangle rows ride in_splats[6] hardness
// + [7] ch_coeffs (entries 0-5 are the standard _BasePrimitive3DGS row). No
// radii output: QUAL-5 C1 derives the screen radius host-side from the
// packed AABB at densify time (opaque.py:125-135 analogue).
#pragma once

#include "backend/api/BackendTypes.h"
#include <cstdint>
#include <optional>
#include <string>
#include <tuple>
#include <vector>

#include <core/Tensor.h>
#include <core/Common.cuh>
#include <core/ColorBasis.h>

#include "primitives/Primitive3DGUT.cuh"

std::tuple<
    DeviceTensor2D<uint2>, DeviceTensor2D<float>, std::vector<DeviceTensorFloat2D>
> projection_triangle_forward(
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
);

std::tuple<
    RenderOutput::TensorTuple,  // renders (rgb, depth, normal)
    DeviceTensor3D<float>,      // transmittances
    DeviceTensor3D<int32_t>,    // last_ids
    RenderOutput::TensorTuple,  // distortions, optional
    DeviceTensor3D<float>       // median depth, optional
> rasterize_to_pixels_triangle_fwd(
    int64_t num_splats,
    std::vector<DeviceTensorFloat2D> splats_w,
    std::vector<DeviceTensorFloat2D> splats_s,
    DeviceVector<int32_t> gaussian_ids,
    const DeviceTensor2D<float4>& viewmats,
    const DeviceVector<float4>& intrins,
    const std::string camera_model,
    const std::string distortion,
    const DeviceTensor2D<float>& dist_coeffs,
    DeviceTensor2D<uint2> aabb,
    const uint32_t image_width,
    const uint32_t image_height,
    const DeviceTensor3D<int32_t> tile_offsets,
    const DeviceVector<int32_t> flatten_ids,
    int macro_log2,
    DistortionType dist_type,
    bool output_median,
    bool output_depth,
    SplatScoreRender score,
    // QUAL-5 C2: peak-blend accumulator [N]; empty = off. The CUDA leg
    // ignores it for now (rasterize_triangle_fwd_has_max_blending).
    const DeviceVector<float>& max_blending_bits = {}
);

// Whether this backend's triangle fwd fills max_blending_bits (QUAL-5 C2).
bool rasterize_triangle_fwd_has_max_blending();

// Debug contributor dump (card t_a43bf628; disposable debug branch). The
// Vulkan fwd kernel binds `arena` into the launch params (0 = off, the
// default); EngineTriDump.cpp owns the lifecycle. Layout: EngineTriDump.h.
struct TriangleFwdDumpDesc {
    uint64_t arena = 0;
};
extern TriangleFwdDumpDesc g_triangle_fwd_dump;

// TS-4 raster backward: the caller owns v_splats_w (8 rows -- no 8-row
// zeros_pool type); v_splats_s zero-allocates when empty. Geometry/hardness/
// ch/base grads -> world+SCRT; accum-weight + median-depth hooks are TS-5.
std::tuple<
    std::vector<DeviceTensorFloat2D>,  // v_splats_w (8 rows)
    std::vector<DeviceTensorFloat2D>,  // v_splats_s (SCRT)
    DeviceTensor2D<float>              // v_viewmats (empty unless needed)
> rasterize_to_pixels_triangle_bwd(
    int64_t num_splats,
    std::vector<DeviceTensorFloat2D> splats_w,
    std::vector<DeviceTensorFloat2D> splats_s,
    const DeviceTensor2D<float4>& viewmats,
    const DeviceVector<float4>& intrins,
    const std::string camera_model,
    const std::string distortion,
    const DeviceTensor2D<float>& dist_coeffs,
    DeviceTensor2D<uint2> aabb,
    const uint32_t image_width,
    const uint32_t image_height,
    const DeviceTensor3D<int32_t> tile_offsets,
    const DeviceVector<int32_t> flatten_ids,
    int macro_log2,
    const DeviceTensor3D<float> render_Ts,
    const DeviceTensor3D<int32_t> last_ids,
    RenderOutput::TensorTuple render_outputs,
    std::optional<RenderOutput::TensorTuple> distortion_fwd_outputs,
    DistortionType dist_type,
    RenderOutput::TensorTuple v_render_outputs,
    const DeviceTensor3D<float> v_render_Ts,
    std::optional<RenderOutput::TensorTuple> v_distortion_outputs,
    float v_dist_rgb_per_depth,
    std::vector<DeviceTensorFloat2D> v_splats_w,
    std::optional<std::vector<DeviceTensorFloat2D>> v_splats_s,
    bool need_viewmat_grad
);

// The triangle projection backward is the colour chain only (pb_color_vjp over
// the dc/SH bands + viewdir), scattered into v_splats_world rows 0/4/5 +
// v_viewmats; no image dims -- the aabb is already screen-space. Non-packed.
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
    const int64_t sh_bounds_stride
);
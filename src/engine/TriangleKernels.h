// Vulkan-only launch API for the triangle primitive forward (TS-3): the
// projection entry + the tile-raster entry, mirroring the shapes of
// kernels/projection/ProjectionFwd.cuh and
// kernels/raster/RasterizationEval3DFwd.cuh. Hand-written, not generated:
// the CUDA instantiations are the parity card's (registration map item 4,
// docs/notes/triangle-splatting.md); engine sites guard on SS_BACKEND_VULKAN.
// Triangle rows ride in_splats[6] hardness + [7] ch_coeffs (entries 0-5 are
// the standard _BasePrimitive3DGS row). No radii output: a triangle has no
// footprint radius (densification-card concern).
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
    SplatScoreRender score
);
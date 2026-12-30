// Vulkan implementation of the triangle rasterization-forward launch API
// (engine/TriangleKernels.h), mirroring RasterizeFwd.cpp's
// launch_raster_eval3d_fwd (eval3d contract: per-pixel rays, world-geometry
// outputs, T-compositing). The device work runs
// shaders/rasterize_fwd_triangle.slang. The file-local helpers (score map,
// output allocation, dispatch) mirror RasterizeFwd.cpp's anonymous-namespace
// copies; lifting them into KernelCommon.h is a later refactor.

#include <engine/TriangleKernels.h>

#include "backend/vulkan/kernels/KernelCommon.h"

namespace {

// Mirrors RasterFwdTriangleParams in shaders/rasterize_fwd_triangle.slang.
struct RasterFwdTriangleParams {
    uint64_t means, quats, scales, hardness, ch_coeffs;
    uint64_t s_screen;
    uint64_t viewmats, intrins, dist_coeffs, aabb;
    uint64_t tile_offsets, flatten_ids;
    uint64_t out_rgb, out_depth, out_normal, out_T, out_last_ids;
    uint64_t dist_rgb, dist_depth, dist_normal, out_median;
    uint64_t score_io, out_max_blending;
    uint64_t tri_dump;  // card t_a43bf628: debug arena, 0 = off
    uint32_t I, N, n_isects, width, height, tile_width, tile_height,
        macro_log2;
    uint32_t out_depth_on, h_stride, c_stride, _pad0;
};
static_assert(sizeof(RasterFwdTriangleParams) == 24 * 8 + 12 * 4,
              "params layout must match the slang struct");

// Mirrors RasterScoreIO in shaders/rasterize_fwd.slang (duplicated, not
// included: that module carries the Gaussian entries).
struct RasterScoreIO {
    uint64_t score, gaussian_ids, out;
    uint32_t N;
    float exponent, prior;
    uint32_t _pad0;
};
static_assert(sizeof(RasterScoreIO) == 3 * 8 + 4 * 4,
              "params layout must match the slang struct");

// The score map's inputs go through the params ring; 0 when it is off.
uint64_t score_io(const SplatScoreRender& score,
                  const DeviceVector<int32_t>& gaussian_ids,
                  int64_t num_splats) {
    if (!score.enabled()) return 0;
    RasterScoreIO io{};
    io.score = (uint64_t)score.score;
    io.gaussian_ids = vkk::or_fallback(gaussian_ids.data_ptr());
    io.out = (uint64_t)score.out;
    io.N = gaussian_ids.data_ptr() ? 0u : (uint32_t)num_splats;
    io.exponent = score.exponent;
    io.prior = score.prior;
    uint64_t addr = 0;
    void* mapped = nullptr;
    if (!backend::vk::params_alloc(sizeof(io), &addr, &mapped))
        throw std::runtime_error("Vulkan backend: params ring failed");
    std::memcpy(mapped, &io, sizeof(io));
    return addr;
}

struct RasterOutputs {
    RenderOutput::TensorTuple renders, distortions;
    DeviceTensor3D<float> render_Ts, render_median;
    DeviceTensor3D<int32_t> last_ids;
};

// Triangle always renders a normal (pixel type RGB_DN), so the DN / RGB_DN
// channel sets are always satisfiable and dist_spec needs no normal check.
uint32_t dist_spec(DistortionType dist_type) { return (uint32_t)dist_type; }

RasterOutputs alloc_raster_outputs(int64_t batch, uint32_t image_height,
                                   uint32_t image_width,
                                   DistortionType dist_type,
                                   bool output_median, bool output_depth) {
    RasterOutputs o;
    RenderOutput::resize<RenderOutputType::RGB_DN>(
        o.renders, batch, image_height, image_width, PoolSlot::Renders,
        output_depth);
#define _SS_RESIZE_DIST(DT)                                                \
    if (dist_type == DistortionType::DT)                                   \
        RenderOutput::resizeDistortion<DistortionType::DT>(                \
            o.distortions, batch, image_height, image_width,               \
            PoolSlot::Distortions);
    _SS_RESIZE_DIST(D)
    _SS_RESIZE_DIST(RGB_D)
    _SS_RESIZE_DIST(DN)
    _SS_RESIZE_DIST(RGB_DN)
#undef _SS_RESIZE_DIST
    o.render_Ts.resize(PoolSlot::RenderTs, batch, image_height, image_width);
    o.last_ids.resize(PoolSlot::RenderLastIds, batch, image_height,
                      image_width);
    if (output_median)
        o.render_median.resize(PoolSlot::RenderMedian, batch, image_height,
                               image_width);
    return o;
}

// One workgroup per micro tile: the macro-tile grid scaled up by the
// 1 << macro_log2 micro tiles a macro tile spans on each axis.
void dispatch_raster(const char* entry, const backend::vk::SpecList& spec,
                     uint32_t I, uint32_t tile_width, uint32_t tile_height,
                     int macro_log2, double work, const void* params,
                     uint32_t params_size) {
    vkk::dispatch_ring_budgeted(entry, spec, I, tile_height << macro_log2,
                                tile_width << macro_log2, params, params_size,
                                work);
}

}  // namespace

/* API definition matching engine/TriangleKernels.h */

std::tuple<
    RenderOutput::TensorTuple,  // renders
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
    const DeviceVector<float>& max_blending_bits
) {
    const vkk::CamDistSpec cd = vkk::cam_dist_spec(camera_model, distortion,
                                                   false);
    // TS-1 gating (docs/notes/triangle-splatting.md): the ray-triangle test
    // is lens-exact for pinhole + fisheye; reject the rest here rather than
    // let the shader's empty arm render silent garbage.
    const CameraModelType m = cmt(camera_model);
    if (m != CameraModelType::PINHOLE && m != CameraModelType::FISHEYE)
        throw std::runtime_error(
            "rasterize_to_pixels_triangle_fwd: triangle supports PINHOLE/"
            "FISHEYE camera models, got " +
            camera_model);

    if (splats_w.size() < 8 || !splats_w[6].data_ptr() ||
        !splats_w[7].data_ptr())
        throw std::runtime_error(
            "rasterize_to_pixels_triangle_fwd: splats_w needs 8 rows with "
            "hardness [6] + ch_coeffs [7] allocated");

    const int64_t batch = tile_offsets.size<0>();
    const uint32_t tile_height = (uint32_t)tile_offsets.size<1>();
    const uint32_t tile_width = (uint32_t)tile_offsets.size<2>();

    RasterOutputs o = alloc_raster_outputs(batch, image_height, image_width,
                                           dist_type, output_median,
                                           output_depth);

    PackedTensorArray<SCRT_STRIDE> sb(splats_s);

    RasterFwdTriangleParams p{};
    p.means = (uint64_t)splats_w[0].data_ptr();
    p.quats = (uint64_t)splats_w[1].data_ptr();
    p.scales = (uint64_t)splats_w[2].data_ptr();
    p.hardness = (uint64_t)splats_w[6].data_ptr();
    p.ch_coeffs = (uint64_t)splats_w[7].data_ptr();
    p.s_screen = (uint64_t)sb.raw_data();
    p.viewmats = (uint64_t)viewmats.data_ptr();
    p.intrins = (uint64_t)intrins.data_ptr();
    p.dist_coeffs = vkk::or_fallback(dist_coeffs.data_ptr());
    p.aabb = (uint64_t)aabb.data_ptr();
    p.tile_offsets = (uint64_t)tile_offsets.data_ptr();
    p.flatten_ids = (uint64_t)flatten_ids.data_ptr();
    p.out_rgb = (uint64_t)std::get<0>(o.renders).data_ptr();
    p.out_depth = vkk::or_fallback(std::get<1>(o.renders).data_ptr());
    p.out_depth_on = output_depth ? 1u : 0u;
    p.out_normal = vkk::or_fallback(std::get<2>(o.renders).data_ptr());
    p.out_T = (uint64_t)o.render_Ts.data_ptr();
    p.out_last_ids = (uint64_t)o.last_ids.data_ptr();
    p.dist_rgb = (uint64_t)std::get<0>(o.distortions).data_ptr();
    p.dist_depth = (uint64_t)std::get<1>(o.distortions).data_ptr();
    p.dist_normal = (uint64_t)std::get<2>(o.distortions).data_ptr();
    p.out_median = (uint64_t)o.render_median.data_ptr();
    p.score_io = score_io(score, gaussian_ids, num_splats);
    // QUAL-5 C2: null when the caller leaves the accumulator off.
    p.out_max_blending = max_blending_bits.data_ptr()
        ? (uint64_t)max_blending_bits.data_ptr() : 0;
    // Debug contributor dump (card t_a43bf628): engine-armed arena or 0.
    p.tri_dump = g_triangle_fwd_dump.arena;
    p.I = (uint32_t)batch;
    // Triangle is non-packed only: gaussian_ids stays empty and the world
    // index is the flatten id modulo N (the eval3d convention).
    p.N = (uint32_t)num_splats;
    p.n_isects = (uint32_t)flatten_ids.size();
    p.width = image_width;
    p.height = image_height;
    p.tile_width = tile_width;
    p.tile_height = tile_height;
    p.macro_log2 = (uint32_t)macro_log2;
    p.h_stride = (uint32_t)splats_w[6].cols();
    p.c_stride = (uint32_t)splats_w[7].cols();

    // Spec IDs (shader declaration order): 0 = camera model, 1 = dist type,
    // 2 = median, 3 = score map, 4 = distortion tier (declared last).
    backend::vk::SpecList spec{cd.cam, dist_spec(dist_type),
                               output_median ? 1u : 0u,
                               score.enabled() ? 1u : 0u, cd.dist};
    dispatch_raster("rasterize_fwd_triangle.rasterize_fwd_triangle", spec,
                    (uint32_t)batch, tile_width, tile_height, macro_log2,
                    vkk::raster_work(p.n_isects, macro_log2, batch,
                                     image_width, image_height),
                    &p, sizeof(p));

    return std::make_tuple(o.renders, o.render_Ts, o.last_ids, o.distortions,
                           o.render_median);
}

bool rasterize_triangle_fwd_has_max_blending() { return true; }
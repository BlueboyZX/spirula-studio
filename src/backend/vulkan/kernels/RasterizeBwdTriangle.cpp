// Vulkan implementation of the triangle rasterization-backward launch API
// (engine/TriangleKernels.h): the eval3d skeleton of RasterizeBwd.cpp's
// launch_raster_eval3d_bwd with the triangle fragment; the device work runs
// shaders/rasterize_bwd.slang's rasterize_bwd_triangle entry. The file-local
// param mirror and the state-flags helper mirror RasterizeBwd.cpp's
// anonymous-namespace copies (kept local so the triangle file stays
// self-contained).

#include <engine/TriangleKernels.h>

#include "backend/vulkan/kernels/KernelCommon.h"

namespace {

// Mirrors RasterTriangleBwdParams in shaders/rasterize_bwd.slang (35 pointers
// + 14 4-byte scalars).
struct RasterTriangleBwdParams {
    uint64_t means, quats, scales, hardness, ch_coeffs, s_screen;
    uint64_t viewmats, intrins, dist_coeffs, aabb;
    uint64_t tile_offsets, flatten_ids, render_Ts, last_ids;
    uint64_t out_rgb, out_depth, out_normal;
    uint64_t dist_rgb, dist_depth, dist_normal;
    uint64_t v_out_rgb, v_out_depth, v_render_Ts, v_median;
    uint64_t v_dist_rgb, v_dist_depth, v_out_normal, v_dist_normal;
    uint64_t v_means, v_quats, v_scales, v_hardness, v_ch_coeffs;
    uint64_t v_s_screen, v_viewmats;
    uint32_t I, N, n_isects, width, height, tile_width, tile_height,
        macro_log2;
    uint32_t h_stride, c_stride;
    float v_dist_rgb_per_depth;
    uint32_t state_flags;
    uint32_t _pad0;
    uint32_t _pad1;
};
static_assert(sizeof(RasterTriangleBwdParams) == 35 * 8 + 14 * 4,
              "params layout must match the slang struct");

// Mirrors RasterizeBwd.cpp's raster_bwd_state_flags: bit 0 render depth bound,
// bit 2 distortion-rgb-absent, bit 4 v_render_normal bound (rasterize_bwd.slang
// kRbDepthBound / kRbDistRgbFromDepth / kRbNormalBound).
uint32_t triangle_bwd_state_flags(
    const RenderOutput::TensorTuple& render_outputs,
    const RenderOutput::TensorTuple& v_render_outputs,
    const std::optional<RenderOutput::TensorTuple>& v_distortion_outputs) {
    uint32_t f = 0;
    if (std::get<1>(render_outputs).data_ptr() &&
        std::get<1>(v_render_outputs).data_ptr())
        f |= 1u;
    if (v_distortion_outputs.has_value() &&
        !std::get<0>(v_distortion_outputs.value()).data_ptr())
        f |= 2u;
    if (std::get<2>(v_render_outputs).data_ptr())
        f |= 4u;
    return f;
}

}  // namespace

/* API definition matching engine/TriangleKernels.h */

std::tuple<
    std::vector<DeviceTensorFloat2D>,
    std::vector<DeviceTensorFloat2D>,
    DeviceTensor2D<float>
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
) {
    // TS-1 gating (docs/notes/triangle-splatting.md), as the forward:
    // PINHOLE/FISHEYE only.
    const CameraModelType m = cmt(camera_model);
    if (m != CameraModelType::PINHOLE && m != CameraModelType::FISHEYE)
        throw std::runtime_error(
            "rasterize_to_pixels_triangle_bwd: triangle supports PINHOLE/"
            "FISHEYE camera models, got " +
            camera_model);

    if (splats_w.size() < 8 || !splats_w[6].data_ptr() ||
        !splats_w[7].data_ptr())
        throw std::runtime_error(
            "rasterize_to_pixels_triangle_bwd: splats_w needs 8 rows with "
            "hardness [6] + ch_coeffs [7] allocated");
    if (v_splats_w.size() < 8 || !v_splats_w[0].data_ptr() ||
        !v_splats_w[6].data_ptr() || !v_splats_w[7].data_ptr())
        throw std::runtime_error(
            "rasterize_to_pixels_triangle_bwd: v_splats_w needs 8 rows with "
            "the gradient targets allocated");

    const vkk::CamDistSpec cd =
        vkk::cam_dist_spec(camera_model, distortion, false);
    // A triangle always renders a normal (RGB_DN), so the DN / RGB_DN channel
    // sets are always satisfiable: no normal check, mirroring the forward's
    // dist_spec.
    const uint32_t spec_dist = (uint32_t)dist_type;
    const bool md = false;  // median-depth gradient: TS-5
    // Densification accum/max-weight hooks: TS-5 (None keeps kRbCompact on).
    const uint32_t accum_spec = (uint32_t)DensifyAccumMode::None;

    // Opens the raster-backward phase: the screen-gradient buffer shares the
    // tile intersector's arena (POOL_ALIAS_TABLE, core/PoolSlots.h).
    pool_begin_phase(PoolPhase::RasterBwd,
                     v_splats_s.has_value() ? 0
                                            : pool_arena_span_like(splats_s));
    if (!v_splats_s.has_value())
        v_splats_s = PackedTensorArray<SCRT_STRIDE>::zeros_pool(
            splats_s, PoolSlot::RasterBwdVScreen);

    DeviceTensor2D<float> v_viewmats_buf;
    if (need_viewmat_grad) {
        const int64_t total = viewmats.numel() * 4;  // floats
        v_viewmats_buf.resize(PoolSlot::RasterBwdVViewmats, total, 1);
        v_viewmats_buf.zero();
    }

    const uint32_t I = (uint32_t)render_Ts.size<0>();
    const uint32_t tile_height = (uint32_t)tile_offsets.size<1>();
    const uint32_t tile_width = (uint32_t)tile_offsets.size<2>();
    const uint32_t n_isects = (uint32_t)flatten_ids.size();

    if (n_isects > 0) {
        PackedTensorArray<SCRT_STRIDE> sb(splats_s);
        PackedTensorArray<SCRT_STRIDE> vsb(v_splats_s.value());

        RasterTriangleBwdParams p{};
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
        p.render_Ts = (uint64_t)render_Ts.data_ptr();
        p.last_ids = (uint64_t)last_ids.data_ptr();
        p.out_rgb = (uint64_t)std::get<0>(render_outputs).data_ptr();
        p.out_depth = vkk::or_fallback(std::get<1>(render_outputs).data_ptr());
        p.out_normal =
            vkk::or_fallback(std::get<2>(render_outputs).data_ptr());
        if (distortion_fwd_outputs.has_value()) {
            p.dist_rgb = vkk::or_fallback(
                std::get<0>(distortion_fwd_outputs.value()).data_ptr());
            p.dist_depth = vkk::or_fallback(
                std::get<1>(distortion_fwd_outputs.value()).data_ptr());
            p.dist_normal = vkk::or_fallback(
                std::get<2>(distortion_fwd_outputs.value()).data_ptr());
        } else {
            p.dist_rgb = vkk::null_fallback();
            p.dist_depth = vkk::null_fallback();
            p.dist_normal = vkk::null_fallback();
        }
        p.v_out_rgb = (uint64_t)std::get<0>(v_render_outputs).data_ptr();
        p.v_out_depth =
            vkk::or_fallback(std::get<1>(v_render_outputs).data_ptr());
        // A triangle always renders a normal (RGB_DN), so the loss binds
        // v_render_normal; null here faults the kernel under kRbNormalBound
        // (mirrors RasterizeBwd.cpp's 3dgut binding).
        p.v_out_normal =
            vkk::or_fallback(std::get<2>(v_render_outputs).data_ptr());
        p.v_render_Ts = (uint64_t)v_render_Ts.data_ptr();
        p.v_median = vkk::null_fallback();  // md == false
        if (v_distortion_outputs.has_value()) {
            p.v_dist_rgb = vkk::or_fallback(
                std::get<0>(v_distortion_outputs.value()).data_ptr());
            p.v_dist_depth = vkk::or_fallback(
                std::get<1>(v_distortion_outputs.value()).data_ptr());
            p.v_dist_normal = vkk::or_fallback(
                std::get<2>(v_distortion_outputs.value()).data_ptr());
        } else {
            p.v_dist_rgb = vkk::null_fallback();
            p.v_dist_depth = vkk::null_fallback();
            p.v_dist_normal = vkk::null_fallback();
        }
        p.v_dist_rgb_per_depth = v_dist_rgb_per_depth;
        p.state_flags = triangle_bwd_state_flags(render_outputs,
                                                 v_render_outputs,
                                                 v_distortion_outputs);
        p.v_means = (uint64_t)v_splats_w[0].data_ptr();
        p.v_quats = (uint64_t)v_splats_w[1].data_ptr();
        p.v_scales = (uint64_t)v_splats_w[2].data_ptr();
        p.v_hardness = (uint64_t)v_splats_w[6].data_ptr();
        p.v_ch_coeffs = (uint64_t)v_splats_w[7].data_ptr();
        p.v_s_screen = (uint64_t)vsb.raw_data();
        p.v_viewmats = vkk::or_fallback(v_viewmats_buf.data_ptr());
        p.I = I;
        p.N = (uint32_t)num_splats;  // non-packed only
        p.n_isects = n_isects;
        p.width = image_width;
        p.height = image_height;
        p.tile_width = tile_width;
        p.tile_height = tile_height;
        p.macro_log2 = (uint32_t)macro_log2;
        p.h_stride = (uint32_t)splats_w[6].cols();
        p.c_stride = (uint32_t)splats_w[7].cols();

        // Spec IDs as in the 3dgut entry (rasterize_bwd.slang declaration
        // order): cam(0), dist(1), median(2), accum(3), viewmat(4), packed(5),
        // max weight(6), surfel(7), normal(8), distortion(9); kWrapX(10) unused.
        backend::vk::SpecList spec{
            cd.cam,                       // 0: camera model
            spec_dist,                    // 1: distortion type
            md ? 1u : 0u,                 // 2: output median
            accum_spec,                   // 3: accum weight mode (None)
            need_viewmat_grad ? 1u : 0u,  // 4: viewmat grad
            0u,                           // 5: packed (non-packed only)
            0u,                           // 6: max weight (TS-5)
            0u,                           // 7: surfel (not a surfel)
            1u,                           // 8: normal (RGB_DN always)
            cd.dist};                     // 9: distortion coeffs present
        // The triangle nodepth body keeps the normal (always rendered, RGB_DN)
        // and only drops the depth VJP, so an unbound depth gradient is the
        // gate -- unlike the 3dgut entry, which also requires no normal.
        const char* entry =
            (p.state_flags & 1u) == 0 && !md && spec_dist == 0
            ? "rasterize_bwd_nodepth.rasterize_bwd_triangle_nodepth"
            : "rasterize_bwd.rasterize_bwd_triangle";
        vkk::dispatch_ring_budgeted(
            entry, spec, I,
            tile_height << macro_log2, tile_width << macro_log2, &p,
            sizeof(p),
            vkk::raster_work(n_isects, macro_log2, I, image_width,
                             image_height));
    }

    return std::make_tuple(v_splats_w, v_splats_s.value(), v_viewmats_buf);
}
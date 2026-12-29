// Engine setup entrypoints: copy splat/camera/GT inputs to device-resident pool.

#include "engine/Engine.h"
#include "engine/EngineCommon.h"
#include "engine/EngineInternal.h"
#include "engine/EngineState.h"

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <stdexcept>
#include <vector>

// TS-5c anneal shadow (QUAL-3): per-row raw logit, last written mapped value,
// and init flag; plus the seed's parameterization record and the feed's last
// floor (checkpoint plumbing). Rows met first recover via sigma-inverse.
static std::vector<float> s_anneal_raw;
static std::vector<float> s_anneal_written;
static std::vector<uint8_t> s_anneal_init;
static bool s_anneal_param_sigmoid = false;
static float s_anneal_last_floor = 0.0f;

// Numerically stable sigmoid and its clamped inverse. The inverse's clamp at
// the float32 domain edge (|logit| <= ~16.1) only touches splats whose mapped
// opacity sits within ~1e-7 of the floor or of 1 -- invisible by construction.
static float _tri_sigmoid(float x) {
    return x >= 0.0f ? 1.0f / (1.0f + std::exp(-x))
                     : std::exp(x) / (1.0f + std::exp(x));
}
static float _tri_inv_sigmoid(float p) {
    p = p < 1e-7f ? 1e-7f : (p > 1.0f - 1e-7f ? 1.0f - 1e-7f : p);
    return std::log(p / (1.0f - p));
}


void set_data_3dgs(
    int64_t num_splats,
    BufferView<2> means,
    BufferView<2> quats,
    BufferView<2> scales,
    BufferView<2> opacities,
    BufferView<2> features_dc,
    BufferView<3> features_sh,
    int sb_lobes
) {
    ++engine().stochastic.revision;
    int64_t max_num_splats = means.shape[0];
    if (quats.shape[0] != max_num_splats ||
        scales.shape[0] != max_num_splats ||
        opacities.shape[0] != max_num_splats ||
        features_dc.shape[0] != max_num_splats ||
        features_sh.shape[0] != max_num_splats)
        throw std::runtime_error("setData3DGS: max_num_splats mismatch across splat tensors");
    if (max_num_splats < num_splats)
        throw std::runtime_error("setData3DGS: tensor size smaller than num_splats");

    engine().cur_num_splats = num_splats;
    engine().max_num_splats = max_num_splats;
    DevicePool::global().set_splat_counts(engine().cur_num_splats, engine().max_num_splats);

    engine().num_sh = (int)features_sh.shape[1];
    if (sb_lobes < 0 || 2 * sb_lobes > engine().num_sh)
        throw std::runtime_error("setData3DGS: a features_sh row of " +
                                 std::to_string(engine().num_sh) +
                                 " coefficients cannot hold " +
                                 std::to_string(sb_lobes) + " lobes");
    engine().sb_lobes = sb_lobes;

    // Splats are set once and persist on device; subsequent calls are no-ops.
    if (engine().world.initialized) return;

    engine().world.means       = _hv_to_dv<float3>(PoolSlot::WorldMeans, means);
    engine().world.quats       = _hv_to_dv<float4>(PoolSlot::WorldQuats, quats);
    engine().world.scales      = _hv_to_dv<float3>(PoolSlot::WorldScales, scales);
    engine().world.opacities   = _hv_to_dv<float>(PoolSlot::WorldOpacities, opacities);
    engine().world.features_dc = _hv_to_dv<float3>(PoolSlot::WorldFeaturesDc, features_dc);
    engine().world.features_sh = _hv_to_dt2d<float3>(PoolSlot::WorldFeaturesSh, features_sh);
    engine().world.features_sh_seeded = false;
    if (const float* h = (const float*)features_sh.data;
        h && !backend::is_device_pointer(h)) {
        const int64_t n = max_num_splats * 3 * (int64_t)engine().num_sh;
        for (int64_t i = 0; i < n && !engine().world.features_sh_seeded; i++)
            engine().world.features_sh_seeded = h[i] != 0.0f;
    }

    engine().world.initialized = true;
}


// TS-5 triangle: allocate + seed hardness [N, 2] + ch_coeffs [N, 2, 3]. The
// column starts at the linear target; QUAL-3: `sigmoid_param` records the run's
// parameterization (checkpoint marker); the first feed recovers the logit.
void engine_seed_triangle_attrs(float init_opacity, float init_edge_hardness,
                                bool sigmoid_param) {
    auto& w = engine().world;
    const int64_t N = engine().max_num_splats;
    if (N <= 0)
        throw std::runtime_error("engine_seed_triangle_attrs: no splats allocated");
    w.hardness.resize(PoolSlot::WorldHardness, N);
    w.ch_coeffs.resize(PoolSlot::WorldChCoeffs, N, 2);
    std::vector<float2> h((size_t)N, float2{init_opacity, init_edge_hardness});
    backend::memcpy_sync(w.hardness.data_ptr(), h.data(),
                         (size_t)N * sizeof(float2), backend::MemcpyKind::HostToDevice);
    w.ch_coeffs.zero();
    s_anneal_raw.clear();
    s_anneal_written.clear();
    s_anneal_init.clear();
    s_anneal_param_sigmoid = sigmoid_param;
    s_anneal_last_floor = 0.0f;
}


// TS-5c annealing feed, QUAL-3: map the row's opacity through this step's
// floor -- floor + (1-floor)*sigmoid(raw logit) (opaque.py:57-59) -- and own
// hardness.y. The shadow tracks the logit so the map does not compound.
void engine_anneal_feed_step(const AnnealConfig& cfg) {
    auto& w = engine().world;
    if (w.hardness.data_ptr() == nullptr) return;
    const int64_t N = engine_get_cur_num_splats();
    if (N <= 0) return;
    std::vector<float2> h((size_t)N);
    backend::memcpy_sync(h.data(), w.hardness.data_ptr(),
                         (size_t)N * sizeof(float2), backend::MemcpyKind::DeviceToHost);
    // Resize-preserving (TS-5b): densify grows N between feeds; the shadow
    // grows-only (seeding/carry keep it >= cur), and rows it has not seen
    // take the recovery branch below.
    if ((int64_t)s_anneal_raw.size() < N) {
        s_anneal_raw.resize((size_t)N, 0.0f);
        s_anneal_written.resize((size_t)N, 0.0f);
        s_anneal_init.resize((size_t)N, 0);
    }
    const float f = cfg.opacity_floor;
    s_anneal_last_floor = f;
    for (int64_t i = 0; i < N; ++i) {
        float2& r = h[(size_t)i];
        if (!s_anneal_init[(size_t)i]) {
            // First sighting: the device column holds the mapped opacity
            // (carried by densify or seeded); invert it under this step's
            // floor to recover the logit.
            s_anneal_raw[(size_t)i] =
                _tri_inv_sigmoid(f < 1.0f ? (r.x - f) / (1.0f - f) : r.x);
            s_anneal_written[(size_t)i] = r.x;
            s_anneal_init[(size_t)i] = 1;
        } else {
            // raw += Adam's update since the last write-back (the device held
            // exactly what we wrote), then re-map through the sigmoid.
            s_anneal_raw[(size_t)i] += r.x - s_anneal_written[(size_t)i];
        }
        const float mapped = f + (1.0f - f) * _tri_sigmoid(s_anneal_raw[(size_t)i]);
        r.x = mapped;
        s_anneal_written[(size_t)i] = mapped;
        r.y = cfg.hardness;   // the schedule owns the edge-hardness column
    }
    backend::memcpy_sync(w.hardness.data_ptr(), h.data(),
                         (size_t)N * sizeof(float2), backend::MemcpyKind::HostToDevice);
}


// TS-5b shadow handoff: rewritten rows (corner children, new tail) take the
// geometry's parent's raw/written/init state, so the feed's "raw += device -
// written" identity survives the rewrite. Grows the shadow to `new_n`.
void engine_anneal_shadow_carry(int64_t new_n, const int64_t* dst_rows,
                                const int64_t* src_rows, int64_t count) {
    if (new_n > (int64_t)s_anneal_raw.size()) {
        s_anneal_raw.resize((size_t)new_n, 0.0f);
        s_anneal_written.resize((size_t)new_n, 0.0f);
        s_anneal_init.resize((size_t)new_n, 0);
    }
    for (int64_t i = 0; i < count; ++i) {
        const int64_t d = dst_rows[i], s = src_rows[i];
        if (d < 0 || d >= (int64_t)s_anneal_raw.size()) continue;
        if (s < 0 || s >= (int64_t)s_anneal_raw.size()) continue;
        s_anneal_raw[(size_t)d] = s_anneal_raw[(size_t)s];
        s_anneal_written[(size_t)d] = s_anneal_written[(size_t)s];
        s_anneal_init[(size_t)d] = s_anneal_init[(size_t)s];
    }
}


// QUAL-3 checkpoint plumbing: format marker + last floor + resume recovery
// (invert the loaded column under the saved floor into the shadow logits).
// Design: docs/notes/triangle-splatting.md (QUAL-3 section).
const char* engine_checkpoint_triangle_opacity_format() {
    return s_anneal_param_sigmoid ? "sigmoid_v1" : "linear_v1";
}

float engine_anneal_last_floor() {
    return s_anneal_last_floor;
}

void engine_anneal_shadow_resume(int64_t n, float floor_at_save) {
    auto& w = engine().world;
    if (n <= 0 || w.hardness.data_ptr() == nullptr) return;
    if ((int64_t)s_anneal_raw.size() < n) {
        s_anneal_raw.resize((size_t)n, 0.0f);
        s_anneal_written.resize((size_t)n, 0.0f);
        s_anneal_init.resize((size_t)n, 0);
    }
    std::vector<float2> h((size_t)n);
    backend::memcpy_sync(h.data(), w.hardness.data_ptr(),
                         (size_t)n * sizeof(float2), backend::MemcpyKind::DeviceToHost);
    const float f = floor_at_save;
    for (int64_t i = 0; i < n; ++i) {
        s_anneal_raw[(size_t)i] =
            _tri_inv_sigmoid(f < 1.0f ? (h[(size_t)i].x - f) / (1.0f - f) : h[(size_t)i].x);
        s_anneal_written[(size_t)i] = h[(size_t)i].x;
        s_anneal_init[(size_t)i] = 1;
    }
    s_anneal_last_floor = f;
}

// QUAL-5 C1: the screen-size clip's opacity boost. The reference adds
// D*log(o) to the raw logit capped at 5.0 (opaque.py:131-134); the
// boost lands on the shadow logit, re-mapped under this step's floor.
void engine_anneal_clip_boost(int64_t n, float2* host_rows,
                              const int64_t* rows, const float* boosts,
                              int64_t count, float floor_now) {
    auto& w = engine().world;
    if (!s_anneal_param_sigmoid || n <= 0 || count <= 0) return;
    if (w.hardness.data_ptr() == nullptr) return;
    std::vector<float2> h((size_t)n);
    backend::memcpy_sync(h.data(), w.hardness.data_ptr(),
                         (size_t)n * sizeof(float2), backend::MemcpyKind::DeviceToHost);
    if ((int64_t)s_anneal_raw.size() < n) {
        s_anneal_raw.resize((size_t)n, 0.0f);
        s_anneal_written.resize((size_t)n, 0.0f);
        s_anneal_init.resize((size_t)n, 0);
    }
    const float f = floor_now;
    for (int64_t k = 0; k < count; ++k) {
        const int64_t i = rows[k];
        if (i < 0 || i >= n) continue;
        // The feed's delta identity, then the boost: absorb whatever the
        // device column gained since the last write-back before adding.
        if (!s_anneal_init[(size_t)i]) {
            s_anneal_raw[(size_t)i] =
                _tri_inv_sigmoid(f < 1.0f ? (h[i].x - f) / (1.0f - f) : h[i].x);
            s_anneal_written[(size_t)i] = h[i].x;
            s_anneal_init[(size_t)i] = 1;
        } else {
            s_anneal_raw[(size_t)i] += h[i].x - s_anneal_written[(size_t)i];
        }
        s_anneal_raw[(size_t)i] =
            std::min(s_anneal_raw[(size_t)i] + boosts[k], 5.0f);
        const float mapped = f + (1.0f - f) * _tri_sigmoid(s_anneal_raw[(size_t)i]);
        s_anneal_written[(size_t)i] = mapped;
        h[i].x = mapped;
        if (host_rows) host_rows[(size_t)i].x = mapped;
    }
    backend::memcpy_sync(w.hardness.data_ptr(), h.data(),
                         (size_t)n * sizeof(float2), backend::MemcpyKind::HostToDevice);
}


void engine_set_region(BufferView<2> program, BufferView<2> field_bvh,
                       BufferView<2> field_seeds, BufferView<2> camera_bvh,
                       BufferView<2> camera_seeds, BufferView<2> pattern,
                       float outside_weight, float outside_opacity_decay) {
    auto& r = engine().region;
    r = EngineState::Region{};
    if (program.data == nullptr) return;
    r.program = _hv_to_dv<float4>(PoolSlot::EngRegionProgram, program);
    r.field_bvh = _hv_to_dv<float4>(PoolSlot::EngRegionFieldBvh, field_bvh);
    r.field_seeds = _hv_to_dv<float4>(PoolSlot::EngRegionFieldSeeds, field_seeds);
    r.camera_bvh = _hv_to_dv<float4>(PoolSlot::EngRegionCameraBvh, camera_bvh);
    r.camera_seeds = _hv_to_dv<float4>(PoolSlot::EngRegionCameraSeeds, camera_seeds);
    r.pattern = _hv_to_dv<float4>(PoolSlot::EngRegionPattern, pattern);
    r.outside = outside_weight;
    r.opacity_decay = outside_opacity_decay;
}

void set_camera_params(
    int width,
    int height,
    std::string camera_model,
    std::string distortion,
    BufferView<3> viewmats,
    BufferView<2> intrins,
    BufferView<2> dist_coeffs
) {
    engine().camera.width = width;
    engine().camera.height = height;
    engine().camera.model = cmt(camera_model);
    engine().camera.model_str = camera_model;
    engine().camera.distortion = cdt(distortion);
    engine().camera.distortion_str = distortion;
    engine().camera.num = viewmats.shape[0];

    if (intrins.shape[0] != engine().camera.num ||
        dist_coeffs.shape[0] != engine().camera.num)
        throw std::runtime_error("setCameraParams: num_cameras mismatch");

    // [C, 4, 4] floats are [C, 4] float4 rows.
    engine().camera.viewmats = _hv_to_dt2d<float4>(PoolSlot::CamViewmats, viewmats);
    engine().camera.intrins     = _hv_to_dv<float4>(PoolSlot::CamIntrins, intrins);
    engine().camera.dist_coeffs = _hv_to_dt2d<float>(PoolSlot::CamDistCoeffs, dist_coeffs);
}


// An 8-bit image the loss can read as it is stays 8-bit on the device, a
// quarter of the float copy. A device source is copied too: the data
// manager may reuse its buffer for the next batch while this one trains.
static BufferView<4> _upload_gt_rgb(const BufferView<4>& src) {
    if (src.data == nullptr) return {};
    if (src.elem_size != 1 || engine().color_space.image_enabled)
        return as_view(_hv_to_dt3d_gt<float3>(src, PoolSlot::GtRgb, "rgb"));
    BufferView<4> dev = src;
    dev.data = DevicePool::global().acquire<uint8_t>(PoolSlot::GtRgb, dev.numel());
    backend::memcpy_sync(dev.data, src.data, dev.bytes(), backend::MemcpyKind::Auto);
    return dev;
}

void set_training_data(
    BufferView<4> gt_rgb,
    BufferView<4> gt_depth,
    BufferView<4> gt_normal,
    BufferView<4> gt_alpha,
    bool input_depth_is_ray_depth
) {
    StepTimingScope timing(StepPart::Loading, StepScale::Pixels);
    engine().gt.rgb    = _upload_gt_rgb(gt_rgb);
    engine().gt.depth  = _hv_to_dt3d_gt<float>(gt_depth,   PoolSlot::GtDepth,  "depth");
    engine().gt.normal = _hv_to_dt3d_gt<float3>(gt_normal, PoolSlot::GtNormal, "normal");
    // gt_alpha: uint8 mask (0=ignore, 1=keep, 2=segment). Drives has_mask.
    engine().gt.alpha  = _hv_to_dt3d<uint8_t>(PoolSlot::GtAlpha, gt_alpha);
    engine().gt.has_gt    = (gt_rgb.data != nullptr);
    engine().gt.has_mask  = (gt_alpha.data != nullptr);

    // Linear (z) depth -> ray depth, in place on the GPU buffer, before the
    // depth bilateral grid / loss consume it. The rasterizer renders ray
    // depth, so linear supervision depth must be converted to match. Uses the
    // current camera intrinsics (set by set_camera_params just before this),
    // rescaled inside the kernel to the depth map resolution.
    if (!input_depth_is_ray_depth && engine().gt.depth.data_ptr() != nullptr) {
        linear_depth_to_ray_depth_inplace(
            engine().camera.model_str,
        engine().camera.distortion_str,
            engine().camera.intrins,
            engine().camera.dist_coeffs,
            engine().camera.width, engine().camera.height,
            engine().gt.depth
        );
    }

    // Apply image-side color space conversion (linear / wide-gamut -> sRGB)
    // in place on the freshly uploaded GT. No-op when no image color space
    // was configured.
    _engine_color_space_apply_to_gt();
}

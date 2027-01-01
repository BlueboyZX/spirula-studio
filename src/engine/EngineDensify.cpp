// Engine densification step (long-axis-split relocate/add, exploration noise).

#include "engine/ContrastCap.h"
#include "engine/ClusterSeedSteer.h"
#include "engine/CoverageSteer.h"
#include "engine/CubeKnob.h"
#include "engine/Engine.h"
#include "engine/EngineCommon.h"
#include "engine/EngineDebug.h"
#include "engine/EngineInternal.h"
#include "engine/EngineState.h"
#include "engine/ScaleOpacitySteer.h"
#include "engine/TriangleDensify.h"
#include "core/Env.h"
#include "shaders/aabb16.h"

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <random>
#include <unordered_set>
#include <vector>


// One damped Richardson-Lucy step of the learned score, when this step's
// raster bwd accumulated the ratio map. The prior follows the stats it leaves
// one step late, through a readout that never waits on the device.
static void _learned_score_step(int64_t num_splats, const DensifyConfig& cfg,
                                DeviceVector<float>& radii,
                                DeviceVector<float2>& accum_buf,
                                DeviceVector<float>& oversize) {
    constexpr float kPriorRate = 0.1f;
    auto& ls = engine().learned_score;
    static AsyncReadout<float> stats_readout(2);
    float mean_log = NAN;
    if (ls.stats_pending) {
        const float* h = stats_readout.read_previous();
        if (h && h[1] > 0.0f) mean_log = h[0] / h[1];
        ls.stats_pending = false;
    }
    const bool ratio_map = ls.ratio_map;
    ls.ratio_map = false;
    if (ratio_map && engine().fwd.accum_mode == DensifyAccumMode::Avg &&
        engine().fwd.accum_weight.data_ptr() != nullptr) {
        // With the prior this step's forward rendered; the new one is next step's.
        ls.stats.resize(PoolSlot::EngLearnedScoreStats, 2);
        ls.stats.zero();
        densify_learned_score_tensor(num_splats, ls.power, cfg.learned_score_rate,
                                     ls.log_prior, cfg.learned_score_pull, radii,
                                     engine().fwd.accum_weight,
                                     accum_buf, cfg.max_screen_size, oversize, ls.stats);
        stats_readout.issue(ls.stats.data_ptr());
        ls.stats_pending = true;
    }
    if (std::isfinite(mean_log)) {
        ls.log_prior = ls.has_prior ? ls.log_prior + kPriorRate * (mean_log - ls.log_prior)
                                    : mean_log;
        ls.has_prior = true;
    }
}


// SS_DENSIFY_SCORE_LOG=1: the share of the draw's weight held by each fifth
// of the splats ranked by world size, smallest first, in English like the
// other deep diagnostics. Large splats are where the background lives.
static void _log_score_by_size(int step, int64_t n) {
    static const bool on = [] {
        const char* v = spirula::env("DENSIFY_SCORE_LOG");
        return v && *v && v[0] != '0';
    }();
    if (!on || n <= 0) return;
    const auto& opt = engine().optim;
    const DeviceVector<float2>& score =
        opt.densify_sample_score.data_ptr() ? opt.densify_sample_score : opt.accum_buffer;
    std::vector<float2> h_score((size_t)n);
    std::vector<float3> h_scale((size_t)n);
    backend::memcpy_sync(h_score.data(), score.data_ptr(), (size_t)n * sizeof(float2),
                         backend::MemcpyKind::DeviceToHost);
    backend::memcpy_sync(h_scale.data(), engine().world.scales.data_ptr(),
                         (size_t)n * sizeof(float3), backend::MemcpyKind::DeviceToHost);
    std::vector<std::pair<float, float>> size_score((size_t)n);
    double total = 0.0;
    for (int64_t i = 0; i < n; ++i) {
        const float3 l = h_scale[(size_t)i];
        const float w = std::isfinite(h_score[(size_t)i].x) ? std::max(h_score[(size_t)i].x, 0.0f) : 0.0f;
        size_score[(size_t)i] = {std::max(l.x, std::max(l.y, l.z)), w};
        total += w;
    }
    std::sort(size_score.begin(), size_score.end(),
              [](const auto& a, const auto& b) { return a.first < b.first; });
    double part[5] = {0, 0, 0, 0, 0}, top1 = 0.0;
    for (int64_t i = 0; i < n; ++i) {
        part[std::min<int64_t>(4, i * 5 / n)] += size_score[(size_t)i].second;
        if (i >= n - std::max<int64_t>(1, n / 100)) top1 += size_score[(size_t)i].second;
    }
    const double t = std::max(total, 1e-30);
    std::vector<float> pos;
    for (const auto& ss : size_score)
        if (ss.second > 0.0f) pos.push_back(ss.second);
    std::sort(pos.begin(), pos.end());
    auto q = [&](double f) {
        return pos.empty() ? 0.0f : pos[std::min(pos.size() - 1, (size_t)(f * (double)pos.size()))];
    };
    std::fprintf(stderr, "[score] step %d: draw weight by size fifth %.1f%% %.1f%% %.1f%% %.1f%% "
                         "%.1f%%, largest 1%% %.1f%%; score p10 %.3g p50 %.3g p90 %.3g "
                         "p99 %.3g, positive %.1f%%\n",
                 step, 100 * part[0] / t, 100 * part[1] / t, 100 * part[2] / t,
                 100 * part[3] / t, 100 * part[4] / t, 100 * top1 / t, q(0.1), q(0.5),
                 q(0.9), q(0.99), 100.0 * (double)pos.size() / (double)n);
}


static bool _stats_log_on() {
    static const bool on = [] {
        const char* v = spirula::env("DENSIFY_STATS_LOG");
        return v && *v && v[0] != '0';
    }();
    return on;
}

// What a refine step found, gathered before it changes anything.
struct RefineStats {
    bool    valid = false;
    int64_t dead_opacity = 0, dead_weight = 0, dead_stale = 0;
    float   alpha_p10 = 0, alpha_p50 = 0, alpha_p90 = 0, low05 = 0, marginal = 0;
    float   floor = 0, under_floor = 0, draw_under_floor = 0;
};

// SS_DENSIFY_STATS_LOG: dead by cause and the live opacity distribution, read
// back to the host. `floor` is the split floor, or 0.25 for reference when off.
static void _refine_stats(int64_t n, const DensifyConfig& cfg, float split_opacity_k,
                          bool dead_by_opacity, DeviceVector<float>& max_weight,
                          float min_weight, RefineStats& stats) {
    auto& opt = engine().optim;
    const DeviceVector<float2>& dv_score =
        opt.densify_sample_score.data_ptr() ? opt.densify_sample_score : opt.accum_buffer;
    if (n <= 0 || dv_score.data_ptr() == nullptr) return;
    const size_t N = (size_t)n;
    std::vector<float> logit(N), weight;
    std::vector<float2> score(N);
    std::vector<uint32_t> visit;
    backend::memcpy_sync(logit.data(), engine().world.opacities.data_ptr(), N * sizeof(float),
                         backend::MemcpyKind::DeviceToHost);
    backend::memcpy_sync(score.data(), dv_score.data_ptr(), N * sizeof(float2),
                         backend::MemcpyKind::DeviceToHost);
    if (max_weight.data_ptr() != nullptr) {
        weight.resize(N);
        backend::memcpy_sync(weight.data(), max_weight.data_ptr(), N * sizeof(float),
                             backend::MemcpyKind::DeviceToHost);
    }
    if (opt.visit_counters.data_ptr() != nullptr && cfg.dead_after_steps > 0) {
        visit.resize(N);
        backend::memcpy_sync(visit.data(), opt.visit_counters.data_ptr(), N * sizeof(uint32_t),
                             backend::MemcpyKind::DeviceToHost);
    }
    stats.floor = cfg.min_split_opacity > 0.0f ? cfg.min_split_opacity : 0.25f;
    std::vector<float> live_alpha;
    live_alpha.reserve(N);
    double w_all = 0, w_under = 0;
    int64_t low = 0, marginal = 0, under = 0;
    for (size_t i = 0; i < N; ++i) {
        const float a = 1.0f / (1.0f + std::exp(-logit[i]));
        if (dead_by_opacity && a <= cfg.min_opacity) { ++stats.dead_opacity; continue; }
        if (!weight.empty() && weight[i] <= min_weight) { ++stats.dead_weight; continue; }
        if (!visit.empty() && visit_unrendered_steps(visit[i]) >= (uint32_t)cfg.dead_after_steps) {
            ++stats.dead_stale;
            continue;
        }
        live_alpha.push_back(a);
        low += a < 0.05f;
        marginal += a * split_opacity_k <= cfg.min_opacity;
        const float w = std::isfinite(score[i].x) ? std::max(score[i].x, 0.0f) : 0.0f;
        w_all += w;
        if (a < stats.floor) { ++under; w_under += w; }
    }
    if (!live_alpha.empty()) {
        auto q = [&](double f) {
            const size_t k = std::min(live_alpha.size() - 1, (size_t)(f * (double)live_alpha.size()));
            std::nth_element(live_alpha.begin(), live_alpha.begin() + (std::ptrdiff_t)k, live_alpha.end());
            return live_alpha[k];
        };
        const double live = (double)live_alpha.size();
        stats.alpha_p10 = q(0.1);
        stats.alpha_p50 = q(0.5);
        stats.alpha_p90 = q(0.9);
        stats.low05 = (float)((double)low / live);
        stats.marginal = (float)((double)marginal / live);
        stats.under_floor = (float)((double)under / live);
        stats.draw_under_floor = (float)(w_under / std::max(w_all, 1e-30));
    }
    stats.valid = true;
}


void engine_max_weight_begin_step(int step, int max_steps, const DensifyConfig& cfg) {
    StepTimingScope timing(StepPart::Densify, StepScale::Splats);
    auto& mw = engine().max_weight;
    const bool track = densify_scoring_active(cfg, step, max_steps)
        && cfg.dead_criterion != DeadCriterion::Opacity;
    if (!track) {
        if (mw.value.data_ptr() != nullptr)
            DevicePool::global().free(PoolSlot::EngMaxWeight);
        mw = EngineState::MaxWeight{};
        return;
    }
    if (mw.value.data_ptr() == nullptr || mw.value.size() != engine().max_num_splats) {
        mw.value.resize(PoolSlot::EngMaxWeight, engine().max_num_splats);
        densify_max_weight_init_tensor(engine().cur_num_splats, engine().world.opacities,
                                       mw.value);
        mw.base_step = step;
    }
    mw.half_life = std::max(cfg.max_weight_half_life, 1.0f);
    // Keeps step_scale, and so the stored values, within 2^32.
    if ((float)(step - mw.base_step) > 32.0f * mw.half_life) {
        densify_max_weight_scale_tensor(
            engine().cur_num_splats,
            std::exp2(-(float)(step - mw.base_step) / mw.half_life), mw.value);
        mw.base_step = step;
    }
    mw.step_scale = std::exp2((float)(step - mw.base_step) / mw.half_life);
}


// The least share a round relocates: all of it at first, none as refinement
// ends. A run of more rounds than kMinRelocateRounds spreads the same total.
static float _min_relocate_share(const DensifyConfig& cfg, int step, int max_steps) {
    const int stop = densify_stop_step(cfg.refine_stop_iter, cfg.refine_stop_num_iter, max_steps);
    const float left = 1.0f - (float)step / (float)std::max(stop, 1);
    const float rounds = std::max((float)stop / (float)std::max(cfg.refine_every, 1), 1.0f);
    return cfg.min_relocate_fraction * std::max(left, 0.0f)
        * std::min(kMinRelocateRounds / rounds, 1.0f);
}

// TS-5b triangle densify: the native densify kernels are radii-keyed and the
// split kernel is a long-axis quat/scale split triangles cannot use, so this
// branch reads world rows to host, does the machinery there, writes back.

namespace {

// opaque.py OpaqueStrategy constants the triangle branch reads.
constexpr float kTriHardPruneOpacity    = 0.2f;   // opaque.py :39
constexpr float kTriGradualPruneOpacity = 0.45f;  // opaque.py :40
constexpr float kTriMinOpacityScale     = 0.005f; // opaque.py :245
constexpr float kTriNoiseGateSkip       = 1e-6f;  // gate ~ 0: splat stays put

// One subdivided child row: geometry only; attributes carry by row index.
struct TriChild { float mean[3]; float quat[4]; float scale[3]; };

// Deterministic per-step rng (the Python strategy draws from torch's global
// generator; a fixed seed per step keeps runs reproducible).
std::mt19937 _tri_rng(int step) {
    return std::mt19937(0x9e3779b9u ^ ((uint32_t)step * 2654435761u));
}

}  // namespace

// Reads world rows [0, n) to host for the triangle branch.
static void _tri_read_rows(int64_t n, std::vector<float3>& means,
                           std::vector<float4>& quats,
                           std::vector<float3>& scales,
                           std::vector<float2>& hard) {
    const auto& w = engine().world;
    means.resize((size_t)n);
    quats.resize((size_t)n);
    scales.resize((size_t)n);
    hard.resize((size_t)n);
    backend::memcpy_sync(means.data(), w.means.data_ptr(),
                         (size_t)n * sizeof(float3), backend::MemcpyKind::DeviceToHost);
    backend::memcpy_sync(quats.data(), w.quats.data_ptr(),
                         (size_t)n * sizeof(float4), backend::MemcpyKind::DeviceToHost);
    backend::memcpy_sync(scales.data(), w.scales.data_ptr(),
                         (size_t)n * sizeof(float3), backend::MemcpyKind::DeviceToHost);
    backend::memcpy_sync(hard.data(), w.hardness.data_ptr(),
                         (size_t)n * sizeof(float2), backend::MemcpyKind::DeviceToHost);
}

// Writes world rows [0, n) back from host.
static void _tri_write_rows(int64_t n, const std::vector<float3>& means,
                            const std::vector<float4>& quats,
                            const std::vector<float3>& scales,
                            const std::vector<float2>& hard) {
    auto& w = engine().world;
    backend::memcpy_sync(w.means.data_ptr(), means.data(),
                         (size_t)n * sizeof(float3), backend::MemcpyKind::HostToDevice);
    backend::memcpy_sync(w.quats.data_ptr(), quats.data(),
                         (size_t)n * sizeof(float4), backend::MemcpyKind::HostToDevice);
    backend::memcpy_sync(w.scales.data_ptr(), scales.data(),
                         (size_t)n * sizeof(float3), backend::MemcpyKind::HostToDevice);
    backend::memcpy_sync(w.hardness.data_ptr(), hard.data(),
                         (size_t)n * sizeof(float2), backend::MemcpyKind::HostToDevice);
}

// Attribute carry for the triangle branch: ch_coeffs [n,2], features_dc [n],
// features_sh [n,K]. The forward kernels read all three per splat, so children
// that do not inherit them render black (the native split/clone lack them).
struct TriAttrs {
    std::vector<float3> ch;
    std::vector<float3> dc;
    std::vector<float3> sh;
    int64_t ch_cols = 2;
    int64_t sh_cols = 0;
};

static void _tri_read_attrs(int64_t n, TriAttrs& a) {
    auto& w = engine().world;
    a.ch_cols = w.ch_coeffs.size<1>();
    a.sh_cols = w.features_sh.size<1>();
    a.ch.resize((size_t)n * (size_t)a.ch_cols);
    a.dc.resize((size_t)n);
    a.sh.resize((size_t)n * (size_t)a.sh_cols);
    backend::memcpy_sync(a.ch.data(), w.ch_coeffs.data_ptr(),
                         (size_t)n * (size_t)a.ch_cols * sizeof(float3),
                         backend::MemcpyKind::DeviceToHost);
    backend::memcpy_sync(a.dc.data(), w.features_dc.data_ptr(),
                         (size_t)n * sizeof(float3), backend::MemcpyKind::DeviceToHost);
    backend::memcpy_sync(a.sh.data(), w.features_sh.data_ptr(),
                         (size_t)n * (size_t)a.sh_cols * sizeof(float3),
                         backend::MemcpyKind::DeviceToHost);
}

static void _tri_write_attrs(int64_t n, const TriAttrs& a) {
    auto& w = engine().world;
    backend::memcpy_sync(w.ch_coeffs.data_ptr(), a.ch.data(),
                         (size_t)n * (size_t)a.ch_cols * sizeof(float3),
                         backend::MemcpyKind::HostToDevice);
    backend::memcpy_sync(w.features_dc.data_ptr(), a.dc.data(),
                         (size_t)n * sizeof(float3), backend::MemcpyKind::HostToDevice);
    backend::memcpy_sync(w.features_sh.data_ptr(), a.sh.data(),
                         (size_t)n * (size_t)a.sh_cols * sizeof(float3),
                         backend::MemcpyKind::HostToDevice);
}

// MCMC noise for triangles (opaque.py :242-251 + densify.slang's triangle
// kernel): displace means along the edge-vector covariance, gated by a
// sigmoid around the low-opacity band, amplitude scaled by the anneal floor.
static void _tri_noise_step(int step, const DensifyConfig& cfg) {
    const int64_t n = engine().cur_num_splats;
    if (n <= 0) return;
    const float f = cfg.triangle_anneal_floor;
    // The floor band narrows the noise as the ramp rises; past 0.45 it is 0.
    const float band = std::max(1.0f - f / kTriGradualPruneOpacity, 0.0f);
    if (band <= 0.0f || cfg.triangle_noise_scaler <= 0.0f) return;
    const float min_op = kTriMinOpacityScale * band;
    const float k = 0.5f / min_op;
    const float x0 = 1.0f - min_op;
    auto& w = engine().world;

    // Gate pre-pass on hardness only: when no splat sits inside the band the
    // geometry round-trip is skipped entirely (the common late-run case).
    std::vector<float2> hard((size_t)n);
    backend::memcpy_sync(hard.data(), w.hardness.data_ptr(),
                         (size_t)n * sizeof(float2), backend::MemcpyKind::DeviceToHost);
    std::vector<int64_t> passers;
    std::vector<float> gates;
    for (int64_t i = 0; i < n; ++i) {
        const float hx = hard[(size_t)i].x;
        if (!std::isfinite(hx)) continue;
        // Probability quantity = the reference's bare sigmoid of the learned
        // value: under QUAL-3 (col - floor)/(1 - floor) IS sigma(logit);
        // anneal off keeps the TS-5b sigma(col).
        const float opac = cfg.triangle_anneal_on
            ? (f < 1.0f ? (hx - f) / (1.0f - f) : hx)
            : 1.0f / (1.0f + std::exp(-hx));
        const float gate = 1.0f / (1.0f + std::exp(-k * ((1.0f - opac) - x0)));
        if (gate >= kTriNoiseGateSkip) {
            passers.push_back(i);
            gates.push_back(gate);
        }
    }
    if (passers.empty()) return;

    std::vector<float3> means, scales;
    std::vector<float4> quats;
    _tri_read_rows(n, means, quats, scales, hard);

    std::mt19937 rng = _tri_rng(step);
    std::uniform_real_distribution<float> u01(0.0f, 1.0f);
    bool dirty = false;
    float cached = 0.0f;
    bool has_cached = false;
    for (size_t t = 0; t < passers.size(); ++t) {
        const int64_t i = passers[t];
        const float3 m = means[(size_t)i];
        const float4 q = quats[(size_t)i];
        const float3 s = scales[(size_t)i];
        float verts[3][3];
        triangle_densify::verts_from_row(&m.x, &q.x, &s.x, verts);
        float vertc[3] = { 0.0f, 0.0f, 0.0f };
        for (int v = 0; v < 3; ++v)
            for (int j = 0; j < 3; ++j) vertc[j] += verts[v][j];
        for (int j = 0; j < 3; ++j) vertc[j] /= 3.0f;
        float d[3][3];
        for (int v = 0; v < 3; ++v)
            for (int j = 0; j < 3; ++j) d[v][j] = verts[v][j] - vertc[j];
        // dn = 0.5 * min|di| * normalize(cross(d0, d1)); degenerate -> skip.
        float cr[3] = { d[0][1] * d[1][2] - d[0][2] * d[1][1],
                        d[0][2] * d[1][0] - d[0][0] * d[1][2],
                        d[0][0] * d[1][1] - d[0][1] * d[1][0] };
        const float crl = std::sqrt(cr[0] * cr[0] + cr[1] * cr[1] + cr[2] * cr[2]);
        if (crl < 1e-12f) continue;
        const float l0 = std::sqrt(d[0][0] * d[0][0] + d[0][1] * d[0][1] + d[0][2] * d[0][2]);
        const float l1 = std::sqrt(d[1][0] * d[1][0] + d[1][1] * d[1][1] + d[1][2] * d[1][2]);
        const float l2 = std::sqrt(d[2][0] * d[2][0] + d[2][1] * d[2][1] + d[2][2] * d[2][2]);
        const float dns = 0.5f * std::min(l0, std::min(l1, l2)) / crl;
        const float dn[3] = { cr[0] * dns, cr[1] * dns, cr[2] * dns };
        // covar = 0.5 * (outer(d0) + outer(d1) + outer(d2) + outer(dn)) / 3.5
        float cov[3][3] = { { 0.0f, 0.0f, 0.0f }, { 0.0f, 0.0f, 0.0f },
                            { 0.0f, 0.0f, 0.0f } };
        const float* vecs[4] = { d[0], d[1], d[2], dn };
        for (int e = 0; e < 4; ++e)
            for (int r = 0; r < 3; ++r)
                for (int c = 0; c < 3; ++c)
                    cov[r][c] += vecs[e][r] * vecs[e][c];
        const float cs = 0.5f / 3.5f;
        for (int r = 0; r < 3; ++r)
            for (int c = 0; c < 3; ++c) cov[r][c] *= cs;
        // xi ~ N(0, I): Box-Muller pairs, the second value cached across use.
        // (The reference's randn3 is a state-hash stream; a seeded rng stream
        // is equivalent per run.)
        float xi[3];
        for (int t2 = 0; t2 < 3; ++t2) {
            if (has_cached) { xi[t2] = cached; has_cached = false; continue; }
            const float u1 = std::max(u01(rng), 1e-7f);
            const float u2 = u01(rng);
            const float rr = std::sqrt(-2.0f * std::log(u1));
            xi[t2] = rr * std::cos(6.2831853f * u2);
            cached = rr * std::sin(6.2831853f * u2);
            has_cached = true;
        }
        // disp = covar * xi * scaler * gate.
        const float g = gates[t];
        float disp[3];
        for (int r = 0; r < 3; ++r) {
            disp[r] = (cov[r][0] * xi[0] + cov[r][1] * xi[1] + cov[r][2] * xi[2])
                      * cfg.triangle_noise_scaler * g;
            if (!std::isfinite(disp[r])) disp[r] = 0.0f;
        }
        means[(size_t)i].x += disp[0];
        means[(size_t)i].y += disp[1];
        means[(size_t)i].z += disp[2];
        dirty = true;
    }
    if (!dirty) return;
    backend::memcpy_sync(w.means.data_ptr(), means.data(),
                         (size_t)n * sizeof(float3), backend::MemcpyKind::HostToDevice);
}

// QUAL-5 C1: the reference screen-size clip (opaque.py:125-135). Radii
// come from this step's packed AABBs (fwd.aabb, [C,N]); oversize rows
// shrink in log-scale space and boost their logit via the anneal shadow.

// QUAL-7 P2 (TS-C1-CLAMP): the packed box is image-clamped, so off-screen
// reach hides from it; the reference clips on UNCLAMPED extents
// (eval3d.slang:95-110). PINHOLE+DistNone re-projects the vertices host-side.
static void _tri_screen_clip(int step, const DensifyConfig& cfg, int64_t cur,
                             const std::vector<float3>& means,
                             const std::vector<float4>& quats,
                             std::vector<float3>& scales,
                             std::vector<float2>& hard) {
    const float limit = cfg.max_screen_size;
    if (!(limit > 0.0f) || cur <= 0) return;
    const auto& aabb_t = engine().fwd.aabb;
    if (aabb_t.data_ptr() == nullptr) return;
    const uint32_t W = engine().camera.width;
    const uint32_t H = engine().camera.height;
    if (W == 0 || H == 0) return;
    const int64_t total = aabb_t.numel();
    if (total % cur != 0) return;
    const int64_t n_cams = total / cur;
    std::vector<uint2> boxes((size_t)total);
    backend::memcpy_sync(boxes.data(), aabb_t.data_ptr(),
                         (size_t)total * sizeof(uint2),
                         backend::MemcpyKind::DeviceToHost);
    std::vector<float4> intr((size_t)n_cams);
    backend::memcpy_sync(intr.data(), engine().camera.intrins.data_ptr(),
                         (size_t)n_cams * sizeof(float4),
                         backend::MemcpyKind::DeviceToHost);
    // QUAL-7 P2 gate: the host mirror is exact for PINHOLE + DistNone only
    // (the receipt cameras); a stale camera table or a wide batch (the host
    // loop is O(cur * n_cams)) keeps the clamped decode.
    static bool s_unclamped_logged = false;
    const bool unclamped =
        engine().camera.model == CameraModelType::PINHOLE &&
        engine().camera.distortion == CameraDistortionType::None &&
        n_cams == (int64_t)engine().camera.num && n_cams <= 8;
    if (!unclamped && !s_unclamped_logged) {
        s_unclamped_logged = true;
        std::fprintf(stderr,
                     "[densify] step=%d clip-unclamped: off (model=%d distortion=%s "
                     "cams=%lld num=%d) -- clamped decode\n",
                     step, (int)engine().camera.model,
                     engine().camera.distortion_str.c_str(),
                     (long long)n_cams, engine().camera.num);
    }
    std::vector<float> vms;
    if (unclamped) {
        vms.resize((size_t)n_cams * 16);
        backend::memcpy_sync(vms.data(), engine().camera.viewmats.data_ptr(),
                             (size_t)n_cams * 16 * sizeof(float),
                             backend::MemcpyKind::DeviceToHost);
    }
    std::vector<int64_t> rows;
    std::vector<float> boosts;
    const float ix = (float)W * (1.0f / SS_AABB16_Q);
    const float iy = (float)H * (1.0f / SS_AABB16_Q);
    int64_t fired = 0, clamped_would = 0, caught = 0;
    // Contrast cap (ts-probe-contrast-cap): rows the gate caught that the
    // base limit would have spared (0 when the cap is OFF).
    int64_t marginal = 0;
    for (int64_t i = 0; i < cur; ++i) {
        float radius = 0.0f;
        float applied = 0.0f;
        float verts[3][3] = {};
        const float3 m = means[(size_t)i];
        if (unclamped) {
            const float4 q = quats[(size_t)i];
            const float3 s = scales[(size_t)i];
            triangle_densify::verts_from_row(&m.x, &q.x, &s.x, verts);
        }
        for (int64_t c = 0; c < n_cams; ++c) {
            const uint2 a = boxes[(size_t)(c * cur + i)];
            const float fx = intr[(size_t)c].x;
            const float fy = intr[(size_t)c].y;
            if (!(fx > 0.0f) || !(fy > 0.0f)) continue;
            const float r = triangle_densify::tri_screen_radius(
                ((float)SS_AABB16_HI(a.x) - (float)SS_AABB16_LO(a.x)) * ix,
                ((float)SS_AABB16_HI(a.y) - (float)SS_AABB16_LO(a.y)) * iy,
                fx, fy, (float)W, (float)H);
            if (std::isfinite(r)) radius = std::max(radius, r);
            // Only rows the device wrote a valid box for; a mirror rejection
            // (float boundary, non-finite arithmetic) keeps this camera's
            // clamped radius -- the QUAL-5 C1 behavior, per camera.
            float use = r;
            if (unclamped && (a.x != 0u || a.y != 0u)) {
                const float4 it = intr[(size_t)c];
                float ru = 0.0f;
                if (triangle_densify::tri_screen_radius_unclamped(
                        &m.x, verts, &vms[(size_t)c * 16],
                        it.x, it.y, it.z, it.w, hard[(size_t)i].y,
                        (float)W, (float)H, &ru))
                    use = ru;
            }
            if (std::isfinite(use)) applied = std::max(applied, use);
        }
        // Contrast cap (ts-probe-contrast-cap, card t_94b7ab29): per-row
        // effective limit. OFF or key not firing -> base limit, so the OFF
        // path's clip math is byte-identical.
        const float eff_limit = contrast_cap_effective_limit(i, limit);
        if (unclamped) {
            fired += applied > limit;
            clamped_would += radius > limit;
            caught += (applied > limit) && !(radius > limit);
        }
        // Rows the gate caught that the base limit would have spared.
        if (eff_limit < limit && applied > eff_limit && applied <= limit)
            ++marginal;
        // D=3: the reference adds scales.shape[-1] * log(o) (opaque.py:132).
        const float lg = triangle_densify::tri_screen_clip_log(
            applied, eff_limit, cfg.max_screen_size_clip_hardness);
        if (!(lg > 0.0f)) continue;
        scales[(size_t)i].x -= lg;
        scales[(size_t)i].y -= lg;
        scales[(size_t)i].z -= lg;
        rows.push_back(i);
        boosts.push_back(3.0f * lg);
    }
    if (unclamped)
        std::fprintf(stderr,
                     "[densify] step=%d clip-unclamped: fired=%lld clamped_would=%lld "
                     "caught=%lld n=%lld cams=%lld limit=%.3f\n",
                     step, (long long)fired, (long long)clamped_would,
                     (long long)caught, (long long)cur, (long long)n_cams,
                     (double)limit);
    if (contrast_cap_enabled()) {
        // Gate-fire telemetry (card gate 3): key distribution + capped
        // counts per densify decision; receipts check bench-region keys skew
        // HIGH vs clean (offline: streak p50 0.831 vs clean 0.169).
        int64_t measured = 0, fired_n = 0;
        double p10 = 0.0, p50 = 0.0, p90 = 0.0, refresh_ms = 0.0;
        contrast_cap_round_stats(measured, fired_n, p10, p50, p90, refresh_ms);
        std::fprintf(stderr,
                     "[contrast-cap] step=%d rows=%lld measured=%lld fired=%lld "
                     "marginal=%lld p10=%.4f p50=%.4f p90=%.4f refresh_ms=%.1f "
                     "cache_MB=%.1f\n",
                     step, (long long)cur, (long long)measured,
                     (long long)fired_n, (long long)marginal, p10, p50, p90,
                     refresh_ms, (double)contrast_cap_cache_bytes() / 1e6);
    }
    if (rows.empty()) return;
    engine_anneal_clip_boost(cur, hard.data(), rows.data(), boosts.data(),
                             (int64_t)rows.size(), cfg.triangle_anneal_floor);
}

// QUAL-5 C2: rows an epoch boundary marked for the next refine round's dead
// set. Cleared when consumed and at the warmup reset.
static std::vector<int64_t> s_mb_pending;

// QUAL-5 C2: zero the accumulator's live rows (epoch reset).
static void _tri_mb_clear(int64_t cur) {
    auto& mb = engine().optim.mb_bits;
    if (mb.data_ptr() == nullptr || cur <= 0) return;
    std::vector<float> z((size_t)cur, 0.0f);
    backend::memcpy_sync(mb.data_ptr(), z.data(), (size_t)cur * sizeof(float),
                         backend::MemcpyKind::HostToDevice);
}

// QUAL-5 C2: rows whose epoch peak vis stayed under min_opacity join the
// next refine round's dead set (opaque.py:329-348); accumulator resets.
static void _tri_mb_mark(const DensifyConfig& cfg, int64_t cur, int step) {
    auto& mb = engine().optim.mb_bits;
    if (mb.data_ptr() == nullptr || cur <= 0) return;
    std::vector<float> vals((size_t)cur);
    backend::memcpy_sync(vals.data(), mb.data_ptr(),
                         (size_t)cur * sizeof(float),
                         backend::MemcpyKind::DeviceToHost);
    int64_t marked = 0;
    for (int64_t i = 0; i < cur; ++i)
        if (triangle_densify::tri_mb_prune(vals[(size_t)i], cfg.min_opacity)) {
            s_mb_pending.push_back(i);
            ++marked;
        }
    _tri_mb_clear(cur);
    std::fprintf(stderr, "[densify] step=%d mb-boundary marked=%lld n=%lld\n",
                 step, (long long)marked, (long long)cur);
}

// TS-5b triangle densify branch: relocate (subdivision into dead slots) +
// add (corner children into new tail rows) + per-step MCMC noise, mirroring
// opaque.py's densify(); growth clamps to the pool cap.
static int64_t _engine_densify_triangle(int step, int max_steps, const DensifyConfig& cfg) {
    const int64_t cur = engine().cur_num_splats;
    const int64_t max_n = engine().max_num_splats;
    if (cur <= 0 || max_n <= 0) return 0;
    auto& w = engine().world;
    if (w.means.data_ptr() == nullptr || w.hardness.data_ptr() == nullptr) return 0;

    int64_t num_added = 0;
    // Cube knob (card t_1b9fa053): the live row count after any removal;
    // equals cur on every non-knob path.
    int64_t cur_now = cur;
    const bool refine_round = cfg.refine_every > 0 && step >= cfg.refine_every &&
                              step % cfg.refine_every == 0;
    std::vector<int64_t> carry_dst, carry_src;   // attribute + shadow carry pairs

    // QUAL-5 C2: epoch-boundary visibility prune (opaque.py:203-211); the
    // fwd accumulator IS the epoch running max, boundaries join marked rows
    // to the next refine round's dead set.
    if (cfg.n_train_cameras > 0 &&
        engine().optim.mb_bits.data_ptr() != nullptr) {
        engine().optim.mb_seen += engine().camera.num;
        if (step == cfg.triangle_warmup_step) {
            engine().optim.mb_seen = 0;
            s_mb_pending.clear();
            _tri_mb_clear(cur);
        } else if (step > cfg.triangle_warmup_step &&
                   engine().optim.mb_seen > cfg.n_train_cameras) {
            engine().optim.mb_seen = 0;
            _tri_mb_mark(cfg, cur, step);
        }
    }

    if (refine_round) {
        std::vector<float3> means, scales;
        std::vector<float4> quats;
        std::vector<float2> hard;
        _tri_read_rows(cur, means, quats, scales, hard);
        // Contrast cap (ts-probe-contrast-cap, card t_94b7ab29): refresh the
        // per-splat GT-contrast key before the clip consumes it; full pass
        // every refine round (staleness <= 1 round), no-op when OFF.
        contrast_cap_refresh(cur,
                             reinterpret_cast<const float*>(means.data()),
                             reinterpret_cast<const float*>(quats.data()),
                             reinterpret_cast<const float*>(scales.data()));
        // QUAL-5 C1: clip before the masks -- the reference's _update_state
        // clips before its densify reads the boosted opacities.
        _tri_screen_clip(step, cfg, cur, means, quats, scales, hard);
        std::mt19937 rng = _tri_rng(step);
        // Coverage steer (card t_521cadb2): region-priority hooks below;
        // OFF -> never called (structural baseline, one bool load).
        const bool cs_on = coverage_steer_enabled();
        // Scale-opacity steer (card t_10637500): scale-floor ramp for
        // in-volume sub-slat splats; OFF -> never called.
        const bool so_on = scale_opacity_steer_enabled();
        // Cluster-seed steer (card t_6385f208): void-adjacent sampling
        // boost (+ gated scale ramp in MODE=both); OFF -> never called.
        const bool css_on = cluster_seed_steer_enabled();

        // ---- masks (opaque.py :266-285), affine-map analogues --------------
        // Compared against the device (mapped) column, as the reference
        // compares its mapped opacities; the raw column only feeds probs.
        const int stop_step = densify_stop_step(cfg.refine_stop_iter,
                                                cfg.refine_stop_num_iter, max_steps);
        const bool low_win = step > cfg.refine_start_iter && step < stop_step;
        const int warmup_round = cfg.triangle_warmup_step / std::max(cfg.refine_every, 1);
        const bool hard_epoch = step / std::max(cfg.refine_every, 1) == warmup_round;
        const float f = cfg.triangle_anneal_floor;
        // Floater band rises with the anneal floor; off once it reaches 0.45.
        const float floater_a = (f > 0.0f && f < kTriGradualPruneOpacity)
            ? f + kTriMinOpacityScale * std::max(1.0f - f / kTriGradualPruneOpacity, 0.0f)
            : -1.0f;
        // Coverage steer sp (card t_521cadb2): bounded late ramp for in-volume
        // sub-feature splats, before the mask so promotion is judged with it.
        if (cs_on)
            coverage_steer_ramp_hardness(
                step, cur, stop_step,
                reinterpret_cast<const float*>(means.data()),
                reinterpret_cast<const float*>(quats.data()),
                reinterpret_cast<const float*>(scales.data()),
                reinterpret_cast<float*>(hard.data()), 2);
        // Scale-opacity steer sf: bounded per-round scale ramp toward the
        // one-slat edge for in-volume sub-slat splats, before the mask so
        // promotion and draw weight judge with the ramped geometry.
        if (so_on)
            scale_opacity_steer_ramp(
                step, cur, stop_step,
                reinterpret_cast<const float*>(means.data()),
                reinterpret_cast<const float*>(quats.data()),
                reinterpret_cast<float*>(scales.data()));
        // Cluster-seed ramp (card t_6385f208): the a2 bounded scale ramp
        // gated to the void-adjacent/seeded set; MODE=seed -> no-op.
        if (css_on)
            cluster_seed_steer_ramp_scales(
                step, cur, stop_step,
                reinterpret_cast<const float*>(means.data()),
                reinterpret_cast<const float*>(quats.data()),
                reinterpret_cast<float*>(scales.data()));
        std::vector<int64_t> dead, alive;
        dead.reserve((size_t)cur / 4 + 16);
        alive.reserve((size_t)cur + 16);
        for (int64_t i = 0; i < cur; ++i) {
            const float hx = hard[(size_t)i].x;
            if (!std::isfinite(hx)) { dead.push_back(i); continue; }
            bool kill = false;
            if (low_win && hx <= cfg.min_opacity) kill = true;
            if (hard_epoch && hx < kTriHardPruneOpacity) kill = true;
            if (floater_a >= 0.0f && hx < floater_a) kill = true;
            if (kill) dead.push_back(i); else alive.push_back(i);
        }
        // QUAL-5 C2: epoch-boundary marks join the dead set; alive re-derives.
        if (!s_mb_pending.empty()) {
            std::sort(s_mb_pending.begin(), s_mb_pending.end());
            dead.insert(dead.end(), s_mb_pending.begin(), s_mb_pending.end());
            std::sort(dead.begin(), dead.end());
            dead.erase(std::unique(dead.begin(), dead.end()), dead.end());
            s_mb_pending.clear();
            std::vector<char> is_dead((size_t)cur, 0);
            for (int64_t d : dead) is_dead[(size_t)d] = 1;
            alive.clear();
            alive.reserve((size_t)cur + 16);
            for (int64_t i = 0; i < cur; ++i)
                if (!is_dead[(size_t)i]) alive.push_back(i);
        }
        const int64_t n_dead = (int64_t)dead.size();
        int64_t n_alive = (int64_t)alive.size();

        // Debug (card t_0d2ff222, default OFF): retire dead rows' IDs; rows
        // reused as split children get fresh IDs at birth. engine_debug_enabled()
        // gates all hooks below.
        const bool dbg = engine_debug_enabled();
        if (dbg) {
            engine_debug_ids_assign(cur);
            for (int64_t d : dead) engine_debug_log_terminate(step, d, "marked");
        }

        // ---- cube-size knob (card t_1b9fa053): bin + gated removal ---------
        // OFF -> one bool load, nothing below runs. Removal permutes rows
        // [0, cur) by the keep set; cur_now is the live count downstream.
        cube_knob::Binning knob_bins;
        bool knob_bins_ok = false;
        bool knob_removed_fired = false;
        int64_t knob_removed = 0;
        int knob_steer_fb = 0;
        // Window flag (t_ea576a87): N > 0 -> knob inert for step > N; 0 = unlimited.
        const bool knob_window_open = cfg.cube_knob_end_step <= 0 ||
                                      (int64_t)step <= (int64_t)cfg.cube_knob_end_step;
        std::vector<int64_t> knob_keep;
        std::vector<char> knob_flag;
        std::vector<char> knob_add_target;
        if (cfg.cube_knob_enabled && knob_window_open) {
            if (step == cfg.refine_every) cube_knob::reset_run();
            knob_bins_ok = cube_knob::bin(
                step, cfg, cur,
                reinterpret_cast<const float*>(means.data()),
                reinterpret_cast<const float*>(quats.data()),
                reinterpret_cast<const float*>(scales.data()),
                alive.data(), n_alive, knob_bins);
            if (knob_bins_ok &&
                (cfg.cube_knob_actions & (kCubeKnobRemove | kCubeKnobFundAdd))) {
                const auto rem = cube_knob::removal_set(
                    knob_bins, alive, cfg.cube_knob_min_occupancy, 0.25);
                if (!rem.empty()) {
                    const auto plan = cube_knob::plan_removal(
                        cur, rem, knob_bins.cell_of.data());
                    if (cube_knob::apply_removal(cur, means, quats, scales, hard,
                                                 plan)) {
                        knob_removed_fired = plan.fired;
                        knob_removed = (int64_t)plan.removed.size();
                        knob_keep = plan.keep;
                        cur_now = plan.new_cur;
                        std::vector<int64_t> dead_new;
                        dead_new.reserve(dead.size());
                        for (int64_t d : dead)
                            dead_new.push_back(plan.old_to_new[d]);
                        dead.swap(dead_new);
                        std::vector<int64_t> alive_new;
                        alive_new.reserve(alive.size());
                        for (int64_t a : alive)
                            alive_new.push_back(plan.old_to_new[a]);
                        alive.swap(alive_new);
                        n_alive = (int64_t)alive.size();
                        if (dbg)
                            for (int64_t r : plan.removed)
                                engine_debug_log_terminate(step, r, "cube-knob");
                        // Post-removal flag set; the add draw targets survivors
                        // of the removed cells (flagged survivors when no cell
                        // was emptied).
                        knob_flag.assign((size_t)cur_now, 0);
                        knob_add_target.assign((size_t)cur_now, 0);
                        std::vector<char> in_removed_cell((size_t)cur_now, 0);
                        if (!plan.removed_cells.empty()) {
                            for (int64_t i = 0; i < cur_now; i++) {
                                const int64_t c = knob_bins.cell_of[plan.keep[i]];
                                in_removed_cell[(size_t)i] = std::binary_search(
                                    plan.removed_cells.begin(),
                                    plan.removed_cells.end(), c) ? 1 : 0;
                            }
                        }
                        for (int64_t i = 0; i < cur_now; i++) {
                            const int64_t old = plan.keep[i];
                            knob_flag[(size_t)i] = knob_bins.flagged[(size_t)old];
                            knob_add_target[(size_t)i] =
                                plan.removed_cells.empty()
                                    ? knob_bins.flagged[(size_t)old]
                                    : in_removed_cell[(size_t)i];
                        }
                    } else {
                        std::fprintf(stderr,
                                     "[cube-knob] step=%d removal blocked: "
                                     "quantized state cannot be carried\n", step);
                    }
                }
            }
            if (knob_bins_ok && !knob_removed_fired) {
                knob_flag = knob_bins.flagged;
                knob_add_target = knob_bins.flagged;
            }
        }

        // ---- radius proxy + sampling probs ----------------------------------
        // Max world-space edge (no camera; TS-5 dropped footprint radii). The
        // reference's live _get_probs is sigmoid-only; the card wants x radius.
        std::vector<float> probs((size_t)cur_now, 0.0f);
        for (int64_t i = 0; i < cur_now; ++i) {
            const float3 m = means[(size_t)i];
            const float4 q = quats[(size_t)i];
            const float3 s = scales[(size_t)i];
            float verts[3][3];
            triangle_densify::verts_from_row(&m.x, &q.x, &s.x, verts);
            float me = 0.0f;
            for (int a = 0; a < 3; ++a) {
                const int b = (a + 1) % 3;
                const float dx = verts[a][0] - verts[b][0];
                const float dy = verts[a][1] - verts[b][1];
                const float dz = verts[a][2] - verts[b][2];
                me = std::max(me, std::sqrt(dx * dx + dy * dy + dz * dz));
            }
            const float hx = hard[(size_t)i].x;
            if (!std::isfinite(hx) || !std::isfinite(me)) continue;
            const float raw = f < 1.0f ? (hx - f) / (1.0f - f) : hx;
            probs[(size_t)i] = (1.0f / (1.0f + std::exp(-raw))) * me;
        }
        // Coverage steer cf (card t_521cadb2): boost the draw weight of
        // in-volume splats before both sampling channels read it.
        if (cs_on)
            coverage_steer_boost_probs(
                step, cur,
                reinterpret_cast<const float*>(means.data()),
                probs.data());
        // Cluster-seed boost (card t_6385f208): the a1 void-adjacent
        // sampling boost, before both sampling channels read probs.
        if (css_on)
            cluster_seed_steer_boost_probs(
                step, cur,
                reinterpret_cast<const float*>(means.data()),
                probs.data());

        // ---- relocate: subdivision into the dead slots ----------------------
        int64_t n_reloc = 0;
        if (n_dead > 0 && n_alive > 0) {
            const int64_t ns = (n_dead + 2) / 3;
            n_reloc = ns;
            // SUBDIV steering (card t_1b9fa053): a row-indexed draw re-weighted
            // onto the flagged set; the duplicate-parent guard dedups it.
            const bool steer_subdiv = cfg.cube_knob_enabled && knob_window_open &&
                                      (cfg.cube_knob_actions & kCubeKnobSubdiv);
            std::vector<float> steered;
            std::vector<int64_t> sampled;
            if (steer_subdiv) {
                steered.assign((size_t)cur_now, 0.0f);
                double acc = 0.0;
                for (int64_t i = 0; i < cur_now; ++i)
                    if (knob_flag[(size_t)i] && std::isfinite(probs[(size_t)i]) &&
                        probs[(size_t)i] > 0.0f) {
                        steered[(size_t)i] = probs[(size_t)i];
                        acc += probs[(size_t)i];
                    }
                if (acc <= 0.0) {
                    knob_steer_fb = 1;
                    for (int64_t i = 0; i < cur_now; ++i)
                        if (alive[(size_t)i]) {
                            steered[(size_t)i] = 1.0f;
                            acc += 1.0;
                        }
                }
                sampled.assign((size_t)ns, 0);
                if (acc > 0.0)
                    triangle_densify::sample_multinomial(steered.data(), cur_now, ns,
                                                         rng, sampled.data());
                else
                    triangle_densify::sample_multinomial(probs.data(), cur_now, ns,
                                                         rng, sampled.data());
                // Duplicate-parent guard: a parent drawn twice tiles the same
                // footprint twice; dedup + bounded top-up redraws.
                std::unordered_set<int64_t> seen;
                seen.reserve((size_t)ns * 2);
                std::vector<int64_t> uniq;
                uniq.reserve((size_t)ns);
                for (int64_t p : sampled)
                    if (seen.insert(p).second) uniq.push_back(p);
                for (int redraw = 0;
                     (int64_t)uniq.size() < ns && redraw < 16; ++redraw) {
                    std::vector<int64_t> extra((size_t)(ns - (int64_t)uniq.size()));
                    triangle_densify::sample_multinomial(steered.data(), cur_now,
                                                         (int64_t)extra.size(), rng,
                                                         extra.data());
                    for (int64_t p : extra)
                        if (seen.insert(p).second) uniq.push_back(p);
                }
                sampled.swap(uniq);
            } else {
                std::vector<float> probs_alive((size_t)n_alive, 0.0f);
                for (int64_t k = 0; k < n_alive; ++k)
                    probs_alive[(size_t)k] = probs[(size_t)alive[(size_t)k]];
                sampled.assign((size_t)ns, 0);
                triangle_densify::sample_multinomial(probs_alive.data(), n_alive, ns,
                                                     rng, sampled.data());
            }
            const int64_t n_par = (int64_t)sampled.size();
            // Pass 1: split every sampled parent from the ORIGINAL rows; a
            // parent sampled twice must not re-split its own medial.
            std::vector<TriChild> medials((size_t)ns);
            std::vector<TriChild> corners((size_t)3 * (size_t)ns);
            std::vector<char> ok((size_t)3 * (size_t)ns, 0);
            std::vector<char> med_ok((size_t)ns, 0);
            for (int64_t k = 0; k < n_par; ++k) {
                const int64_t P = sampled[(size_t)k];
                const float3 m = means[(size_t)P];
                const float4 q = quats[(size_t)P];
                const float3 s = scales[(size_t)P];
                float verts[3][3], medial[3][3], crows[3][3][3];
                triangle_densify::verts_from_row(&m.x, &q.x, &s.x, verts);
                triangle_densify::split4(verts, medial, crows);
                float mean[3], quat[4], scale[3];
                med_ok[(size_t)k] = triangle_densify::row_from_verts(
                    medial, mean, quat, scale) ? 1 : 0;
                if (med_ok[(size_t)k])
                    medials[(size_t)k] = TriChild{ { mean[0], mean[1], mean[2] },
                                                   { quat[0], quat[1], quat[2], quat[3] },
                                                   { scale[0], scale[1], scale[2] } };
                for (int b = 0; b < 3; ++b) {
                    const size_t idx = (size_t)b * (size_t)ns + (size_t)k;
                    ok[idx] = triangle_densify::row_from_verts(
                        crows[b], mean, quat, scale) ? 1 : 0;
                    if (ok[idx])
                        corners[idx] = TriChild{ { mean[0], mean[1], mean[2] },
                                                 { quat[0], quat[1], quat[2], quat[3] },
                                                 { scale[0], scale[1], scale[2] } };
                }
            }
            // Pass 2: dead row i takes corner (i / ns) of parent sampled[i %
            // ns] -- the reference's block order; its repeat(3) attribute
            // tiling is equivalent (verified), so the carry follows the parent.
            const int64_t n_fill =
                steer_subdiv ? std::min(n_dead, 3 * n_par) : n_dead;
            const int64_t pmod = steer_subdiv ? n_par : ns;
            for (int64_t i = 0; i < n_fill; ++i) {
                const int64_t d = dead[(size_t)i];
                const int64_t P = sampled[(size_t)(i % pmod)];
                const int b = (int)(i / pmod);
                const size_t idx = (size_t)b * (size_t)ns + (size_t)(i % pmod);
                if (ok[idx]) {
                    means[(size_t)d] = float3{ corners[idx].mean[0], corners[idx].mean[1],
                                               corners[idx].mean[2] };
                    quats[(size_t)d] = float4{ corners[idx].quat[0], corners[idx].quat[1],
                                               corners[idx].quat[2], corners[idx].quat[3] };
                    scales[(size_t)d] = float3{ corners[idx].scale[0], corners[idx].scale[1],
                                                corners[idx].scale[2] };
                } else {
                    // Degenerate child: inherit the parent's original row.
                    means[(size_t)d] = means[(size_t)P];
                    quats[(size_t)d] = quats[(size_t)P];
                    scales[(size_t)d] = scales[(size_t)P];
                }
                hard[(size_t)d] = hard[(size_t)P];
                // Debug: dead row reborn as corner `b` of parent P -- log the
                // split with pre-split deltas (means[P]/scales[P] are still the
                // parent's ORIGINAL row; the medial write comes after this loop).
                if (dbg)
                    engine_debug_log_split(step, "relocate", P, d, b, !ok[idx],
                                           med_ok[(size_t)(i % pmod)] != 0,
                                           &means[(size_t)P].x, &scales[(size_t)P].x,
                                           &means[(size_t)d].x, &scales[(size_t)d].x);
                carry_dst.push_back(d);
                carry_src.push_back(P);
            }
            // Parents keep their attributes; geometry becomes the medial.
            for (int64_t k = 0; k < n_par; ++k) {
                const int64_t P = sampled[(size_t)k];
                if (med_ok[(size_t)k]) {
                    means[(size_t)P] = float3{ medials[(size_t)k].mean[0],
                                               medials[(size_t)k].mean[1],
                                               medials[(size_t)k].mean[2] };
                    quats[(size_t)P] = float4{ medials[(size_t)k].quat[0],
                                               medials[(size_t)k].quat[1],
                                               medials[(size_t)k].quat[2],
                                               medials[(size_t)k].quat[3] };
                    scales[(size_t)P] = float3{ medials[(size_t)k].scale[0],
                                                medials[(size_t)k].scale[1],
                                                medials[(size_t)k].scale[2] };
                }
            }
        }

        // ---- add: corner children into new tail rows ------------------------
        if (densify_grows_at(cfg, step, max_steps)) {
            const int64_t cap = densify_cap_at(cfg, step, max_n);
            const int64_t n_target = densify_target(cfg, cur_now, cap);
            const int64_t n_gs = std::max<int64_t>(0, (n_target - cur_now) / 3);
            if (n_gs > 0) {
                std::vector<int64_t> sampled((size_t)n_gs);
                const bool steer_add = cfg.cube_knob_enabled && knob_window_open &&
                                       (cfg.cube_knob_actions & kCubeKnobFundAdd);
                if (steer_add) {
                    // FUND_ADD steering: the add draw re-weighted onto the
                    // removal-neighborhood survivors (flagged when none).
                    std::vector<float> steered((size_t)cur_now, 0.0f);
                    double acc = 0.0;
                    for (int64_t i = 0; i < cur_now; ++i)
                        if (knob_add_target[(size_t)i] &&
                            std::isfinite(probs[(size_t)i]) &&
                            probs[(size_t)i] > 0.0f) {
                            steered[(size_t)i] = probs[(size_t)i];
                            acc += probs[(size_t)i];
                        }
                    if (acc <= 0.0) {
                        knob_steer_fb = 1;
                        for (int64_t i = 0; i < cur_now; ++i)
                            if (alive[(size_t)i]) {
                                steered[(size_t)i] = 1.0f;
                                acc += 1.0;
                            }
                    }
                    if (acc > 0.0)
                        triangle_densify::sample_multinomial(steered.data(), cur_now,
                                                             n_gs, rng,
                                                             sampled.data());
                    else
                        triangle_densify::sample_multinomial(probs.data(), cur_now,
                                                             n_gs, rng,
                                                             sampled.data());
                } else {
                    triangle_densify::sample_multinomial(probs.data(), cur_now, n_gs,
                                                         rng, sampled.data());
                }
                // Same two-pass shape as relocate: tails first (the fallback
                // reads the parents' pre-medial rows), then the parent writes.
                std::vector<TriChild> medials((size_t)n_gs);
                std::vector<TriChild> corners((size_t)3 * (size_t)n_gs);
                std::vector<char> ok((size_t)3 * (size_t)n_gs, 0);
                std::vector<char> med_ok((size_t)n_gs, 0);
                for (int64_t k = 0; k < n_gs; ++k) {
                    const int64_t P = sampled[(size_t)k];
                    const float3 m = means[(size_t)P];
                    const float4 q = quats[(size_t)P];
                    const float3 s = scales[(size_t)P];
                    float verts[3][3], medial[3][3], crows[3][3][3];
                    triangle_densify::verts_from_row(&m.x, &q.x, &s.x, verts);
                    triangle_densify::split4(verts, medial, crows);
                    float mean[3], quat[4], scale[3];
                    med_ok[(size_t)k] = triangle_densify::row_from_verts(
                        medial, mean, quat, scale) ? 1 : 0;
                    if (med_ok[(size_t)k])
                        medials[(size_t)k] = TriChild{ { mean[0], mean[1], mean[2] },
                                                       { quat[0], quat[1], quat[2], quat[3] },
                                                       { scale[0], scale[1], scale[2] } };
                    for (int b = 0; b < 3; ++b) {
                        const size_t idx = (size_t)b * (size_t)n_gs + (size_t)k;
                        ok[idx] = triangle_densify::row_from_verts(
                            crows[b], mean, quat, scale) ? 1 : 0;
                        if (ok[idx])
                            corners[idx] = TriChild{ { mean[0], mean[1], mean[2] },
                                                     { quat[0], quat[1], quat[2], quat[3] },
                                                     { scale[0], scale[1], scale[2] } };
                    }
                }
                means.resize((size_t)(cur_now + 3 * n_gs));
                quats.resize((size_t)(cur_now + 3 * n_gs));
                scales.resize((size_t)(cur_now + 3 * n_gs));
                hard.resize((size_t)(cur_now + 3 * n_gs));
                for (int64_t j = 0; j < 3 * n_gs; ++j) {
                    const int64_t t = cur_now + j;
                    const int64_t P = sampled[(size_t)(j % n_gs)];
                    const int b = (int)(j / n_gs);
                    const size_t idx = (size_t)b * (size_t)n_gs + (size_t)(j % n_gs);
                    if (ok[idx]) {
                        means[(size_t)t] = float3{ corners[idx].mean[0], corners[idx].mean[1],
                                                   corners[idx].mean[2] };
                        quats[(size_t)t] = float4{ corners[idx].quat[0], corners[idx].quat[1],
                                                   corners[idx].quat[2], corners[idx].quat[3] };
                        scales[(size_t)t] = float3{ corners[idx].scale[0], corners[idx].scale[1],
                                                    corners[idx].scale[2] };
                    } else {
                        means[(size_t)t] = means[(size_t)P];
                        quats[(size_t)t] = quats[(size_t)P];
                        scales[(size_t)t] = scales[(size_t)P];
                    }
                    hard[(size_t)t] = hard[(size_t)P];
                    // Debug: tail row t born as corner `b` of parent P -- means[P]/
                    // scales[P] are the parent's state at birth (the add medial write
                    // happens after the tail loop).
                    if (dbg)
                        engine_debug_log_split(step, "add", P, t, b, !ok[idx],
                                               med_ok[(size_t)(j % n_gs)] != 0,
                                               &means[(size_t)P].x, &scales[(size_t)P].x,
                                               &means[(size_t)t].x, &scales[(size_t)t].x);
                    carry_dst.push_back(t);
                    carry_src.push_back(P);
                }
                for (int64_t k = 0; k < n_gs; ++k) {
                    const int64_t P = sampled[(size_t)k];
                    if (med_ok[(size_t)k]) {
                        means[(size_t)P] = float3{ medials[(size_t)k].mean[0],
                                                   medials[(size_t)k].mean[1],
                                                   medials[(size_t)k].mean[2] };
                        quats[(size_t)P] = float4{ medials[(size_t)k].quat[0],
                                                   medials[(size_t)k].quat[1],
                                                   medials[(size_t)k].quat[2],
                                                   medials[(size_t)k].quat[3] };
                        scales[(size_t)P] = float3{ medials[(size_t)k].scale[0],
                                                    medials[(size_t)k].scale[1],
                                                    medials[(size_t)k].scale[2] };
                    }
                }
                num_added = 3 * n_gs;
            }
        }

        // ---- write back geometry + carried hardness -------------------------
        const int64_t n_new = cur_now + num_added;
        _tri_write_rows(n_new, means, quats, scales, hard);

        // ---- attribute carry (ch_coeffs / features_dc / features_sh) --------
        TriAttrs attrs;
        _tri_read_attrs(cur, attrs);
        attrs.ch.resize((size_t)n_new * (size_t)attrs.ch_cols);
        attrs.dc.resize((size_t)n_new);
        attrs.sh.resize((size_t)n_new * (size_t)attrs.sh_cols);
        for (size_t c = 0; c < carry_dst.size(); ++c) {
            const int64_t d = carry_dst[c], s = carry_src[c];
            for (int64_t x = 0; x < attrs.ch_cols; ++x)
                attrs.ch[(size_t)d * (size_t)attrs.ch_cols + (size_t)x] =
                    attrs.ch[(size_t)s * (size_t)attrs.ch_cols + (size_t)x];
            attrs.dc[(size_t)d] = attrs.dc[(size_t)s];
            for (int64_t x = 0; x < attrs.sh_cols; ++x)
                attrs.sh[(size_t)d * (size_t)attrs.sh_cols + (size_t)x] =
                    attrs.sh[(size_t)s * (size_t)attrs.sh_cols + (size_t)x];
        }
        _tri_write_attrs(n_new, attrs);

        // ---- anneal shadow carry (TS-5c deviation 5) ------------------------
        if (!carry_dst.empty())
            engine_anneal_shadow_carry(n_new, carry_dst.data(), carry_src.data(),
                                       (int64_t)carry_dst.size());
        // Cube knob: re-anchor the shadow after a removal permuted rows; the
        // resume reads the device column the write-back above just refreshed.
        if (knob_removed_fired) {
            if (cfg.triangle_anneal_on)
                engine_anneal_shadow_resume(cur_now, engine_anneal_last_floor());
            else {
                std::vector<int64_t> dst((size_t)cur_now), src((size_t)cur_now);
                for (int64_t i = 0; i < cur_now; ++i) {
                    dst[(size_t)i] = i;
                    src[(size_t)i] = knob_keep[(size_t)i];
                }
                engine_anneal_shadow_carry(cur_now, dst.data(), src.data(), cur_now);
            }
        }

        // Round log mirrors the native [densify] line; the count-trajectory
        // receipt parses it.
        std::fprintf(stderr,
                     "[densify] step=%d triangle n=%lld dead=%lld relocated=%lld "
                     "added=%lld floor=%.3f\n",
                     step, (long long)(cur_now + num_added), (long long)n_dead,
                     (long long)n_reloc, (long long)num_added, (double)f);

        // ---- cube-knob telemetry (card t_1b9fa053) --------------------------
        // One bank-readable JSON line per knob round; the 8b receipts parse it.
        if (knob_bins_ok) {
            const double flag_frac = knob_bins.n_alive > 0
                ? (double)knob_bins.n_flagged / (double)knob_bins.n_alive : 0.0;
            const double rem_frac = knob_bins.n_alive > 0
                ? (double)knob_removed / (double)knob_bins.n_alive : 0.0;
            std::fprintf(stderr,
                         "[cube-knob] step=%d size=%.3f mult=%.2f k=%d act=%d "
                         "cells=%lld ge_k=%lld alive=%lld flagged=%lld "
                         "flag_frac=%.4f removed=%lld rem_frac=%.4f hist=%lld/%lld/"
                         "%lld/%lld/%lld/%lld cur=%lld\n",
                         step, (double)cfg.cube_knob_size,
                         (double)cfg.cube_knob_multiple, cfg.cube_knob_min_occupancy,
                         cfg.cube_knob_actions, (long long)knob_bins.n_cells,
                         (long long)knob_bins.n_cells_ge_k,
                         (long long)knob_bins.n_alive, (long long)knob_bins.n_flagged,
                         flag_frac, (long long)knob_removed, rem_frac,
                         (long long)knob_bins.hist[0], (long long)knob_bins.hist[1],
                         (long long)knob_bins.hist[2], (long long)knob_bins.hist[3],
                         (long long)knob_bins.hist[4], (long long)knob_bins.hist[5],
                         (long long)cur_now);
            std::fprintf(stderr,
                         "[cube-knob-json] {\"step\":%d,\"size\":%.3f,"
                         "\"multiple\":%.2f,\"min_occ\":%d,\"actions\":%d,"
                         "\"cells\":%lld,\"cells_ge_k\":%lld,\"alive\":%lld,"
                         "\"flagged\":%lld,\"flag_frac\":%.6f,\"removed\":%lld,"
                         "\"removed_frac\":%.6f,\"hist\":[%lld,%lld,%lld,%lld,%lld,"
                         "%lld],\"split4\":%lld,\"added\":%lld,\"steer_fallback\":%d,"
                         "\"cur_final\":%lld}\n",
                         step, (double)cfg.cube_knob_size,
                         (double)cfg.cube_knob_multiple, cfg.cube_knob_min_occupancy,
                         cfg.cube_knob_actions, (long long)knob_bins.n_cells,
                         (long long)knob_bins.n_cells_ge_k,
                         (long long)knob_bins.n_alive, (long long)knob_bins.n_flagged,
                         flag_frac, (long long)knob_removed, rem_frac,
                         (long long)knob_bins.hist[0], (long long)knob_bins.hist[1],
                         (long long)knob_bins.hist[2], (long long)knob_bins.hist[3],
                         (long long)knob_bins.hist[4], (long long)knob_bins.hist[5],
                         (long long)n_reloc, (long long)num_added, knob_steer_fb,
                         (long long)(cur_now + num_added));
        }
    }

    // ---- per-step MCMC noise (opaque.py :242-251) ---------------------------
    _tri_noise_step(step, cfg);

    engine().cur_num_splats = cur_now + num_added;
    DevicePool::global().set_splat_counts(engine().cur_num_splats, max_n);
    return num_added;
}

int engine_densify_step(int step, int max_steps, const DensifyConfig& cfg) {
    StepTimingScope timing(StepPart::Densify, StepScale::Splats);
    // TS-5b: the triangle branch is the ported OpaqueStrategy machinery; the
    // knob OFF reproduces TS-5's fixed-count behavior.
    if (engine().primitive == "triangle") {
        if (!cfg.triangle_enable) return 0;
        return _engine_densify_triangle(step, max_steps, cfg);
    }
    int64_t cur_num_splats = engine().cur_num_splats;
    int64_t max_num_splats = engine().max_num_splats;
    bool quantize_sh = engine().optim.sh_quantize_enabled();
    const int sh_optim_bits = engine().optim.sh_optim_bits;
    // The 4-bit (joint-nibble) path is wired through both _zero_quant_sh_for_splat
    // and the relocate kernels via uchar3 stride; 32 / 8 / 4 are all
    // valid here. Anything else (e.g. 16) would silently mis-stride.
    if (quantize_sh && sh_optim_bits != 8 && sh_optim_bits != 4) {
        throw std::runtime_error(
            "engine_densify_step: SH-optim quantization at "
            + std::to_string(sh_optim_bits)
            + " bits is not supported alongside densification "
              "(only 4-bit and 8-bit are wired through the dst zero-encoding).");
    }
    // SH VALUE-quant: pick the right buffer (cell-block or FPBO layout) for
    // the codec-aware src->dst copy (`_copy_quant_sh_value_for_splat`).
    int  sh_value_bits = engine().world.sh_value_bits;
    DeviceVector<uint8_t> dv_sh_value_packed;
    DeviceVector<float2>  dv_sh_value_bounds;
    bool sh_value_bounds_per_splat = false;
    if (sh_value_bits == 8) {
        if (engine().world.features_sh_quant8_fpbo.initialized()) {
            dv_sh_value_packed = engine().world.features_sh_quant8_fpbo.packed;
            dv_sh_value_bounds = engine().world.features_sh_quant8_fpbo.bounds;
            sh_value_bounds_per_splat = true;
        } else if (engine().world.features_sh_quant8.initialized()) {
            dv_sh_value_packed = engine().world.features_sh_quant8.packed;
            dv_sh_value_bounds = engine().world.features_sh_quant8.bounds;
            sh_value_bounds_per_splat = false;
        }
    } else if (sh_value_bits == 16) {
        if (engine().world.features_sh_quant16_fpbo.initialized()) {
            // QuantizedTensor<16>::packed is uint8_t storage with kBytesPerCell=2,
            // so the DeviceVector<uint8_t> view passed to the densify kernel
            // covers the raw byte stream; the kernel template parameter
            // BITS=16 inside the codec re-interprets each pair of bytes as a
            // uint16_t cell.
            dv_sh_value_packed = engine().world.features_sh_quant16_fpbo.packed;
            dv_sh_value_bounds = engine().world.features_sh_quant16_fpbo.bounds;
            sh_value_bounds_per_splat = true;
        } else if (engine().world.features_sh_quant16.initialized()) {
            dv_sh_value_packed = engine().world.features_sh_quant16.packed;
            dv_sh_value_bounds = engine().world.features_sh_quant16.bounds;
            sh_value_bounds_per_splat = false;
        }
    }
    int num_sh = engine().num_sh;
    int num_sh_buffer = num_sh;  // buffer stride = engine().num_sh (model max)

    bool densify_ongoing = densify_scoring_active(cfg, step, max_steps);
    bool do_densify = densify_grows_at(cfg, step, max_steps);
    float progress = ((float)step + 0.5f) / (float)max_steps;

    // Use pool-backed DeviceVector/DeviceTensor from Buffers directly
    auto& dv_means = engine().world.means;
    auto& dv_quats = engine().world.quats;
    auto& dv_scales = engine().world.scales;
    auto& dv_opacs = engine().world.opacities;
    auto& dv_features_dc = engine().world.features_dc;
    // features_sh: DeviceTensor2D<float3> [N, K] -> flatten to DeviceVector<float3> [N*K]
    DeviceVector<float3> dv_features_sh;
    {
        auto& t = engine().world.features_sh;
        dv_features_sh = DeviceVector<float3>(t.data_ptr(), t.size<0>() * t.size<1>());
    }
    auto& dv_g1_means = engine().optim.g1_means;
    auto& dv_g1_quats = engine().optim.g1_quats;
    auto& dv_g1_scales = engine().optim.g1_scales;
    auto& dv_g1_opacs = engine().optim.g1_opacities;
    auto& dv_g1_features_dc = engine().optim.g1_features_dc;
    auto& dv_g2_means = engine().optim.g2_means;
    auto& dv_g2_quats = engine().optim.g2_quats;
    auto& dv_g2_scales = engine().optim.g2_scales;
    auto& dv_g2_opacs = engine().optim.g2_opacities;
    auto& dv_g2_features_dc = engine().optim.g2_features_dc;
    // g1/g2 features_sh as DeviceVector<float3> with numel=N*K. The densify kernel
    // reinterprets the data as uchar3 when quantize_sh, so the element_size carrier
    // type is just for the constructor's shape check.
    DeviceVector<float3> dv_g1_features_sh, dv_g2_features_sh;
    int64_t sh_flat = (int64_t)engine().max_num_splats * (int64_t)engine().num_sh;
    if (quantize_sh) {
        // Joint (u, sqrt(g2)) AoS layout: bytes for both halves of every cell
        // sit in a single packed buffer. Densify only zeros bytes on dst
        // splats, so we pass the same packed pointer for both the g1 and g2
        // wrappers; the kernel template is instantiated with `short3` (6 bytes
        // per SH coef = 3 channels x 2 bytes), so each write zeros the joint
        // (u, sqrt_g2) record for one (splat, coef). The second write
        // (g2_features_sh[i] = 0) targets the same memory and is a no-op.
        //
        // FPBO mode uses a separate `sh_quant_state_fpbo` buffer because its
        // per-block bounds granularity differs (per-splat-block vs per-cell-
        // block). The PACKED bytes have identical layout in both modes
        // (N*K*3*2 bytes, indexed by (splat, coef, channel)), so densify only
        // needs to pick the right buffer; bounds get rewritten by the next
        // optim-kernel pass and don't need touching here.
        uint8_t* packed = engine().optim.use_fused_proj_bwd_optim
            ? engine().optim.sh_quant_state_fpbo.packed_ptr()
            : engine().optim.sh_quant_state.packed_ptr();
        dv_g1_features_sh = DeviceVector<float3>((float3*)packed, sh_flat);
        dv_g2_features_sh = dv_g1_features_sh;
    } else {
        // Non-quantized: storage is float3 N*K elements (12 bytes each), shape [N*K, 3], element_size=4
        dv_g1_features_sh = DeviceVector<float3>((float3*)engine().optim.g1_features_sh.data_ptr(), sh_flat);
        dv_g2_features_sh = DeviceVector<float3>((float3*)engine().optim.g2_features_sh.data_ptr(), sh_flat);
    }
    auto& dv_radii = engine().optim.radii;
    auto& dv_accum_buf = engine().optim.accum_buffer;
    auto& dv_bias_steps = engine().optim.bias_correction_steps;
    auto& dv_visit = engine().optim.visit_counters;

    // SH quant bounds (one float4 per block) -- needed by the densify kernels
    // to encode (g1=0, g2=0) into the dst splats' packed bytes against the
    // current bounds slot. FPBO mode uses a per-splat-block layout, regular
    // FusedAppearanceOptim.cu uses a per-cell-block layout. Empty vector when SH quant
    // is disabled; the kernels treat data_ptr() == nullptr as a sentinel and
    // fall back to plain-zero writes (which don't apply to non-quant g1/g2
    // anyway).
    DeviceVector<float4> dv_sh_quant_bounds;
    bool sh_bounds_per_splat = false;
    if (quantize_sh) {
        if (engine().optim.use_fused_proj_bwd_optim) {
            dv_sh_quant_bounds = engine().optim.sh_quant_state_fpbo.bounds;
            sh_bounds_per_splat = true;
        } else {
            dv_sh_quant_bounds = engine().optim.sh_quant_state.bounds;
            sh_bounds_per_splat = false;
        }
    }

    // Non-SH Adam-state quant bundle. Same struct as FPBO consumes; densify
    // uses it only to encode (g1=0, g2=0) into each relocated dst splat's
    // packed bytes against the current per-splat-block bound (FPBO layout).
    NonShQuantState non_sh;
    if (engine().optim.non_sh_optim_bits == 16
        && engine().optim.means_quant_state_fpbo.initialized()) {
        non_sh.enabled            = true;
        non_sh.means_packed       = engine().optim.means_quant_state_fpbo.packed_ptr();
        non_sh.quats_packed       = engine().optim.quats_quant_state_fpbo.packed_ptr();
        non_sh.scales_packed      = engine().optim.scales_quant_state_fpbo.packed_ptr();
        non_sh.opacities_packed   = engine().optim.opacities_quant_state_fpbo.packed_ptr();
        non_sh.features_dc_packed = engine().optim.features_dc_quant_state_fpbo.packed_ptr();
        non_sh.means_bounds       = engine().optim.means_quant_state_fpbo.bounds_ptr();
        non_sh.quats_bounds       = engine().optim.quats_quant_state_fpbo.bounds_ptr();
        non_sh.scales_bounds      = engine().optim.scales_quant_state_fpbo.bounds_ptr();
        non_sh.opacities_bounds   = engine().optim.opacities_quant_state_fpbo.bounds_ptr();
        non_sh.features_dc_bounds = engine().optim.features_dc_quant_state_fpbo.bounds_ptr();
    }

    // The oversize split channel only feeds draws, so the accumulator is
    // allocated for exactly as long as densification runs.
    const bool use_oversize_channel =
        densify_ongoing && cfg.oversize_split_fraction > 0.0f
        && std::isfinite(cfg.max_screen_size);
    auto& dv_oversize = engine().optim.densify_oversize;
    if (use_oversize_channel) {
        if (dv_oversize.data_ptr() == nullptr) {
            dv_oversize.resize(PoolSlot::EngDensifyOversize, max_num_splats);
            dv_oversize.zero();
        }
    } else {
        dv_oversize = DeviceVector<float>();
    }

    // Clip large splats. With the soft penalty on, the hard clip is a
    // backstop the split draw below can pay for in the same step; running it
    // every step instead leaves the penalty no room to balance against.
    const bool clip_now = !cfg.clip_screen_size_at_refine
        || cfg.refine_every <= 0 || (step % cfg.refine_every) == 0;
    if (clip_now &&
        (std::isfinite(cfg.max_screen_size) || std::isfinite(cfg.max_world_size))) {
        densify_clip_scale_tensor(
            cur_num_splats,
            dv_radii, dv_scales,
            nullptr,  // don't clip opacities
            dv_visit,
            cfg.max_screen_size,
            cfg.max_screen_size_clip_hardness,
            cfg.max_world_size
        );
    }

    // weight = accum_weight^(1-w) * world_grad_score^w, where w == 0 leaves
    // the world-grad buffer unallocated and w == 1 passes that score alone
    // (TrainerCore then also skips producing the loss map).
    if (densify_ongoing && dv_accum_buf.data_ptr() != nullptr) {
        const float blend_w = cfg.score_blend_world_grad;
        DeviceVector<float> wg_score = engine().fwd.world_grad_score;

        // Avg's raster-bwd buffer is [sum(w*a*T), sum(a*T)] planar; divide it
        // down to a plain [N] score now that every camera has landed.
        if (engine().fwd.accum_mode == DensifyAccumMode::Avg &&
            engine().fwd.accum_weight.data_ptr() != nullptr) {
            densify_accum_finalize_tensor(cur_num_splats,
                                          engine().fwd.accum_weight);
        }

        if (cfg.learned_score) {
            _learned_score_step(cur_num_splats, cfg, dv_radii, dv_accum_buf, dv_oversize);
        } else {
            DeviceVector<float> score;
            DeviceVector<float> score2;  // stays null unless 0 < w < 1
            // Only the opacity-gradient fallback wants the opacity weighting:
            // accum_weight (max of loss_map * alpha * T) and the world-grad score
            // already carry it, and re-applying would square the factor.
            bool weight_by_opacity = false;
            if (blend_w >= 1.0f && wg_score.data_ptr() != nullptr) {
                score = wg_score;
            } else {
                if (engine().fwd.accum_weight.data_ptr() != nullptr) {
                    score = engine().fwd.accum_weight;
                } else {
                    score = engine().grad.opacities.data_ptr() ? engine().grad.opacities : dv_opacs;
                    weight_by_opacity = true;
                }
                if (blend_w > 0.0f && wg_score.data_ptr() != nullptr)
                    score2 = wg_score;
            }

            densify_update_weight(
                cur_num_splats,
                dv_radii,
                nullptr,
                weight_by_opacity ? (float*)dv_opacs.data_ptr() : nullptr,
                score,
                score2,
                blend_w,
                cfg.score_power,
                dv_accum_buf,
                cfg.score_mode,
                cfg.max_screen_size,
                dv_oversize
            );
        }

        // Clipping above the q-quantile in place does not ratchet; a power
        // would, so it goes to the side buffer the draw and preview read, as
        // does any clip of a learned score (the state the forward renders).
        auto& dv_sample_score = engine().optim.densify_sample_score;
        const bool clip = cfg.score_clip_quantile > 0.0f && cfg.score_clip_quantile < 1.0f;
        // Sized for the whole pool, not cur_num_splats: the oversize draw
        // adds splats that the second draw then has to rank.
        if (cfg.final_score_power != 1.0f || (cfg.learned_score && clip))
            dv_sample_score.resize(PoolSlot::EngDensifySampleScore,
                                   max_num_splats);
        else
            dv_sample_score = DeviceVector<float2>();
        if (!cfg.learned_score) {
            densify_clip_score_tensor(cur_num_splats, dv_accum_buf,
                                      cfg.score_clip_quantile,
                                      cfg.final_score_power, dv_sample_score);
        } else if (dv_sample_score.data_ptr()) {
            // The quantile of x^p is the quantile of x, raised to p.
            densify_clip_score_tensor(cur_num_splats, dv_accum_buf, 1.0f,
                                      cfg.final_score_power, dv_sample_score);
            densify_clip_score_tensor(cur_num_splats, dv_sample_score,
                                      cfg.score_clip_quantile, 1.0f,
                                      DeviceVector<float2>());
        }
    }

    if (densify_ongoing && cfg.split_weight_by_renders &&
        dv_accum_buf.data_ptr() != nullptr && dv_visit.data_ptr() != nullptr) {
        auto& score = engine().optim.densify_sample_score;
        if (score.data_ptr() == nullptr) {
            score.resize(PoolSlot::EngDensifySampleScore, max_num_splats);
            densify_clip_score_tensor(cur_num_splats, dv_accum_buf, 1.0f, 1.0f, score);
        }
        densify_scale_score_by_renders_tensor(cur_num_splats, dv_visit, score);
    }

    // The region test, on the refine cadence only: a weight per splat that
    // scales its draw in both relocation paths.
    auto& region = engine().region;
    if (do_densify && region.active()) {
        region.weight.resize(PoolSlot::EngRegionWeight, max_num_splats);
        region_weight_tensor(cur_num_splats, dv_means, dv_quats, dv_scales, region.camera_bvh,
                             region.camera_seeds, region.pattern, (uint32_t)step,
                             region.program, region.field_bvh, region.field_seeds,
                             region.inside, region.outside, region.weight);
        // Before the relocation below, so what fades past dead moves inside.
        region_decay_opacity_tensor(cur_num_splats, region.weight, dv_opacs, region.opacity_decay);
        auto& score = engine().optim.densify_sample_score;
        if (score.data_ptr() == nullptr) {
            score.resize(PoolSlot::EngDensifySampleScore, max_num_splats);
            densify_clip_score_tensor(cur_num_splats, dv_accum_buf, 1.0f, 1.0f, score);
        }
        densify_scale_score_tensor(cur_num_splats, region.weight, score);
    } else if (!region.active()) {
        region.weight = DeviceVector<float>();
    }

    DeviceVector<float2> export_weights;
    DeviceVector<float2> export_score;
    if (do_densify && cfg.preserve_export_score &&
        engine().optim.densify_sample_score.data_ptr()) {
        export_score = engine().optim.densify_sample_score;
        export_weights.resize(PoolSlot::EngDensifyExportWeights, max_num_splats);
        backend::memcpy_sync(export_weights.data_ptr(), export_score.data_ptr(),
                             size_t(cur_num_splats) * sizeof(float2), backend::MemcpyKind::DeviceToDevice);
    }
    auto sample_score = export_weights.data_ptr() ? export_weights : engine().optim.densify_sample_score;

    int num_added = 0;
    const int64_t split_budget = cfg.max_split_fraction < 1.0f
        ? std::max<int64_t>(1, (int64_t)(cfg.max_split_fraction * (float)cur_num_splats))
        : 0;
    int64_t num_dead = 0, num_relocated = 0;

    // Rebased to the true value: the relocation test reads it, and the split
    // kernels write the new halves' in the same units.
    DeviceVector<float> dv_max_weight;
    auto& mw = engine().max_weight;
    if (do_densify && mw.value.data_ptr() != nullptr) {
        if (step != mw.base_step)
            densify_max_weight_scale_tensor(
                cur_num_splats, std::exp2(-(float)(step - mw.base_step) / mw.half_life),
                mw.value);
        mw.base_step = step;
        dv_max_weight = mw.value;
    }
    const bool dead_by_opacity = cfg.dead_criterion != DeadCriterion::MaxWeight
        || dv_max_weight.data_ptr() == nullptr;
    const float min_weight_floor = std::min(cfg.min_opacity, cfg.min_weight);
    if (!(mw.dead_below > 0.0f)) mw.dead_below = cfg.min_weight;
    const float min_weight = std::clamp(mw.dead_below, min_weight_floor, cfg.min_weight);

    // Long-axis-split opacity split factor `k`, linearly scheduled over the
    // first `las_split_opacity_k_warmup` steps (clamped to [init, final]).
    float split_opacity_k = cfg.las_split_opacity_k_final;
    if (cfg.las_split_opacity_k_warmup > 0) {
        float t = (float)step / (float)cfg.las_split_opacity_k_warmup;
        t = std::max(0.0f, std::min(1.0f, t));
        split_opacity_k = cfg.las_split_opacity_k_init
            + t * (cfg.las_split_opacity_k_final - cfg.las_split_opacity_k_init);
    }

    if (do_densify)
        _log_score_by_size(step, cur_num_splats);

    RefineStats stats;
    if (do_densify && _stats_log_on())
        _refine_stats(cur_num_splats, cfg, split_opacity_k, dead_by_opacity, dv_max_weight,
                      min_weight, stats);

    if (do_densify) {
        // A backed-off weight test is a scene with splats to spare: no top-up.
        const float min_share = min_weight < cfg.min_weight
            ? 0.0f : _min_relocate_share(cfg, step, max_steps);
        num_relocated = relocate_splats_with_long_axis_split_tensor(
            cur_num_splats, cfg.min_opacity, split_opacity_k, cfg.min_split_opacity,
            cfg.reset_split_parent, min_share,
            (float)std::max(kLowCostMinAge, 2 * cfg.refine_every), kAdamBeta2,
            dv_means, dv_quats, dv_scales, dv_opacs, dv_features_dc, dv_features_sh,
            dv_g1_means, dv_g1_quats, dv_g1_scales, dv_g1_opacs, dv_g1_features_dc, dv_g1_features_sh,
            dv_g2_means, dv_g2_quats, dv_g2_scales, dv_g2_opacs, dv_g2_features_dc, dv_g2_features_sh,
            dv_accum_buf, sample_score, export_score, dv_bias_steps,
            dv_visit, (uint32_t)std::max(cfg.dead_after_steps, 0),
            dv_max_weight, min_weight, dead_by_opacity,
            sh_optim_bits, num_sh,
            dv_sh_quant_bounds, sh_bounds_per_splat,
            dv_sh_value_packed, dv_sh_value_bounds,
            sh_value_bits, sh_value_bounds_per_splat, num_sh_buffer,
            non_sh, engine().projective_state, engine().projective_information,
            2 * step + 0,
            split_budget, &num_dead
        );
        // Too many dead at once is a scene whose splats all weigh little, not
        // one with many to spare: back the weight test off, lowest first.
        if (dv_max_weight.data_ptr() != nullptr && cfg.max_dead_fraction > 0.0f) {
            const float dead = (float)num_dead / (float)std::max<int64_t>(cur_num_splats, 1);
            const float f = dead > cfg.max_dead_fraction
                ? std::max(std::sqrt(cfg.max_dead_fraction / dead), 0.5f) : 1.1f;
            mw.dead_below = std::clamp(min_weight * f, min_weight_floor, cfg.min_weight);
        }

        // Add more splats
        int64_t n_target = densify_target(cfg, cur_num_splats, densify_cap_at(cfg, step, max_num_splats));
        num_added = (int)std::max((int64_t)0, n_target - cur_num_splats);
        if (split_budget > 0)
            num_added = (int)std::max<int64_t>(0, std::min<int64_t>(num_added, split_budget - num_relocated));
        if (num_added > 0) {
            // The oversize channel draws first, so its candidate set is the
            // splats the accumulator actually covers.
            int n_oversize = 0;
            if (use_oversize_channel) {
                n_oversize = (int)std::lround(
                    cfg.oversize_split_fraction * (float)num_added);
                n_oversize = std::max(0, std::min(n_oversize, num_added));
            }
            // Under the split floor either draw can come back short.
            // `oversize` non-empty makes it the oversize channel's draw.
            auto add_split = [&](int64_t n_cur, int n_new, DeviceVector<float2> weights,
                                 DeviceVector<float> oversize, uint32_t seed) {
                return (int)add_splats_with_long_axis_split_tensor(
                    n_cur, n_new, split_opacity_k, cfg.min_split_opacity,
                    cfg.reset_split_parent,
                    dv_means, dv_quats, dv_scales, dv_opacs, dv_features_dc, dv_features_sh,
                    dv_g1_means, dv_g1_quats, dv_g1_scales, dv_g1_opacs, dv_g1_features_dc, dv_g1_features_sh,
                    dv_g2_means, dv_g2_quats, dv_g2_scales, dv_g2_opacs, dv_g2_features_dc, dv_g2_features_sh,
                    dv_accum_buf, weights, export_score, oversize, cfg.oversize_score_blend,
                    dv_bias_steps, dv_visit, dv_max_weight,
                    sh_optim_bits, num_sh,
                    dv_sh_quant_bounds, sh_bounds_per_splat,
                    dv_sh_value_packed, dv_sh_value_bounds,
                    sh_value_bits, sh_value_bounds_per_splat, num_sh_buffer,
                    non_sh, engine().projective_state, engine().projective_information,
                    seed
                );
            };
            auto& dv_score = sample_score;
            if (n_oversize > 0) {
                const int n_quota = n_oversize;
                n_oversize = add_split(cur_num_splats, n_oversize, dv_score, dv_oversize,
                                       2 * step + 1 + 0x5bf03635u);
                num_added -= n_quota - n_oversize;
                // Do not sample first-draw children in the second draw.
                if (dv_score.data_ptr())
                    backend::memset_sync(dv_score.data_ptr() + cur_num_splats,
                                         0, (size_t)n_oversize * sizeof(float2));
            }
            if (num_added - n_oversize > 0)
                num_added = n_oversize + add_split(cur_num_splats + n_oversize,
                                                   num_added - n_oversize, dv_score,
                                                   DeviceVector<float>(), 2 * step + 1);
        }
    }

    // Reset accum buffer after densification step; a learned score carries on.
    if (do_densify && dv_accum_buf.data_ptr() != nullptr && !cfg.learned_score) {
        backend::memset_sync(dv_accum_buf.data_ptr(), 0, dv_accum_buf.size() * sizeof(float2));
    }
    if (do_densify && dv_oversize.data_ptr() != nullptr) {
        backend::memset_sync(dv_oversize.data_ptr(), 0,
                             dv_oversize.size() * sizeof(float));
    }

    // Exploration noise, gated on min(opacity, peak alpha * T): an opaque splat that
    // stays hidden behind others explores like a faint one.
    if (cfg.noise_lr > 0.0f && cfg.noise_lr_final > 0.0f) {
        float noise_scalar = cfg.noise_lr * powf(cfg.noise_lr_final / cfg.noise_lr, progress);
        const auto& mwn = engine().max_weight;
        const bool gate = cfg.noise_gate_peak_weight && mwn.value.data_ptr() != nullptr;
        revised_add_noise_tensor(
            cur_num_splats + num_added, noise_scalar,
            dv_radii, dv_means, dv_scales, dv_quats, dv_opacs,
            gate ? mwn.value : DeviceVector<float>(),
            gate ? std::exp2(-(float)(step - mwn.base_step) / mwn.half_life) : 1.0f, step);
    }

    if (stats.valid)
        std::fprintf(stderr,
                     "[densify] step=%d n=%lld dead=%lld dead_opacity=%lld dead_weight=%lld "
                     "dead_stale=%lld relocated=%lld added=%d alpha_p10=%.4f alpha_p50=%.4f "
                     "alpha_p90=%.4f low05=%.4f marginal=%.4f floor=%.3f under_floor=%.4f "
                     "draw_under_floor=%.4f\n",
                     step, (long long)cur_num_splats, (long long)num_dead,
                     (long long)stats.dead_opacity, (long long)stats.dead_weight,
                     (long long)stats.dead_stale, (long long)num_relocated, num_added,
                     stats.alpha_p10, stats.alpha_p50, stats.alpha_p90, stats.low05, stats.marginal,
                     stats.floor, stats.under_floor, stats.draw_under_floor);
    if (do_densify) {
        engine().optim.last_num_dead      = num_dead;
        engine().optim.last_num_relocated = num_relocated;
        ++engine().pca_reg.splat_epoch;
    }
    // SS_VISIT_LOG=1: what the render counters hold at each refine step, in
    // English like the other deep diagnostics.
    static const bool log_visit = [] {
        const char* v = spirula::env("VISIT_LOG");
        return v && *v && v[0] != '0';
    }();
    if (do_densify && log_visit && dv_visit.data_ptr() != nullptr) {
        std::vector<uint32_t> h((size_t)cur_num_splats);
        backend::memcpy_sync(h.data(), dv_visit.data_ptr(),
                             h.size() * sizeof(uint32_t), backend::MemcpyKind::DeviceToHost);
        std::vector<uint32_t> r(h.size()), u(h.size());
        int64_t never = 0;
        for (size_t i = 0; i < h.size(); ++i) {
            r[i] = visit_renders(h[i]);
            u[i] = visit_unrendered_steps(h[i]);
            never += r[i] == 0u;
        }
        std::sort(r.begin(), r.end());
        std::sort(u.begin(), u.end());
        const size_t n = h.size();
        std::fprintf(stderr,
                     "[visit] step %d: never rendered %.1f%%, renders p10 %u median %u p90 %u, "
                     "unrendered streak median %u p90 %u max %u\n",
                     step, 100.0 * (double)never / (double)std::max<size_t>(n, 1),
                     r[n / 10], r[n / 2], r[(9 * n) / 10], u[n / 2], u[(9 * n) / 10], u[n - 1]);
    }
    engine().cur_num_splats = cur_num_splats + num_added;
    DevicePool::global().set_splat_counts(engine().cur_num_splats, engine().max_num_splats);
    return num_added;
}

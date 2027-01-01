// Cube-size knob helpers (card t_1b9fa053). Binning, flagging, removal
// planning + state carry. The refine-round hooks live in EngineDensify.cpp;
// this file is the machinery they call. Probe grounding: phase28 verdict
// report (M:/Projects/spirula-quality/phase28/) -- records win over prose.

#include "engine/CubeKnob.h"

#include "engine/Engine.h"
#include "engine/EngineInternal.h"
#include "engine/EngineState.h"
#include "engine/TriangleDensify.h"

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <utility>

namespace cube_knob {
namespace {

// World max-edge of row i, the same vertex mirror the densify probs use
// (EngineDensify.cpp triangle branch). Phase28 reconstruction gate:
// maxdiff 7.26e-06 over 341,645 splats.
float _world_max_edge(const float* means, const float* quats, const float* scales,
                      int64_t i) {
    const float m[3] = {means[i * 3], means[i * 3 + 1], means[i * 3 + 2]};
    const float q[4] = {quats[i * 4], quats[i * 4 + 1], quats[i * 4 + 2],
                        quats[i * 4 + 3]};
    const float s[3] = {scales[i * 3], scales[i * 3 + 1], scales[i * 3 + 2]};
    float verts[3][3];
    triangle_densify::verts_from_row(m, q, s, verts);
    float me = 0.0f;
    for (int a = 0; a < 3; ++a) {
        const int b = (a + 1) % 3;
        const float dx = verts[a][0] - verts[b][0];
        const float dy = verts[a][1] - verts[b][1];
        const float dz = verts[a][2] - verts[b][2];
        me = std::max(me, std::sqrt(dx * dx + dy * dy + dz * dz));
    }
    return me;
}

// Cell index of a coordinate along one axis, clipped to the boundary cell.
int64_t _clip_cell(float coord, float lo, float size, int64_t n) {
    const float t = (coord - lo) / size;
    int64_t c = (int64_t)std::floor(t);
    if (c < 0) c = 0;
    if (c > n - 1) c = n - 1;
    return c;
}

// D2H -> permute by keep -> H2D for one element-per-row device vector.
template <typename T>
void _carry_vec(DeviceVector<T>& dv, int64_t cur, const RemovalPlan& plan) {
    if (dv.data_ptr() == nullptr || dv.size() < cur) return;
    std::vector<T> tmp(cur);
    backend::memcpy_sync(tmp.data(), dv.data_ptr(), (size_t)cur * sizeof(T),
                         backend::MemcpyKind::DeviceToHost);
    for (int64_t i = 0; i < plan.new_cur; i++) tmp[i] = tmp[plan.keep[i]];
    backend::memcpy_sync(dv.data_ptr(), tmp.data(), (size_t)cur * sizeof(T),
                         backend::MemcpyKind::HostToDevice);
}

// Same for a [cur, cols] device tensor (row-major).
template <typename T>
void _carry_t2d(DeviceTensor2D<T>& t, int64_t cur, const RemovalPlan& plan) {
    if (t.data_ptr() == nullptr || t.template size<0>() < cur) return;
    const int64_t cols = t.template size<1>();
    std::vector<T> tmp((size_t)cur * cols);
    backend::memcpy_sync(tmp.data(), t.data_ptr(), (size_t)cur * cols * sizeof(T),
                         backend::MemcpyKind::DeviceToHost);
    for (int64_t i = 0; i < plan.new_cur; i++) {
        const int64_t src = plan.keep[i];
        for (int64_t c = 0; c < cols; c++)
            tmp[(size_t)i * cols + c] = tmp[(size_t)src * cols + c];
    }
    backend::memcpy_sync(t.data_ptr(), tmp.data(), (size_t)cur * cols * sizeof(T),
                         backend::MemcpyKind::HostToDevice);
}

}  // namespace

// Per-run binning cache (reset_run clears it at each run's first round).
namespace {
float s_lo[3] = {0.0f, 0.0f, 0.0f};
float s_hi[3] = {0.0f, 0.0f, 0.0f};
bool s_bounds_have = false;
bool s_warned = false;
bool s_grid_warned = false;
}  // namespace

void reset_run() {
    s_bounds_have = false;
    s_warned = false;
    s_grid_warned = false;
}

std::vector<int64_t> removal_set(const Binning& b, const std::vector<int64_t>& alive,
                                 int k, double max_frac) {
    std::vector<int64_t> r;
    if (!b.valid || k < 1) return r;
    for (int64_t i : alive) {
        if (!b.flagged[i] || b.cell_of[i] < 0) continue;
        // The occupancy gate is the card's "not protected" term: sparse cells
        // (< k members) never lose members, so isolated geometry survives.
        auto it = std::lower_bound(b.cell_idx.begin(), b.cell_idx.end(), b.cell_of[i]);
        if (it == b.cell_idx.end() || *it != b.cell_of[i]) continue;
        if (b.cell_count[it - b.cell_idx.begin()] < k) continue;
        r.push_back(i);
    }
    if (max_frac > 0.0 && (double)r.size() > max_frac * (double)b.n_alive) {
        // Safety cap: keep the lowest-indexed removals (deterministic).
        r.resize((size_t)(max_frac * (double)b.n_alive));
    }
    return r;
}

RemovalPlan plan_removal(int64_t cur, const std::vector<int64_t>& rem,
                         const int64_t* cell_of) {
    RemovalPlan plan;
    if (rem.empty() || cur <= 0) return plan;
    std::vector<char> gone((size_t)cur, 0);
    for (int64_t r : rem) {
        if (r >= 0 && r < cur) gone[(size_t)r] = 1;
    }
    plan.old_to_new.assign((size_t)cur, -1);
    int64_t next = 0;
    for (int64_t i = 0; i < cur; i++) {
        if (!gone[(size_t)i]) {
            plan.old_to_new[(size_t)i] = next;
            plan.keep.push_back(i);
            next++;
        }
    }
    for (int64_t r : rem) {
        if (r >= 0 && r < cur) plan.removed.push_back(r);
    }
    if (cell_of != nullptr) {
        std::vector<int64_t> cells;
        for (int64_t r : plan.removed) {
            const int64_t c = cell_of[r];
            if (c >= 0) cells.push_back(c);
        }
        std::sort(cells.begin(), cells.end());
        cells.erase(std::unique(cells.begin(), cells.end()), cells.end());
        plan.removed_cells.swap(cells);
    }
    plan.new_cur = next;
    plan.fired = next < cur;
    return plan;
}

bool state_carryable() {
    // Packed optim state and packed world values carry per-block bounds that
    // a row permutation invalidates; removal must not fire on those runs.
    return !engine().optim.sh_quantize_enabled() &&
           !engine().optim.non_sh_quantize_enabled() &&
           !engine().world.sh_value_quantize_enabled();
}

bool apply_removal(int64_t cur, std::vector<float3>& means, std::vector<float4>& quats,
                   std::vector<float3>& scales, std::vector<float2>& hard,
                   const RemovalPlan& plan) {
    if (!plan.fired) return true;
    if (!state_carryable()) return false;
    // Host geometry, in place: keep is ascending with keep[i] >= i.
    for (int64_t i = 0; i < plan.new_cur; i++) means[i] = means[plan.keep[i]];
    for (int64_t i = 0; i < plan.new_cur; i++) quats[i] = quats[plan.keep[i]];
    for (int64_t i = 0; i < plan.new_cur; i++) scales[i] = scales[plan.keep[i]];
    for (int64_t i = 0; i < plan.new_cur; i++) hard[i] = hard[plan.keep[i]];
    // Optimizer state (fp32 set; the Gaussian path's split machinery carries
    // none of it, so this is strictly more index-correct than the base).
    auto& O = engine().optim;
    _carry_vec(O.g1_means, cur, plan);
    _carry_vec(O.g1_quats, cur, plan);
    _carry_vec(O.g1_scales, cur, plan);
    _carry_vec(O.g1_opacities, cur, plan);
    _carry_vec(O.g1_features_dc, cur, plan);
    _carry_t2d(O.g1_features_sh, cur, plan);
    _carry_vec(O.g1_hardness, cur, plan);
    _carry_t2d(O.g1_ch_coeffs, cur, plan);
    _carry_vec(O.g2_means, cur, plan);
    _carry_vec(O.g2_quats, cur, plan);
    _carry_vec(O.g2_scales, cur, plan);
    _carry_vec(O.g2_opacities, cur, plan);
    _carry_vec(O.g2_features_dc, cur, plan);
    _carry_t2d(O.g2_features_sh, cur, plan);
    _carry_vec(O.g2_hardness, cur, plan);
    _carry_t2d(O.g2_ch_coeffs, cur, plan);
    _carry_vec(O.bias_correction_steps, cur, plan);
    _carry_vec(O.mb_bits, cur, plan);
    _carry_vec(O.radii, cur, plan);
    _carry_vec(O.accum_buffer, cur, plan);
    _carry_vec(O.visit_counters, cur, plan);
    _carry_vec(engine().max_weight.value, cur, plan);
    _carry_vec(engine().projective_state, cur, plan);
    _carry_vec(engine().projective_centers, cur, plan);
    _carry_vec(engine().projective_information, cur, plan);
    _carry_vec(engine().projective_angular_bound, cur, plan);
    // World attributes (the refine block re-reads ch/dc/sh after the carry).
    _carry_t2d(engine().world.ch_coeffs, cur, plan);
    _carry_vec(engine().world.features_dc, cur, plan);
    _carry_t2d(engine().world.features_sh, cur, plan);
    _carry_vec(engine().world.opacities, cur, plan);
    return true;
}

bool bin(int step, const DensifyConfig& cfg, int64_t cur, const float* means,
         const float* quats, const float* scales, const int64_t* alive,
         int64_t n_alive, Binning& out) {
    out = Binning{};
    const float size = cfg.cube_knob_size;
    const float multiple = cfg.cube_knob_multiple;
    if (!(size > 0.0f) || !std::isfinite(size) ||
        !(multiple > 0.0f) || !std::isfinite(multiple) ||
        cur <= 0 || n_alive <= 0 || means == nullptr || quats == nullptr ||
        scales == nullptr || alive == nullptr) {
        if (!s_warned) {
            s_warned = true;
            fprintf(stderr, "[cube-knob] step=%d binning skipped: invalid inputs\n",
                    step);
        }
        return false;
    }
    out.cur = cur;
    out.n_alive = n_alive;
    out.flagged.assign((size_t)cur, 0);
    out.cell_of.assign((size_t)cur, -1);

    // Robust-core bounds: p5/p95 of the alive centroids, once per run. The
    // bbox grid degenerates under outlier stretch (phase28 Knn.h lesson).
    if (!s_bounds_have) {
        for (int a = 0; a < 3; a++) {
            std::vector<float> vals;
            vals.reserve((size_t)n_alive);
            for (int64_t i = 0; i < n_alive; i++)
                vals.push_back(means[alive[i] * 3 + a]);
            const int64_t n = (int64_t)vals.size();
            const int64_t i5 = std::min<int64_t>(n / 20, n - 1);
            const int64_t i95 = std::min<int64_t>((n * 19) / 20, n - 1);
            std::nth_element(vals.begin(), vals.begin() + i5, vals.end());
            const float p5 = vals[(size_t)i5];
            std::nth_element(vals.begin(), vals.begin() + i95, vals.end());
            const float p95 = vals[(size_t)i95];
            s_lo[a] = p5;
            s_hi[a] = std::max(p95, p5 + size);  // at least one cell per axis
        }
        s_bounds_have = true;
    }
    out.lo[0] = s_lo[0]; out.lo[1] = s_lo[1]; out.lo[2] = s_lo[2];
    out.hi[0] = s_hi[0]; out.hi[1] = s_hi[1]; out.hi[2] = s_hi[2];

    const int64_t nx = std::max<int64_t>(1, (int64_t)std::ceil((s_hi[0] - s_lo[0]) / size));
    const int64_t ny = std::max<int64_t>(1, (int64_t)std::ceil((s_hi[1] - s_lo[1]) / size));
    const int64_t nz = std::max<int64_t>(1, (int64_t)std::ceil((s_hi[2] - s_lo[2]) / size));
    if (nx * ny * nz > 8LL * 1024 * 1024) {
        if (!s_grid_warned) {
            s_grid_warned = true;
            fprintf(stderr, "[cube-knob] step=%d binning skipped: grid %lldx%lldx%lld "
                    "exceeds the 8M-cell cap (cube size too small?)\n",
                    step, (long long)nx, (long long)ny, (long long)nz);
        }
        return false;
    }

    // Bin the alive rows; collect (cell, me) pairs for the aggregation.
    std::vector<std::pair<int64_t, float>> pairs;
    pairs.reserve((size_t)n_alive);
    std::vector<float> me((size_t)cur, 0.0f);
    for (int64_t j = 0; j < n_alive; j++) {
        const int64_t i = alive[j];
        me[(size_t)i] = _world_max_edge(means, quats, scales, i);
        const int64_t ix = _clip_cell(means[i * 3 + 0], s_lo[0], size, nx);
        const int64_t iy = _clip_cell(means[i * 3 + 1], s_lo[1], size, ny);
        const int64_t iz = _clip_cell(means[i * 3 + 2], s_lo[2], size, nz);
        const int64_t c = (iz * ny + iy) * nx + ix;
        out.cell_of[(size_t)i] = c;
        pairs.emplace_back(c, me[(size_t)i]);
    }

    // Aggregate per cell (ascending) and flag.
    std::sort(pairs.begin(), pairs.end());
    out.cell_idx.reserve(pairs.size());
    out.cell_count.reserve(pairs.size());
    out.cell_mean.reserve(pairs.size());
    int64_t j = 0;
    while (j < (int64_t)pairs.size()) {
        int64_t k = j;
        while (k < (int64_t)pairs.size() && pairs[k].first == pairs[j].first) k++;
        const int64_t c = pairs[j].first;
        const int64_t count = k - j;
        float sum = 0.0f;
        for (int64_t t = j; t < k; t++) sum += pairs[t].second;
        const float mean = sum / (float)count;
        out.cell_idx.push_back(c);
        out.cell_count.push_back(count);
        out.cell_mean.push_back(mean);
        // Occupancy histogram.
        if (count == 1) out.hist[0]++;
        else if (count < 8) out.hist[1]++;
        else if (count < 16) out.hist[2]++;
        else if (count < 64) out.hist[3]++;
        else if (count < 256) out.hist[4]++;
        else out.hist[5]++;
        if (count >= cfg.cube_knob_min_occupancy) out.n_cells_ge_k++;
        j = k;
    }
    // Flag pass over the alive rows (cell_of is populated above).
    for (int64_t i2 = 0; i2 < n_alive; i2++) {
        const int64_t i = alive[i2];
        const int64_t c = out.cell_of[(size_t)i];
        if (c < 0) continue;
        auto it = std::lower_bound(out.cell_idx.begin(), out.cell_idx.end(), c);
        if (it == out.cell_idx.end() || *it != c) continue;
        const float mean = out.cell_mean[it - out.cell_idx.begin()];
        if (me[(size_t)i] > multiple * mean) {
            out.flagged[(size_t)i] = 1;
            out.n_flagged++;
        }
    }
    out.n_cells = (int64_t)out.cell_idx.size();
    out.valid = true;
    return true;
}

}  // namespace cube_knob
// CoverageSteer.cpp -- see CoverageSteer.h for the contract.

#include "engine/CoverageSteer.h"

#include "engine/TriangleDensify.h"

#include "core/Env.h"
#include "core/SplatVisitState.h"

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <stdexcept>
#include <string>
#include <vector>

namespace {

struct Params {
    std::string mode = "cf";
    float boost = 4.0f;
    float cell = 0.05f;
    float pop_frac = 0.25f;
    float edge = 0.02f;
    float late_frac = 0.3f;
    float op_rate = 0.05f;
    float op_cap = 1.5f;
};

Params g_p;
bool g_ready = false;
bool g_visit_warned = false;
bool g_grid_warned = false;

// Per-round telemetry (reset at each hook entry).
int64_t g_vis = 0, g_fired = 0, g_applied = 0, g_capped = 0, g_cells = 0;
double g_med_pop = 0.0;

// Reusable cf grid scratch.
std::vector<int32_t> g_counts;

float env_f(const char* suffix, float def) {
    const char* v = spirula::env(suffix);
    if (!v || !*v) return def;
    try {
        return std::stof(v);
    } catch (...) {
        throw std::runtime_error(std::string("coverage-steer: SS_") + suffix +
                                 " is not a number: '" + v + "'");
    }
}

void require_positive(const char* suffix, float v) {
    if (!std::isfinite(v) || !(v > 0.0f))
        throw std::runtime_error(std::string("coverage-steer: SS_") + suffix +
                                 " must be finite and > 0");
}

void warn_no_visit() {
    if (g_visit_warned) return;
    g_visit_warned = true;
    std::fprintf(stderr,
                 "[coverage-steer] warning: visit counters unavailable; "
                 "steering skipped\n");
}

// Max world-space edge of a splat triangle (same vertex math as the densify
// probs loop).
float max_edge_of(const float* mean, const float* quat, const float* scale) {
    float verts[3][3];
    triangle_densify::verts_from_row(mean, quat, scale, verts);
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

void configure() {
    if (g_ready) return;
    g_ready = true;
    const char* mode = spirula::env("COVERAGE_STEER_MODE");
    g_p.mode = (mode && *mode) ? mode : "cf";
    if (g_p.mode != "cf" && g_p.mode != "sp")
        throw std::runtime_error("coverage-steer: SS_COVERAGE_STEER_MODE must be "
                                 "cf or sp, got '" + g_p.mode + "'");
    g_p.boost = env_f("COVERAGE_STEER_BOOST", g_p.boost);
    g_p.cell = env_f("COVERAGE_STEER_CELL", g_p.cell);
    g_p.pop_frac = env_f("COVERAGE_STEER_POP_FRAC", g_p.pop_frac);
    g_p.edge = env_f("COVERAGE_STEER_EDGE", g_p.edge);
    g_p.late_frac = env_f("COVERAGE_STEER_LATE_FRAC", g_p.late_frac);
    g_p.op_rate = env_f("COVERAGE_STEER_OP_RATE", g_p.op_rate);
    g_p.op_cap = env_f("COVERAGE_STEER_OP_CAP", g_p.op_cap);
    require_positive("COVERAGE_STEER_BOOST", g_p.boost);
    require_positive("COVERAGE_STEER_CELL", g_p.cell);
    require_positive("COVERAGE_STEER_EDGE", g_p.edge);
    require_positive("COVERAGE_STEER_LATE_FRAC", g_p.late_frac);
    require_positive("COVERAGE_STEER_OP_RATE", g_p.op_rate);
    require_positive("COVERAGE_STEER_OP_CAP", g_p.op_cap);
    if (!std::isfinite(g_p.pop_frac) || g_p.pop_frac < 0.0f)
        throw std::runtime_error("coverage-steer: SS_COVERAGE_STEER_POP_FRAC must "
                                 "be finite and >= 0");
    if (g_p.late_frac > 1.0f)
        throw std::runtime_error("coverage-steer: SS_COVERAGE_STEER_LATE_FRAC must "
                                 "be <= 1");
    std::fprintf(stderr,
                 "[coverage-steer] configured: mode=%s boost=%.2f cell=%.3f "
                 "pop_frac=%.2f edge=%.3f late_frac=%.2f op_rate=%.3f op_cap=%.2f\n",
                 g_p.mode.c_str(), g_p.boost, g_p.cell, g_p.pop_frac, g_p.edge,
                 g_p.late_frac, g_p.op_rate, g_p.op_cap);
}

}  // namespace

bool coverage_steer_enabled() {
    static const bool on = [] {
        if (!spirula::env_on("COVERAGE_STEER")) return false;
        configure();
        return true;
    }();
    return on;
}

void coverage_steer_boost_probs(int step, int64_t cur, const float* means,
                                const float* quats, const float* scales,
                                float* probs, const uint32_t* visit) {
    if (g_p.mode != "cf" || cur <= 0) return;
    if (!visit) { warn_no_visit(); return; }
    g_vis = g_fired = g_cells = 0;
    g_med_pop = 0.0;

    // World-space bounds of the means; NaN means drop the population term.
    float mn[3] = { INFINITY, INFINITY, INFINITY };
    float mx[3] = { -INFINITY, -INFINITY, -INFINITY };
    for (int64_t i = 0; i < cur; ++i) {
        for (int j = 0; j < 3; ++j) {
            const float v = means[(size_t)i * 3 + (size_t)j];
            mn[j] = std::min(mn[j], v);
            mx[j] = std::max(mx[j], v);
        }
    }
    bool grid_ok = true;
    for (int j = 0; j < 3; ++j)
        if (!std::isfinite(mn[j]) || !std::isfinite(mx[j])) grid_ok = false;
    int64_t dims[3] = { 1, 1, 1 };
    int64_t total = 1;
    if (grid_ok) {
        for (int j = 0; j < 3; ++j) {
            dims[j] = std::max<int64_t>(
                (int64_t)std::ceil((mx[j] - mn[j]) / g_p.cell) + 1, 1);
            total *= dims[j];
        }
        // 16M-cell guard: over cap -> population term off, extent only.
        if (total > 16000000) {
            grid_ok = false;
            if (!g_grid_warned) {
                g_grid_warned = true;
                std::fprintf(stderr,
                             "[coverage-steer] warning: grid %lld cells over cap; "
                             "population term off (extent term only)\n",
                             (long long)total);
            }
        }
    }

    std::vector<int64_t> cell_idx((size_t)cur, -1);
    std::vector<float> edge((size_t)cur, 0.0f);
    for (int64_t i = 0; i < cur; ++i) {
        const float* m = means + (size_t)i * 3;
        edge[(size_t)i] = max_edge_of(m, quats + (size_t)i * 4,
                                      scales + (size_t)i * 3);
        if (!grid_ok) continue;
        int64_t c[3];
        bool ok = true;
        for (int j = 0; j < 3; ++j) {
            if (!std::isfinite(m[j])) { ok = false; break; }
            const int64_t v = (int64_t)std::floor((m[j] - mn[j]) / g_p.cell);
            c[j] = std::min<int64_t>(std::max<int64_t>(v, 0), dims[j] - 1);
        }
        if (ok) cell_idx[(size_t)i] = (c[0] * dims[1] + c[1]) * dims[2] + c[2];
    }

    double med_pop = 0.0;
    if (grid_ok) {
        if ((int64_t)g_counts.size() != total) g_counts.resize((size_t)total);
        std::fill(g_counts.begin(), g_counts.end(), 0);
        for (int64_t i = 0; i < cur; ++i)
            if (cell_idx[(size_t)i] >= 0)
                ++g_counts[(size_t)cell_idx[(size_t)i]];
        std::vector<int32_t> nz;
        for (int32_t c : g_counts)
            if (c > 0) nz.push_back(c);
        g_cells = (int64_t)nz.size();
        if (!nz.empty()) {
            std::nth_element(nz.begin(), nz.begin() + nz.size() / 2, nz.end());
            med_pop = (double)nz[nz.size() / 2];
        }
    }
    g_med_pop = med_pop;
    const double pop_floor = g_p.pop_frac * med_pop;

    for (int64_t i = 0; i < cur; ++i) {
        if (visit_renders(visit[(size_t)i]) == 0) continue;
        ++g_vis;
        bool fire = false;
        if (grid_ok && cell_idx[(size_t)i] >= 0 &&
            (double)g_counts[(size_t)cell_idx[(size_t)i]] < pop_floor)
            fire = true;
        if (!fire && std::isfinite(edge[(size_t)i]) && edge[(size_t)i] < g_p.edge)
            fire = true;
        if (!fire) continue;
        ++g_fired;
        probs[(size_t)i] *= g_p.boost;
    }
    std::fprintf(stderr,
                 "[coverage-steer] step=%d mode=cf rows=%lld vis=%lld fired=%lld "
                 "fire=%.3f cells=%lld med_pop=%.1f boost=%.2f\n",
                 step, (long long)cur, (long long)g_vis, (long long)g_fired,
                 g_vis > 0 ? (double)g_fired / (double)g_vis : 0.0,
                 (long long)g_cells, g_med_pop, g_p.boost);
}

void coverage_steer_ramp_hardness(int step, int64_t cur, int64_t stop_step,
                                  const float* means, const float* quats,
                                  const float* scales, float* hard_x,
                                  int64_t hard_stride, const uint32_t* visit) {
    if (g_p.mode != "sp" || cur <= 0 || stop_step <= 0) return;
    if (step < (int64_t)(g_p.late_frac * (double)stop_step)) return;
    if (!visit) { warn_no_visit(); return; }
    g_vis = g_fired = g_applied = g_capped = 0;

    for (int64_t i = 0; i < cur; ++i) {
        if (visit_renders(visit[(size_t)i]) == 0) continue;
        ++g_vis;
        const float me = max_edge_of(means + (size_t)i * 3,
                                     quats + (size_t)i * 4,
                                     scales + (size_t)i * 3);
        if (!std::isfinite(me) || !(me < g_p.edge)) continue;
        ++g_fired;
        float& hx = hard_x[(size_t)i * (size_t)hard_stride];
        if (!std::isfinite(hx)) continue;  // dead rows: the mask handles them
        if (hx >= g_p.op_cap) { ++g_capped; continue; }
        float nx = hx + g_p.op_rate;
        if (nx > g_p.op_cap) nx = g_p.op_cap;
        hx = nx;
        ++g_applied;
    }
    std::fprintf(stderr,
                 "[coverage-steer] step=%d mode=sp rows=%lld vis=%lld fired=%lld "
                 "fire=%.3f applied=%lld capped=%lld\n",
                 step, (long long)cur, (long long)g_vis, (long long)g_fired,
                 g_vis > 0 ? (double)g_fired / (double)g_vis : 0.0,
                 (long long)g_applied, (long long)g_capped);
}
// CoverageSteer.cpp -- see CoverageSteer.h for the contract.

#include "engine/CoverageSteer.h"

#include "engine/TriangleDensify.h"

#include "core/Env.h"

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
    float rad = 1.0f;
    float edge = 0.04f;
    float late_frac = 0.3f;
    float op_rate = 0.05f;
    float op_cap = 1.5f;
};

Params g_p;
bool g_ready = false;

// Per-round telemetry (reset at each hook entry).
int64_t g_rows = 0, g_fired = 0, g_applied = 0, g_capped = 0;

// Frozen DEF-A seat volume (phase14 seat_volume_geom.json): centre, PCA axes
// (major/mid/minor rows), per-axis std. Membership mirrors p1_seat_volume.py:
// |proj| <= rad * (1.0, 1.0, 1.5) * std.
const float kSeatC[3] = { 0.7473748759417944f, 1.1351553368815333f,
                          0.0191344545678955f };
const float kSeatAxes[3][3] = {
    { -0.7919339930051329f, -0.5360515033309543f, -0.2923855955746960f },
    { -0.2820809170903307f, -0.1035071856721735f, 0.9537906577062414f },
    { -0.5415449260554696f, 0.8378156409920082f, -0.0692390408131581f },
};
const float kSeatStd[3] = { 0.3556842349954645f, 0.2172161886171133f,
                            0.1600740992508719f };
const float kSeatRad[3] = { 1.0f, 1.0f, 1.5f };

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

bool in_seat_volume(const float* m) {
    const float rel[3] = { m[0] - kSeatC[0], m[1] - kSeatC[1], m[2] - kSeatC[2] };
    for (int j = 0; j < 3; ++j) {
        if (!std::isfinite(m[j])) return false;
        const float proj = rel[0] * kSeatAxes[j][0] + rel[1] * kSeatAxes[j][1] +
                           rel[2] * kSeatAxes[j][2];
        if (std::fabs(proj) > g_p.rad * kSeatRad[j] * kSeatStd[j]) return false;
    }
    return true;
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
    g_p.rad = env_f("COVERAGE_STEER_RAD", g_p.rad);
    g_p.edge = env_f("COVERAGE_STEER_EDGE", g_p.edge);
    g_p.late_frac = env_f("COVERAGE_STEER_LATE_FRAC", g_p.late_frac);
    g_p.op_rate = env_f("COVERAGE_STEER_OP_RATE", g_p.op_rate);
    g_p.op_cap = env_f("COVERAGE_STEER_OP_CAP", g_p.op_cap);
    require_positive("COVERAGE_STEER_BOOST", g_p.boost);
    require_positive("COVERAGE_STEER_RAD", g_p.rad);
    require_positive("COVERAGE_STEER_EDGE", g_p.edge);
    require_positive("COVERAGE_STEER_LATE_FRAC", g_p.late_frac);
    require_positive("COVERAGE_STEER_OP_RATE", g_p.op_rate);
    require_positive("COVERAGE_STEER_OP_CAP", g_p.op_cap);
    if (g_p.late_frac > 1.0f)
        throw std::runtime_error("coverage-steer: SS_COVERAGE_STEER_LATE_FRAC must "
                                 "be <= 1");
    std::fprintf(stderr,
                 "[coverage-steer] configured: mode=%s boost=%.2f rad=%.2f "
                 "edge=%.3f late_frac=%.2f op_rate=%.3f op_cap=%.2f\n",
                 g_p.mode.c_str(), g_p.boost, g_p.rad, g_p.edge,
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
                                float* probs) {
    if (g_p.mode != "cf" || cur <= 0) return;
    g_rows = g_fired = 0;
    for (int64_t i = 0; i < cur; ++i) {
        ++g_rows;
        if (!in_seat_volume(means + (size_t)i * 3)) continue;
        ++g_fired;
        probs[(size_t)i] *= g_p.boost;
    }
    std::fprintf(stderr,
                 "[coverage-steer] step=%d mode=cf rows=%lld in_vol=%lld fire=%.4f "
                 "boost=%.2f\n",
                 step, (long long)g_rows, (long long)g_fired,
                 g_rows > 0 ? (double)g_fired / (double)g_rows : 0.0, g_p.boost);
}

void coverage_steer_ramp_hardness(int step, int64_t cur, int64_t stop_step,
                                  const float* means, const float* quats,
                                  const float* scales, float* hard_x,
                                  int64_t hard_stride) {
    if (g_p.mode != "sp" || cur <= 0 || stop_step <= 0) return;
    if (step < (int64_t)(g_p.late_frac * (double)stop_step)) return;
    g_rows = g_fired = g_applied = g_capped = 0;
    for (int64_t i = 0; i < cur; ++i) {
        ++g_rows;
        if (!in_seat_volume(means + (size_t)i * 3)) continue;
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
                 "[coverage-steer] step=%d mode=sp rows=%lld fired=%lld "
                 "applied=%lld capped=%lld\n",
                 step, (long long)g_rows, (long long)g_fired,
                 (long long)g_applied, (long long)g_capped);
}

bool coverage_steer_in_seat_volume(const float* mean) {
    return in_seat_volume(mean);
}
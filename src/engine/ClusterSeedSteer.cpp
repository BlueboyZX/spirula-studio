// ClusterSeedSteer.cpp -- see ClusterSeedSteer.h for the contract.

#include "engine/ClusterSeedSteer.h"

#include "engine/CoverageSteer.h"
#include "engine/TriangleDensify.h"

#include "core/Env.h"

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <stdexcept>
#include <string>

namespace {

struct Params {
    std::string mode = "seed";
    float boost = 32.0f;
    float seed_rad = 0.08f;
    float ramp_rad = 0.12f;
    float ramp_edge = 0.04f;
    float ramp_grow = 0.15f;
    float ramp_cap = 0.08f;
    float ramp_late = 0.3f;
};

Params g_p;
bool g_ready = false;

// Frozen fp-box geometry (phase14 seat_volume_geom.json via the phase17/18
// p3_dynamics.py:55-61, :90-100 convention). The DEF-A gate reuses
// CoverageSteer's frozen test (no geometry fork; probe-4 reuse precedent).
const float kFpC[3] = { 0.7473748759417944f, 1.1351553368815333f,
                        0.0191344545678955f };
const float kFpAxes[3][3] = {
    { -0.7919339930051329f, -0.5360515033309543f, -0.2923855955746960f },
    { -0.2820809170903307f, -0.1035071856721735f, 0.9537906577062414f },
    { -0.5415449260554696f, 0.8378156409920082f, -0.0692390408131581f },
};
const float kFpE = 0.12f;
const float kFpThick = 1.5f * 0.1600740992508719f;

float env_f(const char* suffix, float def) {
    const char* v = spirula::env(suffix);
    if (!v || !*v) return def;
    try {
        return std::stof(v);
    } catch (...) {
        throw std::runtime_error(std::string("cluster-seed: SS_") + suffix +
                                 " is not a number: '" + v + "'");
    }
}

void require_positive(const char* suffix, float v) {
    if (!std::isfinite(v) || !(v > 0.0f))
        throw std::runtime_error(std::string("cluster-seed: SS_") + suffix +
                                 " must be finite and > 0");
}

// Distance of a splat mean to the fp box (PCA frame), or -1 when the row
// is not void-adjacent (outside DEF-A, non-finite, or farther than rad).
// Inside the box the distance is 0 (the void's remnant population is a member).
float box_dist_of(const float* m, float rad) {
    for (int j = 0; j < 3; ++j)
        if (!std::isfinite(m[j])) return -1.0f;
    if (!coverage_steer_in_seat_volume(m)) return -1.0f;
    const float rel[3] = { m[0] - kFpC[0], m[1] - kFpC[1], m[2] - kFpC[2] };
    float d0 = std::fabs(rel[0] * kFpAxes[0][0] + rel[1] * kFpAxes[0][1] +
                         rel[2] * kFpAxes[0][2]) - kFpE;
    float d1 = std::fabs(rel[0] * kFpAxes[1][0] + rel[1] * kFpAxes[1][1] +
                         rel[2] * kFpAxes[1][2]) - kFpE;
    float d2 = std::fabs(rel[0] * kFpAxes[2][0] + rel[1] * kFpAxes[2][1] +
                         rel[2] * kFpAxes[2][2]) - kFpThick;
    d0 = std::max(d0, 0.0f);
    d1 = std::max(d1, 0.0f);
    d2 = std::max(d2, 0.0f);
    const float d = std::sqrt(d0 * d0 + d1 * d1 + d2 * d2);
    return d <= rad ? d : -1.0f;
}

// Max world-space edge of a splat triangle (same vertex math as the
// densify probs loop, CoverageSteer and ScaleOpacitySteer).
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
    const char* mode = spirula::env("CLUSTER_SEED_STEER_MODE");
    g_p.mode = (mode && *mode) ? mode : "seed";
    if (g_p.mode != "seed" && g_p.mode != "both")
        throw std::runtime_error("cluster-seed: SS_CLUSTER_SEED_STEER_MODE "
                                 "must be seed or both, got '" + g_p.mode + "'");
    g_p.boost = env_f("CLUSTER_SEED_STEER_BOOST", g_p.boost);
    g_p.seed_rad = env_f("CLUSTER_SEED_STEER_SEED_RAD", g_p.seed_rad);
    g_p.ramp_rad = env_f("CLUSTER_SEED_STEER_RAMP_RAD", g_p.ramp_rad);
    g_p.ramp_edge = env_f("CLUSTER_SEED_STEER_RAMP_EDGE", g_p.ramp_edge);
    g_p.ramp_grow = env_f("CLUSTER_SEED_STEER_RAMP_GROW", g_p.ramp_grow);
    g_p.ramp_cap = env_f("CLUSTER_SEED_STEER_RAMP_CAP", g_p.ramp_cap);
    g_p.ramp_late = env_f("CLUSTER_SEED_STEER_RAMP_LATE", g_p.ramp_late);
    require_positive("CLUSTER_SEED_STEER_BOOST", g_p.boost);
    require_positive("CLUSTER_SEED_STEER_SEED_RAD", g_p.seed_rad);
    require_positive("CLUSTER_SEED_STEER_RAMP_RAD", g_p.ramp_rad);
    require_positive("CLUSTER_SEED_STEER_RAMP_EDGE", g_p.ramp_edge);
    require_positive("CLUSTER_SEED_STEER_RAMP_GROW", g_p.ramp_grow);
    require_positive("CLUSTER_SEED_STEER_RAMP_CAP", g_p.ramp_cap);
    require_positive("CLUSTER_SEED_STEER_RAMP_LATE", g_p.ramp_late);
    if (g_p.ramp_late > 1.0f)
        throw std::runtime_error("cluster-seed: SS_CLUSTER_SEED_STEER_RAMP_LATE "
                                 "must be <= 1");
    if (g_p.ramp_cap < g_p.ramp_edge)
        throw std::runtime_error("cluster-seed: SS_CLUSTER_SEED_STEER_RAMP_CAP "
                                 "must be >= RAMP_EDGE");
    std::fprintf(stderr,
                 "[cluster-seed] configured: mode=%s boost=%.2f seed_rad=%.3f "
                 "ramp_rad=%.3f edge=%.3f grow=%.2f cap=%.3f late=%.2f\n",
                 g_p.mode.c_str(), g_p.boost, g_p.seed_rad, g_p.ramp_rad,
                 g_p.ramp_edge, g_p.ramp_grow, g_p.ramp_cap, g_p.ramp_late);
}

}  // namespace

bool cluster_seed_steer_enabled() {
    static const bool on = [] {
        if (!spirula::env_on("CLUSTER_SEED_STEER")) return false;
        configure();
        return true;
    }();
    return on;
}

void cluster_seed_steer_boost_probs(int step, int64_t cur, const float* means,
                                    float* probs) {
    if (cur <= 0) return;
    int64_t rows = 0, fired = 0;
    for (int64_t i = 0; i < cur; ++i) {
        ++rows;
        if (box_dist_of(means + (size_t)i * 3, g_p.seed_rad) < 0.0f) continue;
        ++fired;
        probs[(size_t)i] *= g_p.boost;
    }
    std::fprintf(stderr,
                 "[cluster-seed] step=%d mode=seed rows=%lld fired=%lld "
                 "fire=%.4f seed_rad=%.3f boost=%.2f\n",
                 step, (long long)rows, (long long)fired,
                 rows > 0 ? (double)fired / (double)rows : 0.0, g_p.seed_rad,
                 g_p.boost);
}

void cluster_seed_steer_ramp_scales(int step, int64_t cur, int64_t stop_step,
                                    const float* means, const float* quats,
                                    float* scales) {
    if (g_p.mode != "both" || cur <= 0 || stop_step <= 0) return;
    if (step < (int64_t)(g_p.ramp_late * (double)stop_step)) return;
    const float lg_max = std::log(1.0f + g_p.ramp_grow);
    int64_t rows = 0, fired = 0, applied = 0, capped = 0;
    for (int64_t i = 0; i < cur; ++i) {
        ++rows;
        if (box_dist_of(means + (size_t)i * 3, g_p.ramp_rad) < 0.0f) continue;
        const float me = max_edge_of(means + (size_t)i * 3,
                                     quats + (size_t)i * 4,
                                     scales + (size_t)i * 3);
        if (!std::isfinite(me)) continue;
        if (me > g_p.ramp_cap) ++capped;
        if (!(me < g_p.ramp_edge)) continue;
        ++fired;
        // Bounded per-round growth, hard ceiling at cap; the parked
        // parameterization keeps sz invariant under a common log-space
        // shift, so the triangle grows uniformly (exact: edges x exp(lg)).
        const float lg = std::min(lg_max, std::log(g_p.ramp_cap / me));
        float* s = scales + (size_t)i * 3;
        s[0] += lg;
        s[1] += lg;
        s[2] += lg;
        ++applied;
    }
    std::fprintf(stderr,
                 "[cluster-seed] step=%d mode=ramp rows=%lld fired=%lld "
                 "applied=%lld capped=%lld ramp_rad=%.3f\n",
                 step, (long long)rows, (long long)fired, (long long)applied,
                 (long long)capped, g_p.ramp_rad);
}
// ScaleOpacitySteer.cpp -- see ScaleOpacitySteer.h for the contract.

#include "engine/ScaleOpacitySteer.h"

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
    float edge = 0.04f;
    float late_frac = 0.3f;
    float grow = 0.15f;
    float cap = 0.08f;
};

Params g_p;
bool g_ready = false;

float env_f(const char* suffix, float def) {
    const char* v = spirula::env(suffix);
    if (!v || !*v) return def;
    try {
        return std::stof(v);
    } catch (...) {
        throw std::runtime_error(std::string("scale-opacity-steer: SS_") + suffix +
                                 " is not a number: '" + v + "'");
    }
}

void require_positive(const char* suffix, float v) {
    if (!std::isfinite(v) || !(v > 0.0f))
        throw std::runtime_error(std::string("scale-opacity-steer: SS_") + suffix +
                                 " must be finite and > 0");
}

// Max world-space edge of a splat triangle (same vertex math as the densify
// probs loop and CoverageSteer).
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
    g_p.edge = env_f("SCALE_OPACITY_STEER_EDGE", g_p.edge);
    g_p.late_frac = env_f("SCALE_OPACITY_STEER_LATE_FRAC", g_p.late_frac);
    g_p.grow = env_f("SCALE_OPACITY_STEER_GROW", g_p.grow);
    g_p.cap = env_f("SCALE_OPACITY_STEER_CAP", g_p.cap);
    require_positive("SCALE_OPACITY_STEER_EDGE", g_p.edge);
    require_positive("SCALE_OPACITY_STEER_LATE_FRAC", g_p.late_frac);
    require_positive("SCALE_OPACITY_STEER_GROW", g_p.grow);
    require_positive("SCALE_OPACITY_STEER_CAP", g_p.cap);
    if (g_p.late_frac > 1.0f)
        throw std::runtime_error("scale-opacity-steer: SS_SCALE_OPACITY_STEER_LATE_FRAC "
                                 "must be <= 1");
    if (g_p.cap < g_p.edge)
        throw std::runtime_error("scale-opacity-steer: SS_SCALE_OPACITY_STEER_CAP "
                                 "must be >= EDGE");
    std::fprintf(stderr,
                 "[scale-opacity-steer] configured: edge=%.3f late_frac=%.2f "
                 "grow=%.2f cap=%.3f\n",
                 g_p.edge, g_p.late_frac, g_p.grow, g_p.cap);
}

}  // namespace

bool scale_opacity_steer_enabled() {
    static const bool on = [] {
        if (!spirula::env_on("SCALE_OPACITY_STEER")) return false;
        configure();
        return true;
    }();
    return on;
}

void scale_opacity_steer_ramp(int step, int64_t cur, int64_t stop_step,
                              const float* means, const float* quats,
                              float* scales) {
    if (cur <= 0 || stop_step <= 0) return;
    if (step < (int64_t)(g_p.late_frac * (double)stop_step)) return;
    const float lg_max = std::log(1.0f + g_p.grow);
    int64_t rows = 0, in_vol = 0, fired = 0, over_cap = 0;
    std::vector<float> me_b, me_a;
    me_b.reserve((size_t)cur / 16 + 16);
    me_a.reserve(me_b.capacity());
    for (int64_t i = 0; i < cur; ++i) {
        ++rows;
        const float* m = means + (size_t)i * 3;
        if (!coverage_steer_in_seat_volume(m)) continue;
        ++in_vol;
        const float me = max_edge_of(m, quats + (size_t)i * 4,
                                     scales + (size_t)i * 3);
        if (!std::isfinite(me)) continue;
        if (me > g_p.cap) ++over_cap;
        if (!(me < g_p.edge)) continue;
        ++fired;
        // Bounded per-round growth, hard ceiling at cap; the parked
        // parameterization keeps sz invariant under a common log-space
        // shift, so the triangle grows uniformly (exact: edges x exp(lg)).
        const float lg = std::min(lg_max, std::log(g_p.cap / me));
        float* s = scales + (size_t)i * 3;
        s[0] += lg;
        s[1] += lg;
        s[2] += lg;
        me_b.push_back(me);
        me_a.push_back(me * std::exp(lg));
    }
    float med_b = 0.0f, med_a = 0.0f;
    if (!me_b.empty()) {
        const size_t mid = me_b.size() / 2;
        std::vector<float> sb = me_b, sa = me_a;
        std::nth_element(sb.begin(), sb.begin() + (std::ptrdiff_t)mid, sb.end());
        std::nth_element(sa.begin(), sa.begin() + (std::ptrdiff_t)mid, sa.end());
        med_b = sb[mid];
        med_a = sa[mid];
    }
    std::fprintf(stderr,
                 "[scale-opacity-steer] step=%d rows=%lld in_vol=%lld fired=%lld "
                 "me_p50=%.5f->%.5f over_cap=%.4f\n",
                 step, (long long)rows, (long long)in_vol, (long long)fired,
                 med_b, med_a,
                 in_vol > 0 ? (double)over_cap / (double)in_vol : 0.0);
}
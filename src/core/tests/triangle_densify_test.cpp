// Host-only unit test for TriangleDensify.h (TS-5b triangle densify math):
// quaternion/rotmat conversion, vertex derivation round-trip, midpoint
// subdivision, weighted sampling and the host-side unclamped screen radius.
// No GPU / backend calls. Auto-globbed into the host-side core test group;
// also builds standalone:
//   g++ -std=c++17 -O2 triangle_densify_test.cpp -o /tmp/tdt && /tmp/tdt
//
// Exit code 0 = all checks pass, 1 = a check failed.

#include "engine/TriangleDensify.h"
#include "shaders/aabb16.h"

#include <cmath>
#include <cstdio>
#include <random>
#include <vector>

static int g_fail = 0;
#define CHECK(cond, msg)                                                       \
    do {                                                                       \
        if (!(cond)) {                                                         \
            std::fprintf(stderr, "  FAIL: %s\n", msg);                         \
            g_fail++;                                                          \
        } else {                                                               \
            std::fprintf(stderr, "  ok:   %s\n", msg);                         \
        }                                                                      \
    } while (0)

static float _norm4(const float q[4]) {
    return std::sqrt(q[0] * q[0] + q[1] * q[1] + q[2] * q[2] + q[3] * q[3]);
}

static float _tri_area(const float v[3][3]) {
    const float e0[3] = { v[1][0] - v[0][0], v[1][1] - v[0][1], v[1][2] - v[0][2] };
    const float e1[3] = { v[2][0] - v[0][0], v[2][1] - v[0][1], v[2][2] - v[0][2] };
    const float cr[3] = { e0[1] * e1[2] - e0[2] * e1[1],
                          e0[2] * e1[0] - e0[0] * e1[2],
                          e0[0] * e1[1] - e0[1] * e1[0] };
    return 0.5f * std::sqrt(cr[0] * cr[0] + cr[1] * cr[1] + cr[2] * cr[2]);
}

// ---------------------------------------------------------------------------
// Quaternion <-> rotation-matrix: round-trip, the 180 deg-about-z defect the
// reference's trace-only branch drops, and the identity.
// ---------------------------------------------------------------------------
static void test_quat_rotmat() {
    std::fprintf(stderr, "[quat-rotmat]\n");
    std::mt19937 rng(7);
    std::uniform_real_distribution<float> u01(-1.0f, 1.0f);
    float worst = 0.0f;
    for (int t = 0; t < 256; ++t) {
        float q[4];
        do {
            q[0] = u01(rng); q[1] = u01(rng); q[2] = u01(rng); q[3] = u01(rng);
        } while (_norm4(q) < 1e-3f);
        const float qn = _norm4(q);
        for (int i = 0; i < 4; ++i) q[i] /= qn;
        float m[3][3], q2[4];
        triangle_densify::quat_to_rotmat(q, m);
        triangle_densify::rotmat_to_quat(m, q2);
        const float dot = q[0] * q2[0] + q[1] * q2[1] + q[2] * q2[2] + q[3] * q2[3];
        const float sg = dot >= 0.0f ? 1.0f : -1.0f;
        worst = std::max(worst, std::fabs(q2[0] * sg - q[0]) + std::fabs(q2[1] * sg - q[1]) +
                         std::fabs(q2[2] * sg - q[2]) + std::fabs(q2[3] * sg - q[3]));
    }
    CHECK(worst < 1e-4f, "256 random quats round-trip through rotmat (up to sign)");

    // A 180 deg rotation about z is diag(-1,-1,1): the reference yields the
    // zero quaternion here (tr = -1, qw ~ 0 falls into the x-branch).
    const float mz[3][3] = { { -1.0f, 0.0f, 0.0f }, { 0.0f, -1.0f, 0.0f },
                             { 0.0f, 0.0f, 1.0f } };
    float q[4];
    triangle_densify::rotmat_to_quat(mz, q);
    CHECK(_norm4(q) > 0.9f && std::fabs(std::fabs(q[3]) - 1.0f) < 1e-4f,
          "180 deg about z yields a unit quaternion (reference defect fixed)");

    const float id[3][3] = { { 1.0f, 0.0f, 0.0f }, { 0.0f, 1.0f, 0.0f },
                             { 0.0f, 0.0f, 1.0f } };
    triangle_densify::rotmat_to_quat(id, q);
    CHECK(std::fabs(q[0] - 1.0f) < 1e-5f && std::fabs(q[1]) < 1e-5f &&
          std::fabs(q[2]) < 1e-5f && std::fabs(q[3]) < 1e-5f,
          "identity rotmat yields (1,0,0,0)");
}

// ---------------------------------------------------------------------------
// Vertex derivation: the parked-form forward map and its inverse must be
// mutually consistent (the frame is canonical, so the round-trip is exact).
// ---------------------------------------------------------------------------
static void test_verts_row_roundtrip() {
    std::fprintf(stderr, "[verts-row]\n");
    std::mt19937 rng(11);
    std::uniform_real_distribution<float> u01(-1.0f, 1.0f);
    float worst = 0.0f;
    int ok_count = 0, total = 0;
    for (int t = 0; t < 256; ++t) {
        float mean[3] = { u01(rng), u01(rng), u01(rng) };
        float quat[4];
        do {
            quat[0] = u01(rng); quat[1] = u01(rng); quat[2] = u01(rng);
            quat[3] = u01(rng);
        } while (_norm4(quat) < 1e-3f);
        float scale[3] = { 2.0f * u01(rng), 2.0f * u01(rng), 2.0f * u01(rng) };
        float verts[3][3], verts2[3][3];
        triangle_densify::verts_from_row(mean, quat, scale, verts);
        float mean2[3], quat2[4], scale2[3];
        ++total;
        if (!triangle_densify::row_from_verts(verts, mean2, quat2, scale2)) continue;
        ++ok_count;
        triangle_densify::verts_from_row(mean2, quat2, scale2, verts2);
        for (int i = 0; i < 3; ++i)
            for (int j = 0; j < 3; ++j)
                worst = std::max(worst, std::fabs(verts2[i][j] - verts[i][j]));
    }
    CHECK(ok_count == total, "every parked-form row inverts (never degenerate)");
    CHECK(worst < 1e-4f, "verts survive the row -> verts -> row round-trip");
}

// ---------------------------------------------------------------------------
// Midpoint subdivision: medial + three corner children, exact vertices,
// quarter areas, and each child inverts.
// ---------------------------------------------------------------------------
static void test_split4() {
    std::fprintf(stderr, "[split4]\n");
    const float verts[3][3] = { { 0.0f, 0.0f, 0.0f }, { 4.0f, 0.0f, 0.0f },
                                { 0.0f, 6.0f, 0.0f } };
    float medial[3][3], corners[3][3][3];
    triangle_densify::split4(verts, medial, corners);
    const float parent_area = _tri_area(verts);
    CHECK(std::fabs(parent_area - 12.0f) < 1e-5f, "parent area 12");

    // Exact midpoints: a1 = (b+c)/2, b1 = (a+c)/2, c1 = (a+b)/2.
    const bool midpoints =
        std::fabs(medial[0][0] - 2.0f) < 1e-6f && std::fabs(medial[0][1] - 3.0f) < 1e-6f &&
        std::fabs(medial[1][0] - 0.0f) < 1e-6f && std::fabs(medial[1][1] - 3.0f) < 1e-6f &&
        std::fabs(medial[2][0] - 2.0f) < 1e-6f && std::fabs(medial[2][1] - 0.0f) < 1e-6f;
    CHECK(midpoints, "medial triangle holds the three edge midpoints");

    // corners[0] = [a, b1, c1], corners[1] = [a1, b, c1], corners[2] = [a1, b1, c].
    const bool corner_verts =
        std::fabs(corners[0][0][0]) < 1e-6f && std::fabs(corners[0][1][1] - 3.0f) < 1e-6f &&
        std::fabs(corners[0][2][0] - 2.0f) < 1e-6f &&
        std::fabs(corners[1][0][0] - 2.0f) < 1e-6f && std::fabs(corners[1][1][0] - 4.0f) < 1e-6f &&
        std::fabs(corners[2][1][1] - 3.0f) < 1e-6f && std::fabs(corners[2][2][1] - 6.0f) < 1e-6f;
    CHECK(corner_verts, "corner children hold the expected vertex triples");

    bool quarter = true;
    float mean[3], quat[4], scale[3];
    for (int b = 0; b < 3; ++b) {
        quarter = quarter && std::fabs(_tri_area(corners[b]) - parent_area / 4.0f) < 1e-4f;
        quarter = quarter && triangle_densify::row_from_verts(corners[b], mean, quat, scale);
    }
    quarter = quarter && std::fabs(_tri_area(medial) - parent_area / 4.0f) < 1e-4f;
    quarter = quarter && triangle_densify::row_from_verts(medial, mean, quat, scale);
    CHECK(quarter, "all four children have quarter area and invert");
}

// ---------------------------------------------------------------------------
// Weighted sampling: determinism, zero/NaN weight handling, uniform fallback.
// ---------------------------------------------------------------------------
static void test_sampling() {
    std::fprintf(stderr, "[sampling]\n");
    const float probs[4] = { 0.1f, 0.7f, 0.0f, 0.2f };
    std::mt19937 r1(5), r2(5);
    std::vector<int64_t> o1(64), o2(64);
    triangle_densify::sample_multinomial(probs, 4, 64, r1, o1.data());
    triangle_densify::sample_multinomial(probs, 4, 64, r2, o2.data());
    bool same = true;
    for (int i = 0; i < 64; ++i) same = same && o1[(size_t)i] == o2[(size_t)i];
    CHECK(same, "same seed -> identical draws");

    int c1 = 0, c2bad = 0;
    for (int i = 0; i < 64; ++i) {
        c1 += (o1[(size_t)i] == 1) ? 1 : 0;
        c2bad += (o1[(size_t)i] == 2) ? 1 : 0;
    }
    CHECK(c2bad == 0, "zero-probability index never drawn");
    CHECK(c1 > 25 && c1 < 60, "p=0.7 index dominates the draws");

    const float zero[3] = { 0.0f, 0.0f, 0.0f };
    std::mt19937 r3(9);
    std::vector<int64_t> o3(32);
    triangle_densify::sample_multinomial(zero, 3, 32, r3, o3.data());
    bool inrange = true;
    for (int i = 0; i < 32; ++i)
        inrange = inrange && o3[(size_t)i] >= 0 && o3[(size_t)i] < 3;
    CHECK(inrange, "all-zero CDF falls back to uniform in range");

    const float nan_p[3] = { NAN, 1.0f, 0.0f };
    std::mt19937 r4(3);
    std::vector<int64_t> o4(32);
    triangle_densify::sample_multinomial(nan_p, 3, 32, r4, o4.data());
    bool only_one = true;
    for (int i = 0; i < 32; ++i) only_one = only_one && o4[(size_t)i] == 1;
    CHECK(only_one, "NaN weight clamps to zero (only index 1 drawn)");
}

// ---------------------------------------------------------------------------
// Degenerate children: the inverse must report failure instead of NaN.
// ---------------------------------------------------------------------------
static void test_degenerate() {
    std::fprintf(stderr, "[degenerate]\n");
    const float collinear[3][3] = { { 0.0f, 0.0f, 0.0f }, { 1.0f, 0.0f, 0.0f },
                                    { 2.0f, 0.0f, 0.0f } };
    float mean[3], quat[4], scale[3];
    CHECK(!triangle_densify::row_from_verts(collinear, mean, quat, scale),
          "collinear child rejected (no NaN)");
    const float dup[3][3] = { { 0.0f, 0.0f, 0.0f }, { 0.0f, 0.0f, 0.0f },
                              { 1.0f, 1.0f, 0.0f } };
    CHECK(!triangle_densify::row_from_verts(dup, mean, quat, scale),
          "duplicate-vertex child rejected");
}

// QUAL-5 C1: screen-radius + clip-log math and the aabb16 host decode.
static void test_screen_clip() {
    using triangle_densify::tri_screen_clip_log;
    using triangle_densify::tri_screen_radius;
    // Reference formula: half the largest normalized extent.
    CHECK(std::fabs(tri_screen_radius(100.0f, 60.0f, 500.0f, 500.0f, 1920.0f,
                                      1080.0f) - 0.1f) < 1e-6f,
          "radius: 100px over 500fx -> 0.1");
    // min(focal, image) divisor: fx past the width clamps to the width.
    CHECK(std::fabs(tri_screen_radius(960.0f, 0.0f, 2000.0f, 2000.0f, 1920.0f,
                                      1080.0f) - 0.25f) < 1e-6f,
          "radius: divisor clamps focal to image extent");
    // Oversize log: the ratio clips to [1, hardness].
    CHECK(std::fabs(tri_screen_clip_log(0.6f, 0.3f, 1.1f) - std::log(1.1f)) < 1e-6f,
          "clip log: hardness caps the ratio");
    CHECK(std::fabs(tri_screen_clip_log(0.45f, 0.3f, 2.0f) - std::log(1.5f)) < 1e-6f,
          "clip log: raw ratio under hardness passes through");
    CHECK(tri_screen_clip_log(0.3f, 0.3f, 1.1f) == 0.0f &&
              tri_screen_clip_log(0.1f, 0.3f, 1.1f) == 0.0f &&
              tri_screen_clip_log(9.0f, 0.0f, 1.1f) == 0.0f,
          "clip log: at-limit, within-limit and knob-off all zero");
    // aabb16 host round-trip: quantize 100x60 px at 1920x1080, decode.
    const float sx = SS_AABB16_SCALE(1920.0f), sy = SS_AABB16_SCALE(1080.0f);
    const uint32_t x0 = (uint32_t)(100.0f * sx), x1 = (uint32_t)(200.0f * sx);
    const uint32_t y0 = (uint32_t)(300.0f * sy), y1 = (uint32_t)(360.0f * sy);
    const uint32_t ax = SS_AABB16_PACK(x0, x1), ay = SS_AABB16_PACK(y0, y1);
    const float ix = SS_AABB16_INV(1920.0f), iy = SS_AABB16_INV(1080.0f);
    const float dx = ((float)SS_AABB16_HI(ax) - (float)SS_AABB16_LO(ax)) * ix;
    const float dy = ((float)SS_AABB16_HI(ay) - (float)SS_AABB16_LO(ay)) * iy;
    CHECK(std::fabs(dx - 100.0f) < 1.0f && std::fabs(dy - 60.0f) < 1.0f,
          "aabb16: host decode round-trips pixel extents");
    CHECK(std::fabs(tri_screen_radius(dx, dy, 500.0f, 500.0f, 1920.0f,
                                      1080.0f) - 0.1f) < 0.002f,
          "aabb16: decoded extents feed the radius formula");
    CHECK(triangle_densify::tri_mb_prune(0.004f, 0.005f) &&
              !triangle_densify::tri_mb_prune(0.006f, 0.005f) &&
              !triangle_densify::tri_mb_prune(std::nanf(""), 0.005f),
          "mb prune: below marks, NaN never marks");
}

// ---------------------------------------------------------------------------
// QUAL-7 P2: the host mirror of the shader's pre-clamp screen radius --
// exact values, the off-screen reach the clamped decode hides, and the
// cull/gate rejections (near plane, fully off-screen, degenerate span).
// ---------------------------------------------------------------------------
static void test_screen_radius_unclamped() {
    using triangle_densify::tri_screen_radius_unclamped;
    std::fprintf(stderr, "[unclamped-radius]\n");
    // Identity world->camera, fx=fy=1000, cx=640, cy=360 at 1280x720:
    // at z=2, u = 500x + 640 and v = 500y + 360.
    const float vm_id[16] = { 1, 0, 0, 0,  0, 1, 0, 0,  0, 0, 1, 0,  0, 0, 0, 1 };
    const float mean[3] = { 0.0f, 0.0f, 2.0f };
    const float verts[3][3] = { { 0.002f, 0.0f, 2.0f },
                                { -0.002f, 0.001f, 2.0f },
                                { -0.002f, -0.001f, 2.0f } };
    float r = 0.0f;
    // hardness.y = 1 zeroes the shader's offset term: u spans [639, 641],
    // v [359.5, 360.5] -> 0.5 * max(2/1000, 1/720) = 0.001.
    CHECK(tri_screen_radius_unclamped(mean, verts, vm_id, 1000.0f, 1000.0f,
                                      640.0f, 360.0f, 1.0f, 1280.0f, 720.0f,
                                      &r) && std::fabs(r - 0.001f) < 1e-6f,
          "identity camera: exact unclamped radius");
    // hardness.y = 0 expands every side by dmax ~= 0.3904 px (det 2 over the
    // edge-length sum): dx 2.7808, dy 1.7808 -> radius ~= 0.0013904.
    CHECK(tri_screen_radius_unclamped(mean, verts, vm_id, 1000.0f, 1000.0f,
                                      640.0f, 360.0f, 0.0f, 1280.0f, 720.0f,
                                      &r) && std::fabs(r - 0.00139039f) < 2e-6f,
          "hardness 0 widens the box by dmax");
    // The P2 regression case: one vertex off the left edge. The clamped
    // decode sees 2 px of u; the unclamped extent is 3 px -> 0.0015.
    const float mean_off[3] = { -1.278f, 0.0f, 2.0f };
    const float verts_off[3][3] = { { -1.282f, 0.0f, 2.0f },
                                    { -1.276f, 0.001f, 2.0f },
                                    { -1.276f, -0.001f, 2.0f } };
    CHECK(tri_screen_radius_unclamped(mean_off, verts_off, vm_id, 1000.0f,
                                      1000.0f, 640.0f, 360.0f, 1.0f, 1280.0f,
                                      720.0f, &r) &&
              std::fabs(r - 0.0015f) < 1e-6f,
          "off-screen reach counts unclamped (3 px, not the clamped 2)");
    // A 90 deg z-rotation consumes the vm rows: pC = (-y, x, z) maps the
    // same triangle to u span 1, v span 2 -> 0.5 * (2/720).
    const float vm_rot[16] = { 0, -1, 0, 0,  1, 0, 0, 0,  0, 0, 1, 0,  0, 0, 0, 1 };
    CHECK(tri_screen_radius_unclamped(mean, verts, vm_rot, 1000.0f, 1000.0f,
                                      640.0f, 360.0f, 1.0f, 1280.0f, 720.0f,
                                      &r) && std::fabs(r - 0.00138889f) < 2e-6f,
          "rotated viewmat: rows consumed in order");
    // Culls: a vertex behind the near plane, a triangle fully off-screen,
    // and a clamped span at or below the 1e-3 px degenerate floor.
    const float verts_behind[3][3] = { { 0.002f, 0.0f, 2.0f },
                                       { -0.002f, 0.001f, 2.0f },
                                       { -0.002f, -0.001f, -1.0f } };
    CHECK(!tri_screen_radius_unclamped(mean, verts_behind, vm_id, 1000.0f,
                                       1000.0f, 640.0f, 360.0f, 1.0f, 1280.0f,
                                       720.0f, &r),
          "vertex behind the near plane rejects");
    const float mean_out[3] = { -1.399f, 0.0f, 2.0f };
    const float verts_out[3][3] = { { -1.4f, 0.0f, 2.0f },
                                    { -1.398f, 0.001f, 2.0f },
                                    { -1.398f, -0.001f, 2.0f } };
    CHECK(!tri_screen_radius_unclamped(mean_out, verts_out, vm_id, 1000.0f,
                                       1000.0f, 640.0f, 360.0f, 1.0f, 1280.0f,
                                       720.0f, &r),
          "fully off-screen rejects");
    const float verts_tiny[3][3] = { { 0.0f, 0.0f, 2.0f },
                                     { 1e-6f, 0.0f, 2.0f },
                                     { 0.0f, 1e-6f, 2.0f } };
    CHECK(!tri_screen_radius_unclamped(mean, verts_tiny, vm_id, 1000.0f,
                                       1000.0f, 640.0f, 360.0f, 1.0f, 1280.0f,
                                       720.0f, &r),
          "sub-1e-3px clamped span rejects");
}

int main() {
    test_quat_rotmat();
    test_verts_row_roundtrip();
    test_split4();
    test_sampling();
    test_degenerate();
    test_screen_clip();
    test_screen_radius_unclamped();
    if (g_fail == 0) {
        std::fprintf(stderr, "triangle_densify_test: all checks passed\n");
        return 0;
    }
    std::fprintf(stderr, "triangle_densify_test: %d check(s) FAILED\n", g_fail);
    return 1;
}
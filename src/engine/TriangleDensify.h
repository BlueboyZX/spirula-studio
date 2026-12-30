#pragma once
// TS-5b triangle densify host math: quaternion/rotation-matrix conversion,
// triangle vertex derivation (forward + inverse), midpoint subdivision and
// weighted sampling. Header-only; shared by EngineDensify.cpp + its fixture.

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <random>
#include <vector>

namespace triangle_densify {

// w-first quaternion (q[0] = w) -> row-major 3x3, matching
// projection_utils.slang's normalized_quat_to_rotmat and pyutils.py:96.
inline void quat_to_rotmat(const float q[4], float m[3][3]) {
    const float w = q[0], x = q[1], y = q[2], z = q[3];
    m[0][0] = 1.0f - 2.0f * (y * y + z * z);
    m[0][1] = 2.0f * (x * y - w * z);
    m[0][2] = 2.0f * (x * z + w * y);
    m[1][0] = 2.0f * (x * y + w * z);
    m[1][1] = 1.0f - 2.0f * (x * x + z * z);
    m[1][2] = 2.0f * (y * z - w * x);
    m[2][0] = 2.0f * (x * z - w * y);
    m[2][1] = 2.0f * (y * z + w * x);
    m[2][2] = 1.0f - 2.0f * (x * x + y * y);
}

// 3x3 -> w-first quaternion, Shepperd's largest-component branch. The
// reference (pyutils.py:115) branches on the trace only, so a 180 deg
// rotation about z yields (0,0,0,0); the extra branches fix that.
inline void rotmat_to_quat(const float m[3][3], float q[4]) {
    const float tr = m[0][0] + m[1][1] + m[2][2];
    float s, qw, qx, qy, qz;
    if (tr > m[0][0] && tr > m[1][1] && tr > m[2][2]) {
        s = 2.0f * std::sqrt(std::fmax(tr + 1.0f, 0.0f));
        qw = 0.25f * s;
        qx = (m[2][1] - m[1][2]) / s;
        qy = (m[0][2] - m[2][0]) / s;
        qz = (m[1][0] - m[0][1]) / s;
    } else if (m[0][0] > m[1][1] && m[0][0] > m[2][2]) {
        s = 2.0f * std::sqrt(std::fmax(1.0f + m[0][0] - m[1][1] - m[2][2], 0.0f));
        qw = (m[2][1] - m[1][2]) / s;
        qx = 0.25f * s;
        qy = (m[0][1] + m[1][0]) / s;
        qz = (m[0][2] + m[2][0]) / s;
    } else if (m[1][1] > m[2][2]) {
        s = 2.0f * std::sqrt(std::fmax(1.0f + m[1][1] - m[0][0] - m[2][2], 0.0f));
        qw = (m[0][2] - m[2][0]) / s;
        qx = (m[0][1] + m[1][0]) / s;
        qy = 0.25f * s;
        qz = (m[1][2] + m[2][1]) / s;
    } else {
        s = 2.0f * std::sqrt(std::fmax(1.0f + m[2][2] - m[0][0] - m[1][1], 0.0f));
        qw = (m[1][0] - m[0][1]) / s;
        qx = (m[0][2] + m[2][0]) / s;
        qy = (m[1][2] + m[2][1]) / s;
        qz = 0.25f * s;
    }
    // Renormalize; a degenerate input falls through to the +w identity.
    const float n = std::sqrt(qw * qw + qx * qx + qy * qy + qz * qz);
    if (n > 0.0f && std::isfinite(n)) { qw /= n; qx /= n; qy /= n; qz /= n; }
    else                              { qw = 1.0f; qx = qy = qz = 0.0f; }
    q[0] = qw; q[1] = qx; q[2] = qy; q[3] = qz;
}

// Forward vertex derivation: world = mean + R * local with the parked-scale
// parameterization (pyutils.py:138 = primitive_opaque_triangle.slang:29).
inline void verts_from_row(const float mean[3], const float quat[4],
                           const float scale[3], float verts[3][3]) {
    float qn[4] = { quat[0], quat[1], quat[2], quat[3] };
    const float ql = std::sqrt(qn[0] * qn[0] + qn[1] * qn[1] +
                               qn[2] * qn[2] + qn[3] * qn[3]);
    if (ql > 0.0f) { qn[0] /= ql; qn[1] /= ql; qn[2] /= ql; qn[3] /= ql; }
    float m[3][3];
    quat_to_rotmat(qn, m);
    const float sx = std::exp(scale[0]), sy = std::exp(scale[1]);
    const float sz = scale[2] - 0.5f * (scale[0] + scale[1]);
    const float lv[3][3] = {
        { sx, 0.0f, 0.0f },
        { sx * (-0.5f + sz), sy, 0.0f },
        { sx * (-0.5f - sz), -sy, 0.0f },
    };
    for (int i = 0; i < 3; ++i)
        for (int j = 0; j < 3; ++j)
            verts[i][j] = mean[j] + m[j][0] * lv[i][0] +
                          m[j][1] * lv[i][1] + m[j][2] * lv[i][2];
}

// Inverse: child vertices -> (mean, quat, scale) in the parked
// parameterization (pyutils.py:242). False on a degenerate child -- the
// caller inherits the parent row; the reference would emit NaN here.
inline bool row_from_verts(const float verts[3][3], float mean[3],
                           float quat[4], float scale[3]) {
    for (int j = 0; j < 3; ++j)
        mean[j] = (verts[0][j] + verts[1][j] + verts[2][j]) / 3.0f;
    float c[3][3];
    for (int i = 0; i < 3; ++i)
        for (int j = 0; j < 3; ++j)
            c[i][j] = verts[i][j] - mean[j];
    const float e0[3] = { c[1][0] - c[0][0], c[1][1] - c[0][1], c[1][2] - c[0][2] };
    const float e1[3] = { c[2][0] - c[0][0], c[2][1] - c[0][1], c[2][2] - c[0][2] };
    float n[3] = { e0[1] * e1[2] - e0[2] * e1[1],
                   e0[2] * e1[0] - e0[0] * e1[2],
                   e0[0] * e1[1] - e0[1] * e1[0] };
    const float nl = std::sqrt(n[0] * n[0] + n[1] * n[1] + n[2] * n[2]);
    const float cl = std::sqrt(c[0][0] * c[0][0] + c[0][1] * c[0][1] +
                               c[0][2] * c[0][2]);
    if (nl < 1e-12f || cl < 1e-12f) return false;
    n[0] /= nl; n[1] /= nl; n[2] /= nl;
    const float xdir[3] = { c[0][0] / cl, c[0][1] / cl, c[0][2] / cl };
    float ydir[3] = { n[1] * xdir[2] - n[2] * xdir[1],
                      n[2] * xdir[0] - n[0] * xdir[2],
                      n[0] * xdir[1] - n[1] * xdir[0] };
    const float yl = std::sqrt(ydir[0] * ydir[0] + ydir[1] * ydir[1] +
                               ydir[2] * ydir[2]);
    if (yl < 1e-12f) return false;
    ydir[0] /= yl; ydir[1] /= yl; ydir[2] /= yl;
    const float zdir[3] = { xdir[1] * ydir[2] - xdir[2] * ydir[1],
                            xdir[2] * ydir[0] - xdir[0] * ydir[2],
                            xdir[0] * ydir[1] - xdir[1] * ydir[0] };
    // M's columns are the frame axes; the quaternion comes from that matrix.
    const float m[3][3] = {
        { xdir[0], ydir[0], zdir[0] },
        { xdir[1], ydir[1], zdir[1] },
        { xdir[2], ydir[2], zdir[2] },
    };
    rotmat_to_quat(m, quat);
    // Local coordinates: v[i][k] = dot(c[i], axis_k). The frame matrix's
    // columns are the axes, so this is m^T * c, not m * c.
    const float v0[3] = { c[0][0] * xdir[0] + c[0][1] * xdir[1] + c[0][2] * xdir[2],
                          c[0][0] * ydir[0] + c[0][1] * ydir[1] + c[0][2] * ydir[2],
                          c[0][0] * zdir[0] + c[0][1] * zdir[1] + c[0][2] * zdir[2] };
    const float v1[3] = { c[1][0] * xdir[0] + c[1][1] * xdir[1] + c[1][2] * xdir[2],
                          c[1][0] * ydir[0] + c[1][1] * ydir[1] + c[1][2] * ydir[2],
                          c[1][0] * zdir[0] + c[1][1] * zdir[1] + c[1][2] * zdir[2] };
    const float v2[3] = { c[2][0] * xdir[0] + c[2][1] * xdir[1] + c[2][2] * xdir[2],
                          c[2][0] * ydir[0] + c[2][1] * ydir[1] + c[2][2] * ydir[2],
                          c[2][0] * zdir[0] + c[2][1] * zdir[1] + c[2][2] * zdir[2] };
    const float sx = v0[0];
    const float sy = 0.5f * (v1[1] - v2[1]);
    if (!(sx > 1e-9f) || !(sy > 1e-9f)) return false;
    const float sz = 0.5f * ((v1[0] - v2[0]) / (sx + 1e-9f));
    scale[0] = std::log(sx);
    scale[1] = std::log(sy);
    scale[2] = sz + 0.5f * (scale[0] + scale[1]);
    return true;
}

// Midpoint subdivision 1 -> 4 (pyutils.py:225): the medial triangle stays
// with the parent; corners[0..2] are the three corner children (tri1/tri2/
// tri3 -- the reference stacks them in this block order over dead slots).
inline void split4(const float verts[3][3], float medial[3][3],
                   float corners[3][3][3]) {
    const float* a = verts[0];
    const float* b = verts[1];
    const float* c = verts[2];
    float a1[3], b1[3], c1[3];
    for (int j = 0; j < 3; ++j) {
        a1[j] = 0.5f * (b[j] + c[j]);
        b1[j] = 0.5f * (a[j] + c[j]);
        c1[j] = 0.5f * (a[j] + b[j]);
    }
    for (int j = 0; j < 3; ++j) {
        medial[0][j]     = a1[j];
        medial[1][j]     = b1[j];
        medial[2][j]     = c1[j];
        corners[0][0][j] = a[j];
        corners[0][1][j] = b1[j];
        corners[0][2][j] = c1[j];
        corners[1][0][j] = a1[j];
        corners[1][1][j] = b[j];
        corners[1][2][j] = c1[j];
        corners[2][0][j] = a1[j];
        corners[2][1][j] = b1[j];
        corners[2][2][j] = c[j];
    }
}

// Weighted sampling with replacement (the torch.multinomial analogue): one
// CDF build, `count` uniform draws. Non-finite weights clamp to 0 (the
// reference's nan_to_num); an all-zero CDF falls back to uniform.
inline void sample_multinomial(const float* probs, int64_t n, int64_t count,
                               std::mt19937& rng, int64_t* out) {
    if (n <= 0 || count <= 0) return;
    std::vector<double> cdf((size_t)n);
    double acc = 0.0;
    for (int64_t i = 0; i < n; ++i) {
        const double p = std::isfinite(probs[i]) ? std::max(probs[i], 0.0f) : 0.0;
        acc += p;
        cdf[(size_t)i] = acc;
    }
    std::uniform_real_distribution<float> u01(0.0f, 1.0f);
    for (int64_t k = 0; k < count; ++k) {
        const float u = u01(rng);
        if (acc <= 0.0) {
            out[k] = (int64_t)((double)u * (double)n) % n;
            continue;
        }
        const double target = (double)u * acc;
        int64_t idx = (int64_t)(std::lower_bound(cdf.begin(), cdf.end(), target) -
                                cdf.begin());
        out[k] = idx < n ? idx : n - 1;
    }
}

// QUAL-5 C1: the reference's normalized screen radius for one splat
// (IntersectTile.cu:240-244): half the largest axis extent, each axis
// divided by min(focal_px, image_px). Pixels in, normalized out.
inline float tri_screen_radius(float dx_px, float dy_px, float fx, float fy,
                               float w_px, float h_px) {
    return 0.5f * std::max(dx_px / std::min(fx, w_px),
                           dy_px / std::min(fy, h_px));
}

// QUAL-7 P2 (TS-C1-CLAMP): host-side mirror of the triangle fwd shader's
// pre-clamp path -- the reference clips on UNCLAMPED extents
// (eval3d.slang:95-110 -> IntersectTile.cu:240-244). PINHOLE + DistNone only.
inline bool tri_screen_radius_unclamped(
    const float mean[3], const float verts[3][3], const float vm[16],
    float fx, float fy, float cx, float cy, float hardness_y,
    float w_px, float h_px, float* radius_out) {
    // posW2C (projection_utils.slang:96): pC = R * pW + t, rows of vm.
    float pc[4][3];
    const float* src[4] = { mean, verts[0], verts[1], verts[2] };
    for (int k = 0; k < 4; ++k) {
        const float* p = src[k];
        pc[k][0] = vm[0] * p[0] + vm[1] * p[1] + vm[2] * p[2] + vm[3];
        pc[k][1] = vm[4] * p[0] + vm[5] * p[1] + vm[6] * p[2] + vm[7];
        pc[k][2] = vm[8] * p[0] + vm[9] * p[1] + vm[10] * p[2] + vm[11];
    }
    // Near/far cull on centroid + all vertices (primitive_opaque_triangle.slang:
    // 20-21, PINHOLE branch): camera-space z within [0, 1e30].
    const float kTriNear = 0.0f;
    const float kTriFar = 1e30f;
    for (int k = 0; k < 4; ++k)
        if (!(pc[k][2] >= kTriNear && pc[k][2] <= kTriFar)) return false;
    // persp_proj<DistNone>: uv = (fx*x/z + cx, fy*y/z + cy); the distortion
    // validity check is the identity. z == 0 passes the shader's check and
    // divides by zero there too -- the non-finite guard catches those rows.
    float uv[3][2];
    for (int k = 0; k < 3; ++k) {
        const float z = pc[k + 1][2];
        uv[k][0] = fx * (pc[k + 1][0] / z) + cx;
        uv[k][1] = fy * (pc[k + 1][1] / z) + cy;
    }
    // Hardness offset + tight bbox (projection_fwd_triangle.slang:179-187),
    // det/lengths in the shader's order.
    const float e0[2] = { uv[1][0] - uv[0][0], uv[1][1] - uv[0][1] };
    const float e1[2] = { uv[2][0] - uv[1][0], uv[2][1] - uv[1][1] };
    const float e2[2] = { uv[0][0] - uv[2][0], uv[0][1] - uv[2][1] };
    const float l0 = std::sqrt(e0[0] * e0[0] + e0[1] * e0[1]);
    const float l1 = std::sqrt(e1[0] * e1[0] + e1[1] * e1[1]);
    const float l2 = std::sqrt(e2[0] * e2[0] + e2[1] * e2[1]);
    const float det = e0[0] * e1[1] - e0[1] * e1[0];
    const float dmax = std::fabs(det) / (l0 + l1 + l2);
    const float offset =
        (1.0f / (1.0f - std::exp2(-1.0f / (1.0f - hardness_y))) - 1.0f) * dmax;
    const float xmax =
        std::fmax(std::fmax(uv[0][0], uv[1][0]), uv[2][0]) + offset;
    const float xmin =
        std::fmin(std::fmin(uv[0][0], uv[1][0]), uv[2][0]) - offset;
    const float ymax =
        std::fmax(std::fmax(uv[0][1], uv[1][1]), uv[2][1]) + offset;
    const float ymin =
        std::fmin(std::fmin(uv[0][1], uv[1][1]), uv[2][1]) - offset;
    // In-image gate verbatim, including the y-span-vs-width quirk
    // (projection_fwd_triangle.slang:188-193); the last clause tests mean z.
    if (xmax <= 0.0f || xmin >= w_px || ymax <= 0.0f || ymin >= h_px)
        return false;
    if (pc[0][2] <= 0.0f &&
        ((xmin <= 0.0f && xmax >= w_px) || (ymin <= 0.0f && ymax >= w_px)))
        return false;
    // Degenerate-span cull on the CLAMPED box (:218-224) -- the row set the
    // packed path would have written; a rejection here means the device saw
    // no valid box, so the caller keeps the clamped (zero) radius.
    const float cx0 = std::clamp(xmin, 0.0f, w_px);
    const float cx1 = std::clamp(xmax, 0.0f, w_px);
    const float cy0 = std::clamp(ymin, 0.0f, h_px);
    const float cy1 = std::clamp(ymax, 0.0f, h_px);
    if (!(cx1 - cx0 > 1e-3f) || !(cy1 - cy0 > 1e-3f)) return false;
    // UNCLAMPED extents -> the reference's radius input (IntersectTile.cu:240-244).
    const float r = tri_screen_radius(xmax - xmin, ymax - ymin, fx, fy, w_px, h_px);
    if (!std::isfinite(r)) return false;
    *radius_out = r;
    return true;
}

// QUAL-5 C1: the oversize log factor (opaque.py:129-131): log of the
// radius ratio clipped to [1, hardness]; zero within the limit or when
// the knob is off (limit <= 0 disables the clip entirely).
inline float tri_screen_clip_log(float radius, float limit, float hardness) {
    if (!(limit > 0.0f) || !(radius > limit)) return 0.0f;
    const float o = std::min(std::max(radius / limit, 1.0f),
                             std::max(hardness, 1.0f));
    return std::log(o);
}

// QUAL-5 C2: the epoch prune comparison (opaque.py:338): peak vis under
// the threshold marks the row. NaN compares false, as in the reference.
inline bool tri_mb_prune(float peak_vis, float threshold) {
    return peak_vis < threshold;
}

}  // namespace triangle_densify
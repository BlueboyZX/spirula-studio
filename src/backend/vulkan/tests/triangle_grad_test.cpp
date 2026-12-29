// The opaque triangle fragment evaluation and its shipped backward VJP
// wrappers (shaders/primitive_opaque_triangle.slang) on the Vulkan backend
// against a host model: forward values in double, the device VJPs against
// the model's exact (dual-number) gradients and central differences,
// reported per parameter group. Self-checking.
//
//   ./triangle_grad_test

#include "backend/api/BackendRuntime.h"
#include "backend/vulkan/VulkanPipelines.h"
#include "core/SourcePath.h"

#include <algorithm>
#include <array>
#include <cfloat>
#include <cmath>
#include <cstdio>
#include <random>
#include <vector>

namespace {

int g_failures = 0;

#define CHECK(cond)                                                       \
    do {                                                                  \
        if (!(cond)) {                                                    \
            std::printf("FAIL %s:%d: %s\n", SS_FILE, __LINE__, #cond);    \
            g_failures++;                                                 \
        }                                                                 \
    } while (0)

// Must match triangle_test.slang.
constexpr int kStride = 48;
constexpr int kNumParams = 21;  // mean 3, quat 4, scale 3, hardness 2, dc 3, ch 6
constexpr int kInVAlpha = 27, kInVColor = 28, kInVDepth = 31, kInVNormal = 32;
constexpr int kOutGrad = 8;  // the parameter gradients, in input order from here

// Branch bits: a perturbation flipping any of them skips the case's FD check.
constexpr int kBrMiss = 1, kBrOpacNeg = 2, kBrRgb0 = 4, kBrRgb1 = 8,
               kBrRgb2 = 16, kBrCap = 32, kBrHardClamp = 64, kBrFlip = 128,
               kBrMinUV = 256, kBrMinEdge = 512, kBrQuatNorm = 1024,
               kBrPlaneNorm = 2048;

// Forward-mode dual number: exact gradients of the host model with no step
// size, and in float, the error fp32 arithmetic alone makes.
template <typename R>
struct Dual {
    R v = 0;
    R g[kNumParams] = {};
    Dual() = default;
    Dual(double c) : v((R)c) {}
};
template <typename R>
Dual<R> var(double x, int k) { Dual<R> d(x); d.g[k] = 1; return d; }

#define SS_DUAL_BINOP(OP, DV, DG)                                             \
    template <typename R> Dual<R> operator OP(Dual<R> a, Dual<R> b) {         \
        Dual<R> r; r.v = DV;                                                  \
        for (int k = 0; k < kNumParams; ++k) r.g[k] = DG;                     \
        return r;                                                             \
    }                                                                         \
    template <typename R> Dual<R> operator OP(Dual<R> a, double c) { return a OP Dual<R>(c); } \
    template <typename R> Dual<R> operator OP(double c, Dual<R> b) { return Dual<R>(c) OP b; }
SS_DUAL_BINOP(+, a.v + b.v, a.g[k] + b.g[k])
SS_DUAL_BINOP(-, a.v - b.v, a.g[k] - b.g[k])
SS_DUAL_BINOP(*, a.v * b.v, a.g[k] * b.v + a.v * b.g[k])
SS_DUAL_BINOP(/, a.v / b.v, (a.g[k] * b.v - a.v * b.g[k]) / (b.v * b.v))
#undef SS_DUAL_BINOP
template <typename R> Dual<R> operator-(Dual<R> a) { return Dual<R>(0.0) - a; }
template <typename R> double val(Dual<R> a) { return (double)a.v; }
inline double val(double a) { return a; }
template <typename R> Dual<R> dexp(Dual<R> a) {
    Dual<R> r; r.v = std::exp(a.v);
    for (int k = 0; k < kNumParams; ++k) r.g[k] = r.v * a.g[k];
    return r;
}
inline double dexp(double a) { return std::exp(a); }

template <typename R> Dual<R> dmin(Dual<R> a, Dual<R> b) {
    Dual<R> r;
    const bool ta = a.v <= b.v;
    r.v = ta ? a.v : b.v;
    for (int k = 0; k < kNumParams; ++k) r.g[k] = ta ? a.g[k] : b.g[k];
    return r;
}
inline double dmin(double a, double b) { return a <= b ? a : b; }
template <typename R> Dual<R> dmax(Dual<R> a, Dual<R> b) {
    Dual<R> r;
    const bool ta = a.v >= b.v;
    r.v = ta ? a.v : b.v;
    for (int k = 0; k < kNumParams; ++k) r.g[k] = ta ? a.g[k] : b.g[k];
    return r;
}
inline double dmax(double a, double b) { return a >= b ? a : b; }
template <typename R> Dual<R> dclamp(Dual<R> x, Dual<R> lo, Dual<R> hi) {
    Dual<R> r;
    r.v = x.v < lo.v ? lo.v : (x.v > hi.v ? hi.v : x.v);
    const bool inside = x.v >= lo.v && x.v <= hi.v;
    for (int k = 0; k < kNumParams; ++k) r.g[k] = inside ? x.g[k] : 0;
    return r;
}
inline double dclamp(double x, double lo, double hi) {
    return x < lo ? lo : (x > hi ? hi : x);
}
template <typename R> Dual<R> dsqrt(Dual<R> a) {
    Dual<R> r;
    r.v = std::sqrt(a.v);
    for (int k = 0; k < kNumParams; ++k) r.g[k] = a.g[k] / (2 * r.v);
    return r;
}
inline double dsqrt(double a) { return std::sqrt(a); }
// d(a^b) = a^b (b a'/a + b' ln a), dual in base and exponent.
template <typename R> Dual<R> dpow(Dual<R> a, Dual<R> b) {
    Dual<R> r;
    r.v = std::pow(a.v, b.v);
    for (int k = 0; k < kNumParams; ++k)
        r.g[k] = a.v > 0 ? r.v * (b.v * a.g[k] / a.v + b.g[k] * std::log(a.v)) : 0;
    return r;
}
inline double dpow(double a, double b) { return std::pow(a, b); }

template <typename T> using V3 = std::array<T, 3>;
template <typename T> V3<T> vadd(V3<T> a, V3<T> b) { return {a[0] + b[0], a[1] + b[1], a[2] + b[2]}; }
template <typename T> V3<T> vsub(V3<T> a, V3<T> b) { return {a[0] - b[0], a[1] - b[1], a[2] - b[2]}; }
template <typename T> V3<T> vneg(V3<T> a) { return {-a[0], -a[1], -a[2]}; }
template <typename T> V3<T> vmul(V3<T> a, T s) { return {a[0] * s, a[1] * s, a[2] * s}; }
template <typename T> T vdot(V3<T> a, V3<T> b) { return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]; }
template <typename T> V3<T> vcross(V3<T> a, V3<T> b) {
    return {a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]};
}
template <typename T>
V3<T> dnormalize(V3<T> a, int bit, int* branch) {
    const T l2 = vdot(a, a);
    if (val(l2) <= 0) { *branch |= bit; return {T(0), T(0), T(0)}; }
    const T inv = T(1) / dsqrt(l2);
    return {a[0] * inv, a[1] * inv, a[2] * inv};
}

template <typename T>
struct TriEval {
    T alpha, depth, loss;
    V3<T> color, normal;
    int branch = 0;
};

// The same expressions as the Slang: vertex derivation, intersection, alpha
// curve, rgbs clamps, colour mix, depth, normal flip, then the loss
// v_alpha*alpha + v_color*color + v_depth*depth + v_normal*normal.
template <typename T>
TriEval<T> eval_tri(const T* p, const double* q) {
    TriEval<T> e{};
    // map_opaque_triangle: normalize(quat), then normalized_quat_to_rotmat,
    // which normalizes again (cpu_ref port, triangle_parity.cpp).
    T qw = p[3], qx = p[4], qy = p[5], qz = p[6];
    const T ql2 = qw * qw + qx * qx + qy * qy + qz * qz;
    if (val(ql2) <= 0) {
        e.branch |= kBrQuatNorm;
        qw = qx = qy = qz = T(0);
    } else {
        const T inv = T(1) / dsqrt(ql2);
        qw = qw * inv; qx = qx * inv; qy = qy * inv; qz = qz * inv;
    }
    T ql = dsqrt(qw * qw + qx * qx + qy * qy + qz * qz);
    if (val(ql) > 0) {
        qw = qw / ql; qx = qx / ql; qy = qy / ql; qz = qz / ql;
    } else {
        e.branch |= kBrQuatNorm;
    }
    const T x2 = qx * qx, y2 = qy * qy, z2 = qz * qz;
    const T xy = qx * qy, xz = qx * qz, yz = qy * qz;
    const T wx = qw * qx, wy = qw * qy, wz = qw * qz;
    const T M[3][3] = {
        {T(1) - T(2) * (y2 + z2), T(2) * (xy - wz), T(2) * (xz + wy)},
        {T(2) * (xy + wz), T(1) - T(2) * (x2 + z2), T(2) * (yz - wx)},
        {T(2) * (xz - wy), T(2) * (yz + wx), T(1) - T(2) * (x2 + y2)},
    };
    const T sx = dexp(p[7]), sy = dexp(p[8]);
    const T sz = p[9] - T(0.5) * (p[7] + p[8]);
    const V3<T> mean = {p[0], p[1], p[2]};
    const V3<T> loc[3] = {
        {sx, T(0), T(0)},
        {sx * (T(-0.5) + sz), sy, T(0)},
        {sx * (T(-0.5) - sz), T(0) - sy, T(0)},
    };
    V3<T> tv[3];
    for (int k = 0; k < 3; ++k)
        for (int c = 0; c < 3; ++c)
            tv[k][c] = M[c][0] * loc[k][0] + M[c][1] * loc[k][1] +
                       M[c][2] * loc[k][2] + mean[c];

    // ray_triangle_intersection_uvt, computed once and shared (the Slang
    // recomputes it in the colour path with identical inputs).
    const V3<T> ray_o = {T(q[21]), T(q[22]), T(q[23])};
    const V3<T> ray_d = {T(q[24]), T(q[25]), T(q[26])};
    const V3<T> v1v0 = vsub(tv[1], tv[0]);
    const V3<T> v2v0 = vsub(tv[2], tv[0]);
    const V3<T> rov0 = vsub(ray_o, tv[0]);
    const V3<T> n = vcross(v1v0, v2v0);
    const V3<T> qq = vcross(rov0, ray_d);
    const T dinv = T(1) / vdot(ray_d, n);
    const T u = dinv * vdot(vneg(qq), v2v0);
    const T v = dinv * vdot(qq, v1v0);
    const T t = dinv * vdot(vneg(n), rov0);
    const bool hit = val(u) >= 0 && val(v) >= 0 && val(u + v) <= 1 && val(t) >= 0;
    if (!hit) e.branch |= kBrMiss;

    // evaluate_alpha_opaque_triangle's curve on the hit side only.
    T a = T(0);
    if (hit) {
        const T inner = dmin(u, v);
        if (val(v) < val(u)) e.branch |= kBrMinUV;
        const T edge = T(std::sqrt(0.5)) * (T(1) - u - v);
        if (val(edge) < val(inner)) e.branch |= kBrMinEdge;
        const T opac = dmin(inner, edge) * (T(2) + T(std::sqrt(2.0)));
        if (val(opac) < 0) e.branch |= kBrOpacNeg;
        const T h = dclamp(p[11], T(0), T(0.9999));
        if (val(p[11]) < 0 || val(p[11]) > 0.9999) e.branch |= kBrHardClamp;
        const T w = T(1) - dpow(T(1) - opac, T(1) / (T(1) - h));
        const T ow = p[10] * w;
        if (val(ow) > 0.995) e.branch |= kBrCap;
        a = val(opac) < 0 ? T(0) : dmin(ow, T(0.995));
    }
    e.alpha = a;

    // Degree-0 colormap and frag rgbs clamping. QUAL-5 C4: SCRT carries
    // braw = raw + 0.5 unclamped, so the rgbs clamps alone ARE the
    // reference colormap(color + ch) -- no projection-side clamp here.
    const T C0 = T(0.2820947917738781);
    const V3<T> dc = {p[12], p[13], p[14]};
    const V3<T> base = {C0 * dc[0] + T(0.5), C0 * dc[1] + T(0.5),
                        C0 * dc[2] + T(0.5)};
    const V3<T> ch0 = {p[15], p[16], p[17]};
    const V3<T> ch1 = {p[18], p[19], p[20]};
    auto clamp3 = [&](V3<T> x, int bit) {
        if (val(x[0]) < 0 || val(x[1]) < 0 || val(x[2]) < 0) e.branch |= bit;
        return V3<T>{dmax(x[0], T(0)), dmax(x[1], T(0)), dmax(x[2], T(0))};
    };
    const V3<T> hc0 = vmul(ch0, T(0.5));
    const V3<T> sc1 = vmul(ch1, T(std::sqrt(0.75)));
    const V3<T> rgbs[3] = {
        clamp3(vadd(base, ch0), kBrRgb0),
        clamp3(vadd(vsub(base, hc0), sc1), kBrRgb1),
        clamp3(vsub(vsub(base, hc0), sc1), kBrRgb2),
    };
    const T wc = T(1) - u - v;
    e.color = vadd(vadd(vmul(rgbs[0], wc), vmul(rgbs[1], u)), vmul(rgbs[2], v));
    e.depth = t;

    // The plane normal flipped toward this pixel's ray.
    V3<T> nrm = dnormalize(n, kBrPlaneNorm, &e.branch);
    const bool flip = val(vdot(nrm, ray_d)) > 0;
    if (flip) e.branch |= kBrFlip;
    for (int i = 0; i < 3; ++i) e.normal[i] = flip ? -nrm[i] : nrm[i];

    e.loss = q[kInVAlpha] * e.alpha + q[kInVDepth] * e.depth;
    for (int i = 0; i < 3; ++i)
        e.loss = e.loss + q[kInVColor + i] * e.color[i] +
                 q[kInVNormal + i] * e.normal[i];
    return e;
}

TriEval<double> eval_fwd(const double* q) { return eval_tri<double>(q, q); }

template <typename R>
TriEval<Dual<R>> eval_dual(const double* q) {
    Dual<R> p[kNumParams];
    for (int k = 0; k < kNumParams; ++k) p[k] = var<R>(q[k], k);
    return eval_tri<Dual<R>>(p, q);
}

// Plain-float vertex derivation for ray placement (map_opaque_triangle).
void host_verts(const double* p, double tv[3][3]) {
    double q[4] = {p[3], p[4], p[5], p[6]};
    const double n = std::sqrt(q[0] * q[0] + q[1] * q[1] + q[2] * q[2] +
                               q[3] * q[3]);
    if (n > 0) { q[0] /= n; q[1] /= n; q[2] /= n; q[3] /= n; }
    const double w = q[0], x = q[1], y = q[2], z = q[3];
    const double x2 = x * x, y2 = y * y, z2 = z * z;
    const double xy = x * y, xz = x * z, yz = y * z;
    const double wx = w * x, wy = w * y, wz = w * z;
    const double M[3][3] = {
        {1 - 2 * (y2 + z2), 2 * (xy - wz), 2 * (xz + wy)},
        {2 * (xy + wz), 1 - 2 * (x2 + z2), 2 * (yz - wx)},
        {2 * (xz - wy), 2 * (yz + wx), 1 - 2 * (x2 + y2)},
    };
    const double sx = std::exp(p[7]), sy = std::exp(p[8]);
    const double sz = p[9] - 0.5 * (p[7] + p[8]);
    const double loc[3][3] = {
        {sx, 0, 0}, {sx * (-0.5 + sz), sy, 0}, {sx * (-0.5 - sz), -sy, 0},
    };
    for (int k = 0; k < 3; ++k)
        for (int c = 0; c < 3; ++c)
            tv[k][c] = M[c][0] * loc[k][0] + M[c][1] * loc[k][1] +
                       M[c][2] * loc[k][2] + p[c];
}

// Triangle parameters per triangle_parity.cpp's distributions; the ray aims
// at a barycentric point kept a margin inside (~65%) or just outside it,
// from a camera-side direction jittered off the plane normal.
std::vector<double> make_case(std::mt19937& rng) {
    auto uf = [&](double lo, double hi) {
        return lo + (hi - lo) * (double)(rng() & 0xffffff) / 16777215.0;
    };
    std::vector<double> p(kStride, 0.0);
    for (int i = 0; i < 2; ++i) p[i] = uf(-1.2, 1.2);
    p[2] = uf(-1, 5);
    double q[4], qn = 0;
    for (int k = 0; k < 4; ++k) { q[k] = uf(-1, 1); qn += q[k] * q[k]; }
    if (qn < 1e-12) { q[0] = 1; qn = 1; }
    qn = std::sqrt(qn);
    for (int k = 0; k < 4; ++k) p[3 + k] = q[k] / qn;
    p[7] = uf(-2.2, -0.8);
    p[8] = uf(-2.2, -0.8);
    p[9] = uf(-0.8, 0.8);
    p[10] = uf(0.35, 0.99);
    p[11] = uf(0, 0.85);
    for (int i = 0; i < 3; ++i) p[12 + i] = uf(-0.2, 1.0);
    for (int i = 0; i < 6; ++i) p[15 + i] = uf(-0.25, 0.25);

    double tv[3][3];
    host_verts(p.data(), tv);
    double e1[3], e2[3], nn[3];
    for (int i = 0; i < 3; ++i) {
        e1[i] = tv[1][i] - tv[0][i];
        e2[i] = tv[2][i] - tv[0][i];
    }
    nn[0] = e1[1] * e2[2] - e1[2] * e2[1];
    nn[1] = e1[2] * e2[0] - e1[0] * e2[2];
    nn[2] = e1[0] * e2[1] - e1[1] * e2[0];
    const double nl = std::sqrt(nn[0] * nn[0] + nn[1] * nn[1] + nn[2] * nn[2]);
    for (int i = 0; i < 3; ++i) nn[i] /= nl;

    double a, b;
    if (uf(0, 1) < 0.65) {
        a = b = 0.25;
        for (int tries = 0; tries < 64; ++tries) {
            a = uf(0.08, 0.46);
            b = uf(0.08, 0.46);
            if (a + b <= 0.84) break;
        }
    } else if ((rng() & 3) == 0) {
        a = -uf(0.1, 0.5); b = uf(0.1, 0.9);
    } else if ((rng() & 3) == 1) {
        b = -uf(0.1, 0.5); a = uf(0.1, 0.9);
    } else {
        const double s = uf(1.05, 1.5);
        a = s * uf(0.3, 0.7);
        b = s - a;
    }
    const double side = (rng() & 1) ? 1.0 : -1.0;
    double r[3] = {uf(-1, 1), uf(-1, 1), uf(-1, 1)};
    const double rn = r[0] * nn[0] + r[1] * nn[1] + r[2] * nn[2];
    double jit[3], jl = 0;
    for (int i = 0; i < 3; ++i) {
        jit[i] = r[i] - rn * nn[i];
        jl += jit[i] * jit[i];
    }
    jl = std::sqrt(jl);
    if (jl < 1e-9) { jit[0] = 1; jit[1] = jit[2] = 0; jl = 1; }
    const double js = 0.4 * uf(0.3, 1.0) / jl;
    for (int i = 0; i < 3; ++i) jit[i] *= js;
    double dir[3], dl = 0;
    for (int i = 0; i < 3; ++i) {
        dir[i] = side * nn[i] + jit[i];
        dl += dir[i] * dir[i];
    }
    dl = std::sqrt(dl);
    const double dist = uf(2, 5);
    for (int i = 0; i < 3; ++i) {
        const double target = tv[0][i] + a * e1[i] + b * e2[i];
        p[21 + i] = target - dist * dir[i] / dl;
        p[24 + i] = dir[i] / dl;
    }
    p[kInVAlpha] = uf(-1, 1);
    for (int i = 0; i < 3; ++i) p[kInVColor + i] = uf(-1, 1);
    p[kInVDepth] = uf(-1, 1);
    for (int i = 0; i < 3; ++i) p[kInVNormal + i] = uf(-1, 1);
    return p;
}

}  // namespace

int main() {
    using namespace backend;
    constexpr int kCases = 4096;
    std::mt19937 rng(123456u);
    std::vector<std::vector<double>> cases;
    std::vector<float> in((size_t)kCases * kStride);
    for (int c = 0; c < kCases; ++c) {
        cases.push_back(make_case(rng));
        for (int i = 0; i < kStride; ++i)
            in[(size_t)c * kStride + i] = (float)cases.back()[i];
        // The host model reads exactly what the device reads.
        for (int i = 0; i < kStride; ++i)
            cases.back()[i] = (double)in[(size_t)c * kStride + i];
    }

    void* d_in = device_malloc(in.size() * sizeof(float));
    void* d_out = device_malloc(in.size() * sizeof(float));
    memcpy_sync(d_in, in.data(), in.size() * sizeof(float), MemcpyKind::HostToDevice);
    memset_sync(d_out, 0, in.size() * sizeof(float));
    struct {
        uint64_t in, out;
        uint32_t n;
    } params{(uint64_t)d_in, (uint64_t)d_out, (uint32_t)kCases};
    CHECK(vk::dispatch(kDefaultStream, "triangle_test.triangle_eval", vk::SpecList{},
                       (kCases + 63) / 64, 1, 1, &params, sizeof(params)));
    device_synchronize();
    if (const char* err = last_error()) {
        std::printf("backend error: %s\n", err);
        return 1;
    }
    std::vector<float> out(in.size());
    memcpy_sync(out.data(), d_out, out.size() * sizeof(float), MemcpyKind::DeviceToHost);
    device_free(d_in);
    device_free(d_out);

    struct Group { const char* name; int lo, hi; };
    const Group groups[6] = {
        {"mean", 0, 3}, {"quat", 3, 7}, {"scale", 7, 10},
        {"hardness", 10, 12}, {"dc", 12, 15}, {"ch", 15, 21},
    };
    auto rel = [](const auto& got, const double* want) {
        double num = 0, den = 0;
        for (int k = 0; k < kNumParams; ++k) {
            num += ((double)got[k] - want[k]) * ((double)got[k] - want[k]);
            den += want[k] * want[k];
        }
        return std::sqrt(num) / std::max(std::sqrt(den), 1e-2);
    };
    auto relg = [](const auto& got, const double* want, int lo, int hi) {
        double num = 0, den = 0;
        for (int k = lo; k < hi; ++k) {
            num += ((double)got[k] - want[k]) * ((double)got[k] - want[k]);
            den += want[k] * want[k];
        }
        return std::sqrt(num) / std::max(std::sqrt(den), 1e-2);
    };
    int n_hit = 0, n_checked = 0;
    int n_fwd_bad = 0, n_fd_bad = 0;
    double worst_fwd = 0, worst_fd = 0;
    std::vector<double> err_dev[6], err_f32[6];
    for (int c = 0; c < kCases; ++c) {
        const double* p = cases[c].data();
        const float* o = &out[(size_t)c * kStride];
        const TriEval<double> e = eval_fwd(p);

        double fwd_err = std::abs(o[0] - val(e.alpha));
        for (int i = 0; i < 3; ++i) {
            fwd_err = std::max(fwd_err, std::abs(o[1 + i] - val(e.color[i])));
            fwd_err = std::max(fwd_err, std::abs(o[5 + i] - val(e.normal[i])));
        }
        fwd_err = std::max(fwd_err, std::abs(o[4] - val(e.depth)) /
                                          std::max(1.0, std::abs(val(e.depth))));
        worst_fwd = std::max(worst_fwd, fwd_err);
        // fp32 rounds the ray-frame intersection, up to |ray_o - mean| over
        // the plane alignment, so hold it to a few ulps of that frame.
        double rom = 0;
        for (int i = 0; i < 3; ++i) {
            const double x = p[21 + i] - p[i];
            rom += x * x;
        }
        const double frame = (1 + std::sqrt(rom)) * (1 + std::abs(val(e.depth)));
        if (fwd_err > 1e-4 + 16 * FLT_EPSILON * frame && ++n_fwd_bad <= 5)
            std::printf("forward mismatch case %d: err %.3g\n", c, fwd_err);

        // Central differences (one Richardson step) hold the dual model to
        // the forward it differentiates; a step crossing a branch skips them.
        const double step = 1e-6 * std::min(1.0, 10 * std::exp(std::min(p[7], p[8])));
        std::vector<double> pp(cases[c]);
        double fd[kNumParams];
        bool smooth = true;
        auto central = [&](int k, double h) {
            const double x0 = pp[k];
            pp[k] = x0 + h;
            const TriEval<double> e1 = eval_fwd(pp.data());
            pp[k] = x0 - h;
            const TriEval<double> e2 = eval_fwd(pp.data());
            pp[k] = x0;
            smooth = smooth && e1.branch == e.branch && e2.branch == e.branch;
            return (e1.loss - e2.loss) / (2 * h);
        };
        for (int k = 0; k < kNumParams && smooth; ++k) {
            const double h = step * std::max(1.0, std::abs(pp[k]));
            fd[k] = (4 * central(k, h / 2) - central(k, h)) / 3;
        }
        if (!smooth) continue;
        ++n_checked;
        n_hit += val(e.alpha) > 1e-3;

        const TriEval<Dual<double>> exact = eval_dual<double>(p);
        const TriEval<Dual<float>> f32 = eval_dual<float>(p);
        const double r_fd = rel(fd, exact.loss.g);
        worst_fd = std::max(worst_fd, r_fd);
        if (r_fd > 1e-6 && ++n_fd_bad <= 5)
            std::printf("dual model vs central differences, case %d: rel %.3g\n", c, r_fd);

        // The device writes parameter gradients in record order (out 8..28):
        // the shader's float4 quat .x..w hold the record's w..z slots, so
        // v_quat.x..w are already per-slot grads -- nothing to reorder.
        double dg[kNumParams];
        for (int i = 0; i < kNumParams; ++i) dg[i] = o[kOutGrad + i];
        for (int g = 0; g < 6; ++g) {
            err_dev[g].push_back(relg(dg, exact.loss.g, groups[g].lo, groups[g].hi));
            err_f32[g].push_back(relg(f32.loss.g, exact.loss.g, groups[g].lo, groups[g].hi));
        }
    }

    auto pct = [](std::vector<double> v, double q) {
        std::sort(v.begin(), v.end());
        return v.empty() ? 0.0 : v[(size_t)(q * (double)(v.size() - 1))];
    };
    std::printf("cases %d, gradient-checked %d (%d with alpha > 1e-3)\n",
                kCases, n_checked, n_hit);
    std::printf("worst forward %.3g, worst dual vs differences %.3g\n", worst_fwd, worst_fd);
    for (int g = 0; g < 6; ++g) {
        const double d50 = pct(err_dev[g], 0.5), d999 = pct(err_dev[g], 0.999),
                      dmax = pct(err_dev[g], 1.0);
        const double f999 = pct(err_f32[g], 0.999), fmax = pct(err_f32[g], 1.0);
        std::printf("group %-8s device 50%% %.3g, 99.9%% %.3g, max %.3g | "
                    "fp32 99.9%% %.3g, max %.3g\n",
                    groups[g].name, d50, d999, dmax, f999, fmax);
        CHECK(d50 < 1e-5);
        CHECK(d999 <= 4 * f999 + 1e-5);
        CHECK(dmax <= 2 * fmax + 1e-5);
    }
    CHECK(n_fwd_bad == 0);
    CHECK(n_fd_bad == 0);
    CHECK(n_hit > kCases / 4);

    if (g_failures == 0) std::printf("triangle_grad_test: PASS\n");
    return g_failures == 0 ? 0 : 1;
}
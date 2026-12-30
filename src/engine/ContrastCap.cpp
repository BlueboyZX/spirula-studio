// GT contrast-keyed extent cap -- implementation (card t_94b7ab29;
// ts-probe-contrast-cap -- disposable, never merged). See ContrastCap.h.
// The key mirrors probe_c_phase1.py per_splat_metrics: project center +
// verts at the GT camera (p3_analysis.py project_points), validity
// (zc > 0) & all vertex depths > 0, bbox floor/ceil clamped to the image,
// edge-inclusive point-in-triangle (float64 sign test), key = max-min
// Rec.601 luminance of interior pixels. Offline skips (invalid / bbox
// outside / zero interior) all map to NaN -> the gate never fires.

#include "engine/ContrastCap.h"

#include "engine/EngineDebug.h"
#include "engine/TriangleDensify.h"
#include "external/stb_image.h"

#include <algorithm>
#include <cctype>
#include <chrono>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <limits>
#include <stdexcept>
#include <string>
#include <vector>

namespace {

namespace fs = std::filesystem;

// Offline slat convention: 13.158 px at the QA orbit camera (fx=1200).
// tri_screen_radius normalizes by min(focal, image px), so at fx <= W the
// normalized radius of a 13.158*R-px splat is R * 0.5 * 13.158 / 1200.
constexpr float kSlatNorm = 0.5f * 13.158f / 1200.0f;  // = 0.0054825

// Exact pixel loop for bbox area <= 16384 px^2 (offline convention);
// larger footprints stride ceil(sqrt(area/512)) clamped to 16 -- slat
// features are ~51 px at GT scale, so the range estimate stays unbiased.
constexpr int64_t kExactAreaMax = 16384;  // 128 x 128 px
constexpr int kMaxKeySamples = 512;
constexpr int kMaxStride = 16;

// GT camera (poses_bounds row 0), S = R @ Rz(+90) convention of
// npy_pose0.py + p3_analysis.py gt_camera:
// right = R col1, up = -R col0, back = R col2, fwd = -back.
struct GTCamera {
    float pos[3] = {0.0f, 0.0f, 0.0f};
    float right[3] = {1.0f, 0.0f, 0.0f};
    float up[3] = {0.0f, 1.0f, 0.0f};
    float fwd[3] = {0.0f, 0.0f, -1.0f};
    float fx = 0.0f, fy = 0.0f, cx = 0.0f, cy = 0.0f;
    int w = 0, h = 0;
};

bool g_enabled = false;
std::string g_mode = "g1";
float g_ratio = 1.0f;
float g_threshold = 0.426f;
float g_c_lo = 0.17f, g_c_hi = 0.92f, g_r_lo = 0.5f, g_r_hi = 3.0f;

GTCamera g_cam;
std::vector<float> g_lum;      // [w*h] Rec.601 luminance in [0,1]
std::vector<float> g_keys;     // row -> m2_range; NaN = unmeasurable
std::vector<int64_t> g_stamps; // row -> stable splat ID at refresh; -1 none

int64_t g_fired = 0;      // gate fires since the last refresh
int64_t g_measured = 0;   // rows with a finite key at the last refresh
double g_p10 = 0.0, g_p50 = 0.0, g_p90 = 0.0;
double g_refresh_ms = 0.0;

// point_in_triangle: probe_c_phase1.py:108-116's exact sign convention
// (edge-inclusive: inside = ~(any d < 0 and any d > 0)); float64 as the
// offline script evaluates, so edge pixels classify the same.
inline bool pt_in_tri(const double uv[3][2], double px, double py) {
    const double d0 = (px - uv[1][0]) * (uv[0][1] - uv[1][1]) -
                      (uv[0][0] - uv[1][0]) * (py - uv[1][1]);
    const double d1 = (px - uv[2][0]) * (uv[1][1] - uv[2][1]) -
                      (uv[1][0] - uv[2][0]) * (py - uv[2][1]);
    const double d2 = (px - uv[0][0]) * (uv[2][1] - uv[0][1]) -
                      (uv[2][0] - uv[0][0]) * (py - uv[0][1]);
    const bool neg = (d0 < 0.0) || (d1 < 0.0) || (d2 < 0.0);
    const bool pos = (d0 > 0.0) || (d1 > 0.0) || (d2 > 0.0);
    return !(neg && pos);
}

// Minimal .npy reader for poses_bounds row 0 (reference: npy_pose0.py):
// v1/v2/v3 headers, descr '<f8'/'<f4' (bicycle is float64); '<f2' rejected
// loudly.
std::vector<double> npy_row0(const std::string& path, int64_t& n_rows) {
    std::ifstream f(path, std::ios::binary);
    if (!f) throw std::runtime_error("contrast-cap: cannot open " + path);
    char magic[6];
    f.read(magic, 6);
    if (!f || std::memcmp(magic, "\x93NUMPY", 6) != 0)
        throw std::runtime_error("contrast-cap: " + path + " is not a .npy file");
    unsigned char major = 0, minor = 0;
    f.read(reinterpret_cast<char*>(&major), 1);
    f.read(reinterpret_cast<char*>(&minor), 1);
    uint32_t hlen = 0;
    if (major == 1) {
        uint16_t h16 = 0;
        f.read(reinterpret_cast<char*>(&h16), 2);
        hlen = h16;
    } else {
        f.read(reinterpret_cast<char*>(&hlen), 4);
    }
    std::string header(hlen, '\0');
    f.read(header.data(), static_cast<std::streamsize>(hlen));
    if (!f) throw std::runtime_error("contrast-cap: truncated npy header in " + path);

    auto quoted = [&](const char* key) {
        const size_t kp = header.find(key);
        if (kp == std::string::npos)
            throw std::runtime_error("contrast-cap: npy header lacks " +
                                     std::string(key) + " in " + path);
        const size_t q1 = header.find('\'', kp + std::strlen(key));
        const size_t q2 = header.find('\'', q1 + 1);
        if (q1 == std::string::npos || q2 == std::string::npos)
            throw std::runtime_error("contrast-cap: malformed npy header in " + path);
        return header.substr(q1 + 1, q2 - q1 - 1);
    };
    const std::string descr = quoted("'descr'");
    // 'shape' value is an unquoted tuple: (194, 17)
    const size_t sp = header.find("'shape'");
    if (sp == std::string::npos)
        throw std::runtime_error("contrast-cap: npy header lacks 'shape' in " + path);
    const size_t p1 = header.find('(', sp);
    const size_t p2 = p1 == std::string::npos ? std::string::npos
                                              : header.find(')', p1);
    if (p1 == std::string::npos || p2 == std::string::npos)
        throw std::runtime_error("contrast-cap: malformed npy header in " + path);
    const std::string shape_s = header.substr(p1 + 1, p2 - p1 - 1);
    int itemsize = 0;
    if (descr == "<f8" || descr == "=f8") itemsize = 8;
    else if (descr == "<f4" || descr == "=f4") itemsize = 4;
    else throw std::runtime_error(
        "contrast-cap: unsupported npy descr '" + descr + "' in " + path +
        " (bicycle poses_bounds is float64 '<f8')");

    size_t shape_vals[2] = {0, 0};
    int nv = 0;
    for (size_t i = 0; i < shape_s.size() && nv < 2;) {
        if (std::isdigit(static_cast<unsigned char>(shape_s[i]))) {
            size_t v = 0;
            while (i < shape_s.size() &&
                   std::isdigit(static_cast<unsigned char>(shape_s[i])))
                v = v * 10 + static_cast<size_t>(shape_s[i++] - '0');
            shape_vals[nv++] = v;
        } else {
            ++i;
        }
    }
    if (nv != 2 || shape_vals[1] != 17)
        throw std::runtime_error("contrast-cap: expected npy shape (N, 17), got (" +
            std::to_string(shape_vals[0]) + ", " + std::to_string(shape_vals[1]) +
            ") in " + path);
    if (shape_vals[0] < 1)
        throw std::runtime_error("contrast-cap: empty poses_bounds in " + path);
    n_rows = static_cast<int64_t>(shape_vals[0]);

    std::vector<double> row(17, 0.0);
    for (int k = 0; k < 17; ++k) {
        if (itemsize == 8) {
            double v = 0.0;
            f.read(reinterpret_cast<char*>(&v), 8);
            row[k] = v;
        } else {
            float v = 0.0f;
            f.read(reinterpret_cast<char*>(&v), 4);
            row[k] = v;
        }
    }
    if (!f) throw std::runtime_error("contrast-cap: truncated row 0 in " + path);
    return row;
}

// Rigid-checks row 0 (unit-norm + orthogonal R, positive fx/W/H -- the
// npy_pose0.py asserts) and fills the GT camera. Layout: R row-major
// v0-2/v5-7/v10-12, t v3/v8/v13, H v4, W v9, fx v14; v15-16 unused.
void fill_camera_from_row0(const std::vector<double>& row, GTCamera& cam) {
    const double R00 = row[0], R01 = row[1], R02 = row[2];
    const double R10 = row[5], R11 = row[6], R12 = row[7];
    const double R20 = row[10], R21 = row[11], R22 = row[12];
    const double eps = 1e-3;
    const double n0 = std::sqrt(R00 * R00 + R10 * R10 + R20 * R20);
    const double n1 = std::sqrt(R01 * R01 + R11 * R11 + R21 * R21);
    const double n2 = std::sqrt(R02 * R02 + R12 * R12 + R22 * R22);
    if (std::fabs(n0 - 1.0) > eps || std::fabs(n1 - 1.0) > eps ||
        std::fabs(n2 - 1.0) > eps)
        throw std::runtime_error(
            "contrast-cap: poses_bounds row 0 R is not unit-norm");
    const double c01 = R00 * R01 + R10 * R11 + R20 * R21;
    const double c02 = R00 * R02 + R10 * R12 + R20 * R22;
    const double c12 = R01 * R02 + R11 * R12 + R21 * R22;
    if (std::fabs(c01) > eps || std::fabs(c02) > eps || std::fabs(c12) > eps)
        throw std::runtime_error(
            "contrast-cap: poses_bounds row 0 R is not orthogonal");
    if (!(row[14] > 0.0) || !(row[4] > 0.0) || !(row[9] > 0.0))
        throw std::runtime_error(
            "contrast-cap: poses_bounds row 0 has non-positive fx/W/H");
    // S = R @ Rz(+90): right = R col1, up = -R col0, back = R col2.
    cam.right[0] = static_cast<float>(R01);
    cam.right[1] = static_cast<float>(R11);
    cam.right[2] = static_cast<float>(R21);
    cam.up[0] = static_cast<float>(-R00);
    cam.up[1] = static_cast<float>(-R10);
    cam.up[2] = static_cast<float>(-R20);
    const float b0 = static_cast<float>(R02);
    const float b1 = static_cast<float>(R12);
    const float b2 = static_cast<float>(R22);
    cam.fwd[0] = -b0;
    cam.fwd[1] = -b1;
    cam.fwd[2] = -b2;
    cam.pos[0] = static_cast<float>(row[3]);
    cam.pos[1] = static_cast<float>(row[8]);
    cam.pos[2] = static_cast<float>(row[13]);
    cam.fx = static_cast<float>(row[14]);
    cam.fy = static_cast<float>(row[14]);
    cam.w = static_cast<int>(row[9]);
    cam.h = static_cast<int>(row[4]);
    cam.cx = cam.w * 0.5f;
    cam.cy = cam.h * 0.5f;
}

// m2_range for one splat (see file header for the mirrored pipeline).
float compute_key(const float mean[3], const float verts[3][3]) {
    const GTCamera& cam = g_cam;
    // Center depth -- offline validity: (zc > 0) & (zcv > 0).all(axis=1).
    const double rx = mean[0] - cam.pos[0];
    const double ry = mean[1] - cam.pos[1];
    const double rz = mean[2] - cam.pos[2];
    const double zc_mean = rx * cam.fwd[0] + ry * cam.fwd[1] + rz * cam.fwd[2];
    double uv[3][2];
    double zcv[3];
    for (int k = 0; k < 3; ++k) {
        const double px = verts[k][0] - cam.pos[0];
        const double py = verts[k][1] - cam.pos[1];
        const double pz = verts[k][2] - cam.pos[2];
        const double xc = px * cam.right[0] + py * cam.right[1] + pz * cam.right[2];
        const double yc = -(px * cam.up[0] + py * cam.up[1] + pz * cam.up[2]);
        const double zc = px * cam.fwd[0] + py * cam.fwd[1] + pz * cam.fwd[2];
        zcv[k] = zc;
        const double zs = std::fabs(zc) < 1e-12 ? 1e-12 : zc;
        uv[k][0] = cam.fx * xc / zs + cam.cx;
        uv[k][1] = cam.fy * yc / zs + cam.cy;
    }
    if (!(zc_mean > 0.0) || !(zcv[0] > 0.0) || !(zcv[1] > 0.0) ||
        !(zcv[2] > 0.0))
        return std::numeric_limits<float>::quiet_NaN();

    // bbox: floor/ceil of the vertex span, clamped to the image; empty
    // after clamping -> skip_bbox_outside.
    double umin = uv[0][0], umax = uv[0][0], vmin = uv[0][1], vmax = uv[0][1];
    for (int k = 1; k < 3; ++k) {
        umin = std::min(umin, uv[k][0]);
        umax = std::max(umax, uv[k][0]);
        vmin = std::min(vmin, uv[k][1]);
        vmax = std::max(vmax, uv[k][1]);
    }
    int x0 = static_cast<int>(std::floor(umin));
    int x1 = static_cast<int>(std::ceil(umax));
    int y0 = static_cast<int>(std::floor(vmin));
    int y1 = static_cast<int>(std::ceil(vmax));
    x0 = std::max(x0, 0);
    x1 = std::min(x1, cam.w - 1);
    y0 = std::max(y0, 0);
    y1 = std::min(y1, cam.h - 1);
    if (x1 < x0 || y1 < y0)
        return std::numeric_limits<float>::quiet_NaN();

    // Stride budget (see kExactAreaMax): exact for normal footprints,
    // bounded-sample for the rare screen-filling ones.
    const int64_t area =
        static_cast<int64_t>(x1 - x0 + 1) * static_cast<int64_t>(y1 - y0 + 1);
    int stride = 1;
    if (area > kExactAreaMax) {
        stride = static_cast<int>(
            std::ceil(std::sqrt(static_cast<double>(area) /
                                static_cast<double>(kMaxKeySamples))));
        stride = std::max(1, std::min(stride, kMaxStride));
    }

    double lmin = std::numeric_limits<double>::infinity();
    double lmax = -std::numeric_limits<double>::infinity();
    int64_t n = 0;
    for (int y = y0; y <= y1; y += stride) {
        for (int x = x0; x <= x1; x += stride) {
            if (!pt_in_tri(uv, static_cast<double>(x), static_cast<double>(y)))
                continue;
            const float l = g_lum[static_cast<size_t>(y) *
                                      static_cast<size_t>(cam.w) +
                                  static_cast<size_t>(x)];
            if (l < lmin) lmin = l;
            if (l > lmax) lmax = l;
            ++n;
        }
    }
    if (n == 0)
        return std::numeric_limits<float>::quiet_NaN();
    return static_cast<float>(lmax - lmin);
}

}  // namespace

void contrast_cap_configure(const std::string& data_dir,
                            const std::string& image_dir,
                            const std::string& gt_image,
                            const std::string& mode,
                            float ratio, float threshold,
                            float c_lo, float c_hi, float r_lo, float r_hi) {
    if (g_enabled)
        throw std::runtime_error("contrast-cap: configure() called twice");
    if (mode != "g1" && mode != "g2")
        throw std::runtime_error(
            "contrast-cap: mode must be 'g1' or 'g2', got '" + mode + "'");

    // GT image: explicit (relative to --data) or auto = first sorted file
    // under <data>/<image_dir>; bicycle pairing (verified offline): sorted
    // images order pairs with poses_bounds rows, row 0 = _DSC8679.JPG.
    std::string gt_path;
    if (gt_image.empty()) {
        const fs::path dir = fs::path(data_dir) / image_dir;
        if (!fs::is_directory(dir))
            throw std::runtime_error(
                "contrast-cap: image dir not found: " + dir.string());
        std::vector<std::string> names;
        for (const auto& e : fs::directory_iterator(dir))
            if (e.is_regular_file()) names.push_back(e.path().filename().string());
        if (names.empty())
            throw std::runtime_error(
                "contrast-cap: no regular files under " + dir.string());
        std::sort(names.begin(), names.end());
        gt_path = (dir / names[0]).string();
    } else {
        gt_path = (fs::path(data_dir) / gt_image).string();
    }

    // poses_bounds row 0 -> GT camera.
    const std::string npy_path = (fs::path(data_dir) / "poses_bounds.npy").string();
    int64_t n_rows = 0;
    std::vector<double> row = npy_row0(npy_path, n_rows);
    fill_camera_from_row0(row, g_cam);

    // GT image -> Rec.601 luminance. stb ignores EXIF orientation, as does
    // the offline PIL .convert("RGB") the pairing was verified with --
    // same pixels, same convention.
    int w = 0, h = 0, comp = 0;
    unsigned char* rgb = stbi_load(gt_path.c_str(), &w, &h, &comp, 3);
    if (!rgb)
        throw std::runtime_error(std::string("contrast-cap: stbi_load failed for ") +
                                 gt_path + ": " + stbi_failure_reason());
    if (w != g_cam.w || h != g_cam.h)
        throw std::runtime_error(
            "contrast-cap: GT image " + gt_path + " is " + std::to_string(w) +
            "x" + std::to_string(h) + " but poses_bounds row 0 says " +
            std::to_string(g_cam.w) + "x" + std::to_string(g_cam.h) +
            " -- image/pose pairing mismatch");
    // Offline accumulates in float64 after /255; float32 here differs by a
    // few ulp of [0,1] -- far below the gate threshold's granularity
    // (stated in receipts).
    g_lum.resize(static_cast<size_t>(w) * static_cast<size_t>(h));
    for (size_t i = 0, p = 0; i < g_lum.size(); ++i, p += 3)
        g_lum[i] = (0.299f * rgb[p] + 0.587f * rgb[p + 1] +
                    0.114f * rgb[p + 2]) *
                   (1.0f / 255.0f);
    stbi_image_free(rgb);

    g_mode = mode;
    g_ratio = ratio;
    g_threshold = threshold;
    g_c_lo = c_lo;
    g_c_hi = c_hi;
    g_r_lo = r_lo;
    g_r_hi = r_hi;
    g_keys.clear();
    g_stamps.clear();
    g_enabled = true;
    std::fprintf(stderr,
                 "[contrast-cap] configured: gt=%s %dx%d npy_rows=%lld "
                 "mode=%s R=%.4f T=%.4f c_lo=%.4f c_hi=%.4f r_lo=%.4f "
                 "r_hi=%.4f fx=%.3f kSlatNorm=%.7f\n",
                 gt_path.c_str(), w, h, static_cast<long long>(n_rows),
                 mode.c_str(), ratio, threshold, c_lo, c_hi, r_lo, r_hi,
                 g_cam.fx, kSlatNorm);
}

bool contrast_cap_enabled() {
    return g_enabled;
}

void contrast_cap_refresh(int64_t cur, const float* means, const float* quats,
                          const float* scales) {
    if (!g_enabled || cur <= 0) return;
    const auto t0 = std::chrono::steady_clock::now();
    const float nan = std::numeric_limits<float>::quiet_NaN();
    if (static_cast<int64_t>(g_keys.size()) < cur)
        g_keys.resize(static_cast<size_t>(cur), nan);
    if (static_cast<int64_t>(g_stamps.size()) < cur)
        g_stamps.resize(static_cast<size_t>(cur), -1);

    // Stable IDs (card A table): grow to cur so every row has an ID to
    // stamp. ids_assign is idempotent and a no-op when the table already
    // covers cur; birth/terminate keep it aligned.
    const bool dbg = engine_debug_enabled();
    if (dbg) engine_debug_ids_assign(cur);

    g_measured = 0;
    for (int64_t i = 0; i < cur; ++i) {
        const float* m = means + static_cast<size_t>(i) * 3;
        const float* q = quats + static_cast<size_t>(i) * 4;
        const float* s = scales + static_cast<size_t>(i) * 3;
        float verts[3][3];
        triangle_densify::verts_from_row(m, q, s, verts);
        g_stamps[static_cast<size_t>(i)] = dbg ? engine_debug_id_at(i) : -1;
        g_keys[static_cast<size_t>(i)] = compute_key(m, verts);
        if (std::isfinite(g_keys[static_cast<size_t>(i)])) ++g_measured;
    }

    // Key distribution over measured keys (telemetry only; the gate
    // compares per-row keys to the threshold, never these).
    std::vector<float> finite;
    finite.reserve(static_cast<size_t>(g_measured));
    for (int64_t i = 0; i < cur; ++i)
        if (std::isfinite(g_keys[static_cast<size_t>(i)]))
            finite.push_back(g_keys[static_cast<size_t>(i)]);
    const auto pct = [&finite](double q) -> double {
        if (finite.empty()) return 0.0;
        const size_t idx = static_cast<size_t>(
            std::lround(q * static_cast<double>(finite.size() - 1)));
        const size_t clamped = std::min(idx, finite.size() - 1);
        std::nth_element(finite.begin(),
                         finite.begin() + static_cast<std::ptrdiff_t>(clamped),
                         finite.end());
        return static_cast<double>(finite[clamped]);
    };
    g_p10 = pct(0.10);
    g_p50 = pct(0.50);
    g_p90 = pct(0.90);

    g_fired = 0;
    const auto t1 = std::chrono::steady_clock::now();
    g_refresh_ms =
        std::chrono::duration<double, std::milli>(t1 - t0).count();
}

float contrast_cap_effective_limit(int64_t row, float base_limit) {
    if (!g_enabled) return base_limit;
    if (row < 0 || row >= static_cast<int64_t>(g_keys.size()))
        return base_limit;
    // Stable-ID <-> key-cache integrity (card gate 4): refresh and clip run
    // back-to-back in one refine round and IDs only change after the clip,
    // so a stamp mismatch means the wrong splat's key -- fail loudly.
    if (engine_debug_enabled()) {
        const int64_t stamp = g_stamps[static_cast<size_t>(row)];
        const int64_t id = engine_debug_id_at(row);
        if (stamp >= 0 && id >= 0 && stamp != id)
            throw std::runtime_error(
                "contrast-cap: stable-ID/key-cache integrity violation at row " +
                std::to_string(row) + ": stamp " + std::to_string(stamp) +
                " != current ID " + std::to_string(id));
    }
    const float key = g_keys[static_cast<size_t>(row)];
    // Unmeasurable (NaN) or at/below the threshold -> gate does not fire ->
    // base limit (conservative default; matches offline skip semantics).
    if (!(key > g_threshold)) return base_limit;
    ++g_fired;
    float r_eff = g_ratio;
    if (g_mode == "g2") {
        // probe_c_phase2.py form: R_eff = r_hi - (r_hi - r_lo) * s,
        // s = clip((key - c_lo) / (c_hi - c_lo), 0, 1). Low contrast ->
        // lenient r_hi; high contrast -> tight r_lo.
        double s = (static_cast<double>(key) - static_cast<double>(g_c_lo)) /
                   (static_cast<double>(g_c_hi) - static_cast<double>(g_c_lo));
        s = std::clamp(s, 0.0, 1.0);
        r_eff = static_cast<float>(static_cast<double>(g_r_hi) -
                                   (static_cast<double>(g_r_hi) -
                                    static_cast<double>(g_r_lo)) *
                                       s);
    }
    const float rad = kSlatNorm * r_eff;
    return base_limit > 0.0f ? std::min(base_limit, rad) : rad;
}

void contrast_cap_round_stats(int64_t& measured, int64_t& fired,
                              double& p10, double& p50, double& p90,
                              double& refresh_ms) {
    measured = g_measured;
    fired = g_fired;
    p10 = g_p10;
    p50 = g_p50;
    p90 = g_p90;
    refresh_ms = g_refresh_ms;
    g_fired = 0;
}

int64_t contrast_cap_cache_bytes() {
    return static_cast<int64_t>(g_keys.size()) *
               static_cast<int64_t>(sizeof(float)) +
           static_cast<int64_t>(g_stamps.size()) *
               static_cast<int64_t>(sizeof(int64_t));
}
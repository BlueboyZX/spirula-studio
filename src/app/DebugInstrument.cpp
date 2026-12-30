// App-side debug instrumentation orchestrator (ts-debug-instrumentation).
// See DebugInstrument.h for the wiring and EngineDebug.h for the engine-side
// design. ROI projection mirrors the render harness camera convention
// (spirula-demo-video/tools/tri_render_harness.cpp: orbit_c2w +
// engine_viewmat_local) and the engine's PINHOLE screen mapping
// (src/shaders/projection_utils.slang: uv = p_view.xy / p_view.z, z > 0;
// u = fx*uv.x + cx). Colour stats use the engine's DC display convention
// (max(0.28209479*dc + 0.5, 0), the SH C0 colormap constant) and the
// campaign's lum/sat formulas (phase10 q9_s2a_crops.py: 0.299/0.587/0.114;
// sat = (max-min)/max).

#include "app/DebugInstrument.h"

#include "engine/EngineDebug.h"

#include "external/stb_image.h"

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <stdexcept>
#include <vector>

namespace spirula {
namespace {

namespace fs = std::filesystem;

// ---- snapshot schedule (card t_0d2ff222) -----------------------------------
constexpr int64_t kSnapEarlyThrough = 5000;  // every 250 iters up to here
constexpr int64_t kSnapEarlyEvery   = 250;
constexpr int64_t kSnapLateEvery    = 1000;  // every 1000 iters after

// Strided world-sample cap per iteration: ROI stats are distributional, so
// ~64k centroids per step is statistically ample and keeps the per-step D2H
// + projection cost small at 1M-splat scale.
constexpr int64_t kMaxRoiSamples = 65536;

// DC -> display colour (SH C0 = 1/(2*sqrt(pi))).
constexpr double kShC0 = 0.28209479177387814;

// ---- tiny vector math (mirrors the harness; no dependencies) ---------------
struct RV3 { double x, y, z; };
RV3 rv3_add(RV3 a, RV3 b) { return {a.x + b.x, a.y + b.y, a.z + b.z}; }
RV3 rv3_sub(RV3 a, RV3 b) { return {a.x - b.x, a.y - b.y, a.z - b.z}; }
RV3 rv3_mul(RV3 a, double s) { return {a.x * s, a.y * s, a.z * s}; }
RV3 rv3_cross(RV3 a, RV3 b) {
    return {a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x};
}
double rv3_dot(RV3 a, RV3 b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
double rv3_norm(RV3 a) { return std::sqrt(rv3_dot(a, a)); }
RV3 rv3_unit(RV3 a) { return rv3_mul(a, 1.0 / rv3_norm(a)); }

constexpr double kPi = 3.14159265358979323846;

// Orbit camera-to-world -- EXACT mirror of tri_render_harness.cpp's
// orbit_c2w (columns are the camera axes; flat[r*4+c] = axis_c[r],
// position in column 3).
void roi_orbit_c2w(RV3 target, RV3 up_w, double radius, double height,
                   double theta_deg, float c2w[12]) {
    const RV3 up = rv3_unit(up_w);
    const RV3 ref = std::fabs(rv3_dot(up, {0, 1, 0})) > 0.9 ? RV3{0, 0, 1}
                                                            : RV3{0, 1, 0};
    const RV3 u = rv3_unit(rv3_cross(up, ref));
    const RV3 v = rv3_cross(up, u);
    const double t = theta_deg * kPi / 180.0;
    const RV3 pos = rv3_add(rv3_add(target, rv3_mul(up, height)),
                            rv3_mul(rv3_add(rv3_mul(u, std::cos(t)),
                                            rv3_mul(v, std::sin(t))),
                                    radius));
    const RV3 f = rv3_unit(rv3_sub(target, pos));
    const RV3 s = rv3_unit(rv3_cross(f, up));
    const RV3 cu = rv3_cross(s, f);
    const RV3 back = rv3_mul(f, -1.0);
    c2w[0]  = (float)s.x;  c2w[1]  = (float)cu.x; c2w[2]  = (float)back.x; c2w[3]  = (float)pos.x;
    c2w[4]  = (float)s.y;  c2w[5]  = (float)cu.y; c2w[6]  = (float)back.y; c2w[7]  = (float)pos.y;
    c2w[8]  = (float)s.z;  c2w[9]  = (float)cu.z; c2w[10] = (float)back.z; c2w[11] = (float)pos.z;
}

// EXACT mirror of tri_render_harness.cpp's engine_viewmat_local (D flip +
// transpose-with-translation).
void roi_viewmat(const float c2w[12], float vm[16]) {
    static const float D[3] = {1.f, -1.f, -1.f};
    const double t[3] = {c2w[3], c2w[7], c2w[11]};
    std::memset(vm, 0, 16 * sizeof(float));
    for (int r = 0; r < 3; r++) {
        double ti = 0.0;
        for (int c = 0; c < 3; c++) {
            const double rf = c2w[c * 4 + r] * D[r];
            vm[r * 4 + c] = (float)rf;
            ti -= rf * t[c];
        }
        vm[r * 4 + 3] = (float)ti;
    }
    vm[15] = 1.f;
}

// ---- spec parsing helpers ---------------------------------------------------
std::vector<std::string> split_semi(const std::string& s) {
    std::vector<std::string> out;
    size_t start = 0;
    while (true) {
        const size_t pos = s.find(';', start);
        std::string tok = s.substr(start, pos == std::string::npos ? std::string::npos : pos - start);
        // trim whitespace
        size_t a = tok.find_first_not_of(" \t");
        size_t b = tok.find_last_not_of(" \t");
        tok = (a == std::string::npos) ? std::string() : tok.substr(a, b - a + 1);
        if (!tok.empty()) out.push_back(tok);
        if (pos == std::string::npos) break;
        start = pos + 1;
    }
    return out;
}

std::vector<float> parse_floats(const std::string& s, size_t expect,
                                const std::string& what) {
    std::vector<float> out;
    size_t start = 0;
    while (true) {
        const size_t pos = s.find(',', start);
        const std::string tok = s.substr(start, pos == std::string::npos ? std::string::npos : pos - start);
        try {
            out.push_back(std::stof(tok));
        } catch (const std::exception&) {
            throw std::runtime_error("debug ROI: bad float '" + tok + "' in " + what);
        }
        if (pos == std::string::npos) break;
        start = pos + 1;
    }
    if (out.size() != expect)
        throw std::runtime_error("debug ROI: " + what + " needs " +
                                 std::to_string(expect) + " values, got " +
                                 std::to_string(out.size()));
    return out;
}

// ---- ROI camera --------------------------------------------------------------
struct RoiCamera {
    double theta_deg = 0, radius = 0, height = 0, fx = 0, fy = 0;
    RV3 up{0, -1, 0}, target{0, 0, 0};
    int iw = 0, ih = 0;
    float vm[16] = {0};
};

// "theta=161.5;up=0,-1,0;radius=4.2;height=0;fx=1200;fy=1200;
//  target=0.252,0.359,0.208;iw=840;ih=720"
// theta/up/radius/fx/fy/target/iw/ih are required; height defaults to 0.
RoiCamera parse_roi_camera(const std::string& spec) {
    RoiCamera c;
    bool has_theta = false, has_up = false, has_radius = false, has_fx = false,
         has_fy = false, has_target = false, has_iw = false, has_ih = false;
    for (const std::string& kv : split_semi(spec)) {
        const size_t eq = kv.find('=');
        if (eq == std::string::npos)
            throw std::runtime_error("debug ROI camera: entry '" + kv +
                                     "' is not key=value");
        const std::string key = kv.substr(0, eq);
        const std::string val = kv.substr(eq + 1);
        if (key == "theta")      { c.theta_deg = std::stod(val); has_theta = true; }
        else if (key == "up")    { auto v = parse_floats(val, 3, "up"); c.up = {v[0], v[1], v[2]}; has_up = true; }
        else if (key == "radius"){ c.radius = std::stod(val); has_radius = true; }
        else if (key == "height"){ c.height = std::stod(val); }
        else if (key == "fx")    { c.fx = std::stod(val); has_fx = true; }
        else if (key == "fy")    { c.fy = std::stod(val); has_fy = true; }
        else if (key == "target"){ auto v = parse_floats(val, 3, "target"); c.target = {v[0], v[1], v[2]}; has_target = true; }
        else if (key == "iw")    { c.iw = std::stoi(val); has_iw = true; }
        else if (key == "ih")    { c.ih = std::stoi(val); has_ih = true; }
        else throw std::runtime_error("debug ROI camera: unknown key '" + key + "'");
    }
    if (!(has_theta && has_up && has_radius && has_fx && has_fy && has_target &&
          has_iw && has_ih))
        throw std::runtime_error(
            "debug ROI camera: missing required keys (need theta, up, radius, "
            "fx, fy, target, iw, ih; height is optional)");
    if (c.iw <= 0 || c.ih <= 0 || !(c.fx > 0) || !(c.fy > 0) || !(c.radius > 0))
        throw std::runtime_error("debug ROI camera: iw/ih/fx/fy/radius must be positive");
    float c2w[12];
    roi_orbit_c2w(c.target, c.up, c.radius, c.height, c.theta_deg, c2w);
    roi_viewmat(c2w, c.vm);
    return c;
}

// ---- ROI regions --------------------------------------------------------------
struct RoiSpec {
    std::string name;
    bool is_rect = false;
    std::string png_path;       // mask PNG (grayscale; >=128 = inside)
    float rect[4] = {0, 0, 0, 0};  // x0, y0, x1, y1 (half-open, pixel space)
    std::vector<unsigned char> mask;  // [ih*iw] grayscale, PNG specs only
};

// "bench:masks/bench.png;armrest:rect:200,500,340,720;canopy:..."
// Entries are ';' separated; each is name:spec where spec is a mask PNG path
// or rect:x0,y0,x1,y1 in the ROI camera's pixel space.
std::vector<RoiSpec> parse_roi_specs(const std::string& spec, const RoiCamera& cam) {
    std::vector<RoiSpec> out;
    for (const std::string& entry : split_semi(spec)) {
        const size_t colon = entry.find(':');
        if (colon == std::string::npos || colon == 0)
            throw std::runtime_error("debug ROI spec: entry '" + entry +
                                     "' is not name:spec");
        RoiSpec r;
        r.name = entry.substr(0, colon);
        const std::string body = entry.substr(colon + 1);
        if (body.rfind("rect:", 0) == 0) {
            r.is_rect = true;
            auto v = parse_floats(body.substr(5), 4, "rect for '" + r.name + "'");
            r.rect[0] = v[0]; r.rect[1] = v[1]; r.rect[2] = v[2]; r.rect[3] = v[3];
            if (!(r.rect[0] < r.rect[2] && r.rect[1] < r.rect[3]))
                throw std::runtime_error("debug ROI spec: rect for '" + r.name +
                                         "' must be x0<x1, y0<y1");
            if (r.rect[0] < 0 || r.rect[1] < 0 || r.rect[2] > cam.iw ||
                r.rect[3] > cam.ih)
                throw std::runtime_error("debug ROI spec: rect for '" + r.name +
                                         "' exceeds the camera image space");
        } else {
            r.png_path = body;
            int w = 0, h = 0, comp = 0;
            unsigned char* data = stbi_load(body.c_str(), &w, &h, &comp, 1);
            if (!data)
                throw std::runtime_error("debug ROI spec: cannot load mask PNG '" +
                                         body + "': " + stbi_failure_reason());
            if (w != cam.iw || h != cam.ih) {
                stbi_image_free(data);
                throw std::runtime_error("debug ROI spec: mask '" + body +
                                         "' is " + std::to_string(w) + "x" +
                                         std::to_string(h) + ", camera space is " +
                                         std::to_string(cam.iw) + "x" +
                                         std::to_string(cam.ih));
            }
            r.mask.assign(data, data + (size_t)w * h);
            stbi_image_free(data);
        }
        out.push_back(std::move(r));
    }
    if (out.empty())
        throw std::runtime_error("debug ROI spec: no regions parsed");
    // Duplicate names would silently merge stats -- reject.
    for (size_t i = 0; i < out.size(); ++i)
        for (size_t j = i + 1; j < out.size(); ++j)
            if (out[i].name == out[j].name)
                throw std::runtime_error("debug ROI spec: duplicate region name '" +
                                         out[i].name + "'");
    return out;
}

// ---- per-step state -----------------------------------------------------------
bool g_started = false;
fs::path g_dir;
std::ofstream g_metrics, g_roi_stats;
int64_t g_prev_split = 0, g_prev_term = 0;
RoiCamera g_cam;
std::vector<RoiSpec> g_rois;

struct RoiAccum {
    int64_t n = 0;
    double sum_rgb[3] = {0, 0, 0};
    double sum_rgb2[3] = {0, 0, 0};
    double sum_lum = 0;
    std::vector<float> sats;
    std::vector<float> ch_l2s;
};

void json_f(std::ostream& os, double v) {
    char buf[32];
    std::snprintf(buf, sizeof buf, "%.9g", v);
    os << buf;
}

}  // namespace

void debug_instrument_begin(const TrainConfig& cfg, const std::string& run_out_dir) {
    // Idempotent-ish reset (a re-begin starts clean).
    debug_instrument_end();

    g_dir = cfg.debug_instrument_dir.empty()
                ? fs::path(run_out_dir) / "debug"
                : fs::path(cfg.debug_instrument_dir);
    EngineDebugConfig ecfg;
    ecfg.dir = g_dir.string();
    engine_debug_configure(ecfg);  // throws on failure; creates the dir

    g_metrics.open(g_dir / "metrics.jsonl", std::ios::out | std::ios::trunc);
    if (!g_metrics)
        throw std::runtime_error("debug_instrument: cannot open " +
                                 (g_dir / "metrics.jsonl").string());

    if (!cfg.debug_roi_specs.empty()) {
        if (cfg.debug_roi_camera.empty())
            throw std::runtime_error(
                "debug_instrument: --debug-roi-specs requires --debug-roi-camera "
                "(the camera the ROI masks live in)");
        g_cam = parse_roi_camera(cfg.debug_roi_camera);
        g_rois = parse_roi_specs(cfg.debug_roi_specs, g_cam);
        g_roi_stats.open(g_dir / "roi_stats.jsonl", std::ios::out | std::ios::trunc);
        if (!g_roi_stats)
            throw std::runtime_error("debug_instrument: cannot open " +
                                     (g_dir / "roi_stats.jsonl").string());
    }

    g_prev_split = g_prev_term = 0;
    g_started = true;
    std::fprintf(stderr,
                 "[debug-instrument] dir=%s rois=%zu snap=%lld/%lld then %lld\n",
                 g_dir.string().c_str(), g_rois.size(),
                 (long long)kSnapEarlyEvery, (long long)kSnapEarlyThrough,
                 (long long)kSnapLateEvery);
}

void debug_instrument_step(int64_t completed, std::mutex& engine_mutex,
                           const std::map<std::string, float>& losses,
                           int64_t splats) {
    if (!g_started) return;

    // ---- metrics line (cheap; no device access) ----
    int64_t n_split = 0, n_term = 0;
    engine_debug_event_counts(n_split, n_term);
    const int64_t d_split = n_split - g_prev_split;
    const int64_t d_term = n_term - g_prev_term;
    g_prev_split = n_split;
    g_prev_term = n_term;
    if (g_metrics) {
        g_metrics << R"({"step":)" << completed
                  << R"(,"splats":)" << splats
                  << R"(,"losses":{)";
        bool first = true;
        for (const auto& kv : losses) {
            if (!first) g_metrics << ',';
            first = false;
            g_metrics << '"' << kv.first << "\":";
            json_f(g_metrics, kv.second);
        }
        g_metrics << R"(},"densify":{"split":)" << d_split
                  << R"(,"terminate":)" << d_term
                  << R"(,"split_total":)" << n_split
                  << R"(,"terminate_total":)" << n_term << "}}\n";
    }

    // ---- device work under the engine mutex ----
    EngineDebugWorldSample sample;
    const bool do_roi = !g_rois.empty();
    {
        std::lock_guard<std::mutex> lk(engine_mutex);
        if (do_roi) engine_debug_sample_world(kMaxRoiSamples, sample);
        const int64_t interval = completed <= kSnapEarlyThrough ? kSnapEarlyEvery
                                                                : kSnapLateEvery;
        if (completed % interval == 0) engine_debug_snapshot(completed);
    }

    // ---- ROI stats (host-side; the sample is already off the device) ----
    if (!do_roi || !g_roi_stats) return;
    const int64_t k = (int64_t)(sample.means.size() / 3);
    std::vector<RoiAccum> acc(g_rois.size());
    const float* vm = g_cam.vm;
    for (int64_t j = 0; j < k; ++j) {
        const float* m = &sample.means[(size_t)j * 3];
        // p_view = vm * [m; 1] (row-major), engine PINHOLE convention.
        const double px = vm[0] * m[0] + vm[1] * m[1] + vm[2] * m[2] + vm[3];
        const double py = vm[4] * m[0] + vm[5] * m[1] + vm[6] * m[2] + vm[7];
        const double pz = vm[8] * m[0] + vm[9] * m[1] + vm[10] * m[2] + vm[11];
        if (!(pz > 1e-9)) continue;  // behind / on the camera plane
        const double u = g_cam.fx * (px / pz) + g_cam.iw * 0.5;
        const double v = g_cam.fy * (py / pz) + g_cam.ih * 0.5;
        // DC-only display colour (SH view-direction terms + ch offsets are
        // excluded on purpose: this is a splat-space proxy, documented).
        const float* dc = &sample.dc[(size_t)j * 3];
        const float* ch = &sample.ch[(size_t)j * 6];
        double col[3];
        for (int c = 0; c < 3; ++c)
            col[c] = std::clamp(kShC0 * dc[c] + 0.5, 0.0, 1.0);
        const double mx = std::max({col[0], col[1], col[2]});
        const double mn = std::min({col[0], col[1], col[2]});
        const double lum = 0.299 * col[0] + 0.587 * col[1] + 0.114 * col[2];
        const double sat = (mx - mn) / std::max(mx, 1e-6);
        double ch2 = 0;
        for (int c = 0; c < 6; ++c) ch2 += (double)ch[c] * ch[c];
        const double ch_l2 = std::sqrt(ch2);

        for (size_t r = 0; r < g_rois.size(); ++r) {
            const RoiSpec& roi = g_rois[r];
            bool inside;
            if (roi.is_rect) {
                inside = u >= roi.rect[0] && u < roi.rect[2] &&
                         v >= roi.rect[1] && v < roi.rect[3];
            } else {
                const int ui = (int)std::floor(u), vi = (int)std::floor(v);
                inside = ui >= 0 && ui < g_cam.iw && vi >= 0 && vi < g_cam.ih &&
                         roi.mask[(size_t)vi * g_cam.iw + ui] >= 128;
            }
            if (!inside) continue;
            RoiAccum& a = acc[r];
            ++a.n;
            for (int c = 0; c < 3; ++c) {
                a.sum_rgb[c] += col[c];
                a.sum_rgb2[c] += col[c] * col[c];
            }
            a.sum_lum += lum;
            a.sats.push_back((float)sat);
            a.ch_l2s.push_back((float)ch_l2);
        }
    }

    g_roi_stats << R"({"step":)" << completed
                << R"(,"splats":)" << splats
                << R"(,"sampled":)" << k
                << R"(,"stride":)" << sample.stride
                << R"(,"rois":{)";
    for (size_t r = 0; r < g_rois.size(); ++r) {
        const RoiAccum& a = acc[r];
        if (r) g_roi_stats << ',';
        g_roi_stats << '"' << g_rois[r].name << "\":{";
        if (a.n == 0) {
            g_roi_stats << R"("n":0)";
        } else {
            const double n = (double)a.n;
            g_roi_stats << R"("n":)" << a.n << R"(,"mean_rgb":[)";
            for (int c = 0; c < 3; ++c) {
                if (c) g_roi_stats << ',';
                json_f(g_roi_stats, a.sum_rgb[c] / n);
            }
            g_roi_stats << R"(],"std_rgb":[)";
            for (int c = 0; c < 3; ++c) {
                if (c) g_roi_stats << ',';
                const double mean = a.sum_rgb[c] / n;
                json_f(g_roi_stats, std::sqrt(std::max(0.0, a.sum_rgb2[c] / n - mean * mean)));
            }
            g_roi_stats << R"(],"mean_lum":)";
            json_f(g_roi_stats, a.sum_lum / n);
            std::vector<float> sats = a.sats;  // copy: nth_element reorders
            std::nth_element(sats.begin(), sats.begin() + (std::ptrdiff_t)(0.95 * (n - 1)),
                             sats.end());
            g_roi_stats << R"(,"mean_sat":)";
            double sat_sum = 0;
            for (float s : a.sats) sat_sum += s;
            json_f(g_roi_stats, sat_sum / n);
            g_roi_stats << R"(,"p95_sat":)";
            json_f(g_roi_stats, sats[(size_t)(0.95 * (n - 1))]);
            g_roi_stats << R"(,"ch_l2_mean":)";
            double ch_sum = 0;
            for (float x : a.ch_l2s) ch_sum += x;
            const double ch_mean = ch_sum / n;
            json_f(g_roi_stats, ch_mean);
            double ch_var = 0;
            for (float x : a.ch_l2s) ch_var += (x - ch_mean) * (x - ch_mean);
            g_roi_stats << R"(,"ch_l2_std":)";
            json_f(g_roi_stats, std::sqrt(ch_var / n));
            g_roi_stats << R"(,"ch_l2_frac_gt_0.3":)";
            int64_t gt = 0;
            for (float x : a.ch_l2s) gt += x > 0.3f;
            json_f(g_roi_stats, (double)gt / n);
        }
        g_roi_stats << "}";
    }
    g_roi_stats << "}}\n";
}

void debug_instrument_end() {
    if (g_metrics.is_open()) { g_metrics.flush(); g_metrics.close(); }
    if (g_roi_stats.is_open()) { g_roi_stats.flush(); g_roi_stats.close(); }
    g_rois.clear();
    g_started = false;
    engine_debug_end();
}

}  // namespace spirula
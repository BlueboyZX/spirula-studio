// tri_dump_harness.cpp -- single-frame triangle render + contributor dump
// (card t_a43bf628; ts-debug-instrumentation branch -- disposable, never
// merged). Extends the QUAL render-harness pattern (spirula-demo-video/tools/
// tri_render_harness.cpp): the same PLY load -> seed -> forward path, plus
// --dump-dir/--dump-k/--dump-roi (card A's ROI spec syntax) driving the
// engine's contributor-dump arena. Dump mode renders exactly one frame.
// Built against the repo's PREBUILT static libs: tools/debug/build_tri_dump.sh.

// stb implementations come from csrc_portable.lib (stb_image_impl.cpp /
// stb_image_write_impl.cpp); the header-only includes below declare them.
#include "external/stb_image.h"
#include "external/stb_image_write.h"

#include <backend/api/BackendRuntime.h>
#include <core/Sha256.h>
#include <engine/Engine.h>
#include <engine/EngineState.h>
#include <engine/EngineTriDump.h>

#include <algorithm>
#include <chrono>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <stdexcept>
#include <string>
#include <vector>

using backend::MemcpyKind;

namespace {

constexpr double kPi = 3.14159265358979323846;

struct Vec3 {
    double x = 0, y = 0, z = 0;
};

struct Args {
    std::string ply;
    std::string out_dir;
    int frames = 1;
    double radius = 5.5;
    double height = 0.0;  // offset along the up axis from the target
    Vec3 target{0.252, 0.359, 0.208};
    Vec3 up{1, 0, 0};
    double fx = 1150, fy = 1150;
    int W = 1280, H = 720;
    double start_deg = 0;
    double sweep_deg = 360;
    int sh_degree = 3;
    double roll_deg = 0;
    std::string c2w_arg;
    std::string intr_arg;
    std::string bg_arg = "0.02,0.02,0.02";
    // Dump mode (card t_a43bf628): --dump-dir turns it on; --frames must be 1.
    std::string dump_dir;
    int dump_k = 32;
    std::string dump_roi;
};

void usage(const char* prog) {
    std::fprintf(stderr,
        "usage: %s --ply FILE --out DIR [options]\n"
        "  --frames N        frames to render (default 1; dump mode: exactly 1)\n"
        "  --radius R        orbit radius around the up axis (default 5.5)\n"
        "  --height H        offset along up from the target (default 0)\n"
        "  --target x,y,z    orbit target (default 0.252,0.359,0.208)\n"
        "  --up x,y,z        world up axis (default 1,0,0)\n"
        "  --fx F --fy F     focal in pixels (default 1150)\n"
        "  --W W --H H       frame size (default 1280x720)\n"
        "  --start-deg D     orbit start angle (default 0)\n"
        "  --sweep-deg D     total sweep; 360 excludes the duplicate end\n"
        "                    (default 360)\n"
        "  --sh-degree K     SH degree passed to forward (default 3)\n"
        "  --roll-deg D      camera-space roll about the optical axis\n"
        "  --c2w F,F,...     12-float c2w (overrides the orbit camera)\n"
        "  --intr F,F,F,F    fx,fy,cx,cy (overrides the default focal)\n"
        "  --bg R,G,B        background fill (default 0.02,0.02,0.02)\n"
        "Dump mode (card t_a43bf628 contributor dump):\n"
        "  --dump-dir DIR    write the contributor dump into DIR (on)\n"
        "  --dump-k K        record cap per pixel (default 32)\n"
        "  --dump-roi SPEC   ROI specs, card A syntax: 'name:spec;...' where\n"
        "                    spec = rect:x0,y0,x1,y1 (half-open, pixel space)\n"
        "                    or a mask PNG (grayscale, exactly WxH, inside =\n"
        "                    value >= 128; the dump covers the mask's bounding\n"
        "                    rect + a cropped mask sidecar)\n",
        prog);
}

bool parse_args(int argc, char** argv, Args& a) {
    auto need = [&](int& i) -> const char* {
        if (i + 1 >= argc) throw std::runtime_error("missing value");
        return argv[++i];
    };
    auto vec3 = [](const char* s, Vec3& out) {
        double x, y, z;
        if (std::sscanf(s, "%lf,%lf,%lf", &x, &y, &z) != 3)
            throw std::runtime_error(std::string("bad vec3: ") + s);
        out = Vec3{x, y, z};
    };
    try {
        for (int i = 1; i < argc; i++) {
            const std::string k = argv[i];
            if (k == "--ply") a.ply = need(i);
            else if (k == "--out") a.out_dir = need(i);
            else if (k == "--frames") a.frames = std::atoi(need(i));
            else if (k == "--radius") a.radius = std::atof(need(i));
            else if (k == "--height") a.height = std::atof(need(i));
            else if (k == "--target") vec3(need(i), a.target);
            else if (k == "--up") vec3(need(i), a.up);
            else if (k == "--fx") a.fx = std::atof(need(i));
            else if (k == "--fy") a.fy = std::atof(need(i));
            else if (k == "--W") a.W = std::atoi(need(i));
            else if (k == "--H") a.H = std::atoi(need(i));
            else if (k == "--start-deg") a.start_deg = std::atof(need(i));
            else if (k == "--sweep-deg") a.sweep_deg = std::atof(need(i));
            else if (k == "--sh-degree") a.sh_degree = std::atoi(need(i));
            else if (k == "--roll-deg") a.roll_deg = std::atof(need(i));
            else if (k == "--c2w") a.c2w_arg = need(i);
            else if (k == "--intr") a.intr_arg = need(i);
            else if (k == "--bg") a.bg_arg = need(i);
            else if (k == "--dump-dir") a.dump_dir = need(i);
            else if (k == "--dump-k") a.dump_k = std::atoi(need(i));
            else if (k == "--dump-roi") a.dump_roi = need(i);
            else {
                std::fprintf(stderr, "unknown arg: %s\n", argv[i]);
                return false;
            }
        }
    } catch (const std::exception& e) {
        std::fprintf(stderr, "%s\n", e.what());
        return false;
    }
    if (a.ply.empty() || a.out_dir.empty() || a.frames < 1) return false;
    if (a.dump_k < 1) {
        std::fprintf(stderr, "--dump-k must be >= 1\n");
        return false;
    }
    if (!a.dump_dir.empty()) {
        if (a.dump_roi.empty()) {
            std::fprintf(stderr, "--dump-dir requires --dump-roi\n");
            return false;
        }
        if (a.frames != 1) {
            std::fprintf(stderr, "dump mode renders exactly one frame "
                                 "(--frames 1), got %d\n", a.frames);
            return false;
        }
    }
    return true;
}

// ---------------------------------------------------------------- PLY ----

struct SplatFile {
    int64_t n = 0;
    std::vector<float> means, quats, scales, opac, dc, sh, hardness, ch;
    int sh_coeffs = 0;  // per splat, per channel (15 for degree 3)
};

// Same loader as the QUAL render harness: float-property triangle PLY with
// hardness_0/1 + ch_coeffs_0..5 + the standard 3DGS columns.
bool load_triangle_ply(const std::string& path, SplatFile& out,
                       std::string& err) {
    std::ifstream f(path, std::ios::binary);
    if (!f) {
        err = "cannot open " + path;
        return false;
    }
    std::vector<std::string> props;
    bool in_vertex = false;
    int64_t count = 0;
    bool have_count = false;
    std::string line;
    while (std::getline(f, line)) {
        if (!line.empty() && line.back() == '\r') line.pop_back();
        if (line.rfind("end_header", 0) == 0) break;
        if (line.rfind("ply", 0) == 0 || line.rfind("format", 0) == 0 ||
            line.rfind("comment", 0) == 0)
            continue;
        std::vector<std::string> tok;
        std::string cur;
        for (char c : line) {
            if (c == ' ') {
                if (!cur.empty()) tok.push_back(cur);
                cur.clear();
            } else {
                cur += c;
            }
        }
        if (!cur.empty()) tok.push_back(cur);
        if (tok.empty()) continue;
        if (tok[0] == "element") {
            in_vertex = tok.size() > 1 && tok[1] == "vertex";
            if (in_vertex && tok.size() > 2) {
                count = std::atoll(tok[2].c_str());
                have_count = true;
            }
            if (!in_vertex) props.clear();  // a face element: stop caring
            continue;
        }
        if (in_vertex && tok[0] == "property") {
            if (tok.size() < 3 || std::strcmp(tok[1].c_str(), "list") == 0) {
                err = "unexpected non-float vertex property";
                return false;
            }
            if (std::strcmp(tok[1].c_str(), "float") != 0) {
                err = std::string("non-float vertex property type: ") +
                      tok[1];
                return false;
            }
            props.push_back(tok[2]);
        }
    }
    if (!have_count || count <= 0 || props.empty()) {
        err = "bad PLY header";
        return false;
    }
    auto idx = [&](const char* name) {
        for (size_t i = 0; i < props.size(); i++)
            if (props[i] == name) return (int)i;
        return -1;
    };
    int ix = idx("x"), iy = idx("y"), iz = idx("z");
    if (ix < 0 || iy < 0 || iz < 0) { err = "missing x/y/z"; return false; }
    std::vector<int> idc(3), iro(4), isc(3), ih(2), ich(6);
    for (int k = 0; k < 3; k++) idc[k] = idx(("f_dc_" + std::to_string(k)).c_str());
    for (int k = 0; k < 4; k++) iro[k] = idx(("rot_" + std::to_string(k)).c_str());
    for (int k = 0; k < 3; k++) isc[k] = idx(("scale_" + std::to_string(k)).c_str());
    for (int k = 0; k < 2; k++) ih[k] = idx(("hardness_" + std::to_string(k)).c_str());
    for (int k = 0; k < 6; k++) ich[k] = idx(("ch_coeffs_" + std::to_string(k)).c_str());
    int iop = idx("opacity");
    std::vector<int> irest;
    for (size_t i = 0; i < props.size(); i++)
        if (props[i].rfind("f_rest_", 0) == 0) irest.push_back((int)i);
    std::sort(irest.begin(), irest.end());
    if (iop < 0 || irest.empty() || irest.size() % 3 != 0) {
        err = "missing opacity or f_rest run";
        return false;
    }
    for (auto v : {idc, iro, isc, ih, ich})
        for (int j : v)
            if (j < 0) { err = "missing triangle/3dgs column"; return false; }

    const int row = (int)props.size();
    out.n = count;
    out.sh_coeffs = (int)(irest.size() / 3);
    out.means.resize((size_t)count * 3);
    out.quats.resize((size_t)count * 4);
    out.scales.resize((size_t)count * 3);
    out.opac.resize((size_t)count);
    out.dc.resize((size_t)count * 3);
    out.sh.resize((size_t)count * irest.size());
    out.hardness.resize((size_t)count * 2);
    out.ch.resize((size_t)count * 6);

    std::vector<float> raw((size_t)count * row);
    f.read(reinterpret_cast<char*>(raw.data()),
           (std::streamsize)raw.size() * sizeof(float));
    if (f.gcount() != (std::streamsize)raw.size() * sizeof(float)) {
        err = "truncated vertex data";
        return false;
    }
    for (int64_t i = 0; i < count; i++) {
        const float* r = raw.data() + (size_t)i * row;
        size_t b = (size_t)i;
        out.means[b * 3 + 0] = r[ix];
        out.means[b * 3 + 1] = r[iy];
        out.means[b * 3 + 2] = r[iz];
        for (int k = 0; k < 3; k++) out.dc[b * 3 + k] = r[idc[k]];
        for (size_t k = 0; k < irest.size(); k++)
            out.sh[b * irest.size() + k] = r[irest[k]];
        out.opac[b] = r[iop];
        for (int k = 0; k < 3; k++) out.scales[b * 3 + k] = r[isc[k]];
        for (int k = 0; k < 4; k++) out.quats[b * 4 + k] = r[iro[k]];
        for (int k = 0; k < 2; k++) out.hardness[b * 2 + k] = r[ih[k]];
        for (int k = 0; k < 6; k++) out.ch[b * 6 + k] = r[ich[k]];
    }
    return true;
}

// --------------------------------------------------------------- ROI ----

struct DumpRoi {
    std::string name;
    int x0 = 0, y0 = 0, x1 = 0, y1 = 0;
    std::vector<unsigned char> mask;  // cropped to the rect, row-major
};

std::vector<std::string> split_semi(const std::string& s) {
    std::vector<std::string> out;
    size_t start = 0;
    while (start <= s.size()) {
        size_t sep = s.find(';', start);
        if (sep == std::string::npos) {
            out.push_back(s.substr(start));
            break;
        }
        out.push_back(s.substr(start, sep - start));
        start = sep + 1;
    }
    return out;
}

// Card A's ROI spec syntax (src/app/DebugInstrument.cpp): ';' entries,
// name:spec; rect:x0,y0,x1,y1 (half-open, pixel space) or a mask PNG
// (grayscale, WxH, inside >= 128; masks dump their bounding rect + sidecar).
std::vector<DumpRoi> parse_dump_rois(const std::string& spec, int W, int H) {
    std::vector<DumpRoi> out;
    for (const std::string& entry : split_semi(spec)) {
        const size_t colon = entry.find(':');
        if (colon == std::string::npos || colon == 0)
            throw std::runtime_error("dump ROI: entry '" + entry +
                                     "' is not name:spec");
        DumpRoi r;
        r.name = entry.substr(0, colon);
        const std::string body = entry.substr(colon + 1);
        if (body.rfind("rect:", 0) == 0) {
            double v[4];
            if (std::sscanf(body.c_str() + 5, "%lf,%lf,%lf,%lf", v, v + 1,
                            v + 2, v + 3) != 4)
                throw std::runtime_error("dump ROI: bad rect for '" +
                                         r.name + "'");
            r.x0 = (int)std::lround(v[0]);
            r.y0 = (int)std::lround(v[1]);
            r.x1 = (int)std::lround(v[2]);
            r.y1 = (int)std::lround(v[3]);
            if (!(r.x0 < r.x1 && r.y0 < r.y1))
                throw std::runtime_error("dump ROI: rect for '" + r.name +
                                         "' must be x0<x1, y0<y1");
            if (r.x0 < 0 || r.y0 < 0 || r.x1 > W || r.y1 > H)
                throw std::runtime_error("dump ROI: rect for '" + r.name +
                                         "' exceeds the frame " +
                                         std::to_string(W) + "x" +
                                         std::to_string(H));
        } else {
            int w = 0, h = 0, comp = 0;
            unsigned char* data = stbi_load(body.c_str(), &w, &h, &comp, 1);
            if (!data)
                throw std::runtime_error("dump ROI: cannot load mask PNG '" +
                                         body + "': " + stbi_failure_reason());
            if (w != W || h != H) {
                stbi_image_free(data);
                throw std::runtime_error("dump ROI: mask '" + body + "' is " +
                                         std::to_string(w) + "x" +
                                         std::to_string(h) + ", frame is " +
                                         std::to_string(W) + "x" +
                                         std::to_string(H));
            }
            int x0 = W, y0 = H, x1 = -1, y1 = -1;
            for (int y = 0; y < H; y++)
                for (int x = 0; x < W; x++)
                    if (data[(size_t)y * W + x] >= 128) {
                        x0 = std::min(x0, x);
                        y0 = std::min(y0, y);
                        x1 = std::max(x1, x);
                        y1 = std::max(y1, y);
                    }
            if (x1 < 0) {
                stbi_image_free(data);
                throw std::runtime_error("dump ROI: mask '" + body +
                                         "' has no inside pixels (>= 128)");
            }
            r.x0 = x0;
            r.y0 = y0;
            r.x1 = x1 + 1;
            r.y1 = y1 + 1;
            r.mask.resize((size_t)(r.x1 - r.x0) * (r.y1 - r.y0));
            for (int y = r.y0; y < r.y1; y++)
                for (int x = r.x0; x < r.x1; x++)
                    r.mask[(size_t)(y - r.y0) * (r.x1 - r.x0) + (x - r.x0)] =
                        data[(size_t)y * W + x];
            stbi_image_free(data);
        }
        out.push_back(std::move(r));
    }
    if (out.empty())
        throw std::runtime_error("dump ROI: no regions parsed");
    for (size_t i = 0; i < out.size(); i++)
        for (size_t j = i + 1; j < out.size(); j++)
            if (out[i].name == out[j].name)
                throw std::runtime_error("dump ROI: duplicate region name '" +
                                         out[i].name + "'");
    return out;
}

// ------------------------------------------------------------- camera ----

struct V3 {
    double x, y, z;
};
V3 operator+(V3 a, V3 b) { return {a.x + b.x, a.y + b.y, a.z + b.z}; }
V3 operator-(V3 a, V3 b) { return {a.x - b.x, a.y - b.y, a.z - b.z}; }
V3 operator*(V3 a, double s) { return {a.x * s, a.y * s, a.z * s}; }
V3 cross(V3 a, V3 b) {
    return {a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x};
}
double dot(V3 a, V3 b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
double norm(V3 a) { return std::sqrt(dot(a, a)); }
V3 unit(V3 a) { return a * (1.0 / norm(a)); }

V3 target_pos(const Vec3& target) { return {target.x, target.y, target.z}; }
V3 unit_target_offset(const Vec3& target, const V3& up, const V3& u,
                      const V3& v, double radius, double height, double t) {
    return target_pos(target) + up * height +
           (u * std::cos(t) + v * std::sin(t)) * radius;
}

// Rows = camera axes in world (OpenGL axes: x right, y up, z back),
// position in column 4 -- the layout RenderWorker's engine_viewmat reads.
// Verbatim from the QUAL render harness.
void orbit_c2w(const Vec3& target, const Vec3& up_w, double radius,
               double height, double theta_deg, float c2w[12]) {
    const V3 up = unit({up_w.x, up_w.y, up_w.z});
    const V3 ref = std::fabs(dot(up, {0, 1, 0})) > 0.9 ? V3{0, 0, 1}
                                                        : V3{0, 1, 0};
    const V3 u = unit(cross(up, ref));
    const V3 v = cross(up, u);
    const double t = theta_deg * kPi / 180.0;
    const V3 pos = unit_target_offset(target, up, u, v, radius, height, t);
    const V3 f = unit({target.x - pos.x, target.y - pos.y, target.z - pos.z});
    const V3 s = unit(cross(f, up));
    const V3 cu = cross(s, f);
    const V3 back = f * -1.0;
    c2w[0] = (float)s.x; c2w[1] = (float)cu.x; c2w[2] = (float)back.x; c2w[3] = (float)pos.x;
    c2w[4] = (float)s.y; c2w[5] = (float)cu.y; c2w[6] = (float)back.y; c2w[7] = (float)pos.y;
    c2w[8] = (float)s.z; c2w[9] = (float)cu.z; c2w[10] = (float)back.z; c2w[11] = (float)pos.z;
}

// Exact mirror of RenderWorker::engine_viewmat (no remap, scale 1).
void engine_viewmat_local(const float c2w[12], float vm[16]) {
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

}  // namespace

int main(int argc, char** argv) {
    Args a;
    if (!parse_args(argc, argv, a)) {
        usage(argv[0]);
        return 2;
    }
    std::error_code ec;
    std::filesystem::create_directories(a.out_dir, ec);
    if (ec) {
        std::fprintf(stderr, "cannot create %s: %s\n", a.out_dir.c_str(),
                     ec.message().c_str());
        return 1;
    }

    SplatFile sf;
    std::string err;
    if (!load_triangle_ply(a.ply, sf, err)) {
        std::fprintf(stderr, "ply: %s\n", err.c_str());
        return 1;
    }
    const int64_t N = sf.n;
    const int K = sf.sh_coeffs;
    std::fprintf(stderr, "loaded %lld splats, %d sh coeffs/splat/channel\n",
                 (long long)N, K);

    // ---- engine world: the training path's allocation + the file's rows --
    auto tv2 = [&](std::vector<float>& v, int64_t w) {
        return BufferView<2>(v.data(), 4, {N, w});
    };
    set_data_3dgs(N, tv2(sf.means, 3), tv2(sf.quats, 4), tv2(sf.scales, 3),
                  tv2(sf.opac, 1), tv2(sf.dc, 3),
                  BufferView<3>(sf.sh.data(), 4, {N, K, 3}), 0);
    // Seed values are overwritten by the PLY's own hardness/ch rows below;
    // the flag matches the canonical fix3-recipe harness call.
    engine_seed_triangle_attrs(0.1f, 0.99f, /*sigmoid_param=*/true);
    backend::memcpy_sync(engine().world.hardness.data_ptr(),
                         sf.hardness.data(), (size_t)N * 2 * sizeof(float),
                         MemcpyKind::HostToDevice);
    backend::memcpy_sync(engine().world.ch_coeffs.data_ptr(),
                         sf.ch.data(), (size_t)N * 6 * sizeof(float),
                         MemcpyKind::HostToDevice);

    double bgr, bgg, bgb;
    if (std::sscanf(a.bg_arg.c_str(), "%lf,%lf,%lf", &bgr, &bgg, &bgb) != 3) {
        std::fprintf(stderr, "bad --bg\n");
        return 1;
    }
    const float bgcolor[3] = {(float)bgr, (float)bgg, (float)bgb};
    engine_init_background_color(bgcolor, /*transfer=*/0, /*linear=*/false);
    engine_init_color_space(
        /*splat_enabled=*/false, 0, false, {1, 0, 0, 0, 1, 0, 0, 0, 1},
        /*image_enabled=*/false, 0, false, {1, 0, 0, 0, 1, 0, 0, 0, 1});

    // ---- dump configuration (card t_a43bf628) ----
    const int W = a.W, H = a.H;
    if (!a.dump_dir.empty()) {
        try {
            TriDumpConfig tdc;
            tdc.K = a.dump_k;
            for (DumpRoi& r : parse_dump_rois(a.dump_roi, W, H)) {
                TriDumpRoi tr;
                tr.name = r.name;
                tr.x0 = r.x0; tr.y0 = r.y0; tr.x1 = r.x1; tr.y1 = r.y1;
                tr.mask = std::move(r.mask);
                tdc.rois.push_back(std::move(tr));
            }
            tdc.meta.push_back("ply=" + a.ply);
            tdc.meta.push_back("ply_sha256=" + spirula::sha256_file(a.ply));
            tdc.meta.push_back("splats=" + std::to_string(N));
            tdc.meta.push_back("sh_coeffs=" + std::to_string(K));
            // Camera provenance, card A's --debug-roi-camera string format:
            // mask PNGs must match iw x ih exactly.
            tdc.meta.push_back("theta=" + std::to_string(a.start_deg));
            tdc.meta.push_back("up=" + std::to_string(a.up.x) + "," +
                               std::to_string(a.up.y) + "," +
                               std::to_string(a.up.z));
            tdc.meta.push_back("radius=" + std::to_string(a.radius));
            tdc.meta.push_back("fx=" + std::to_string(a.fx));
            tdc.meta.push_back("fy=" + std::to_string(a.fy));
            tdc.meta.push_back("target=" + std::to_string(a.target.x) + "," +
                               std::to_string(a.target.y) + "," +
                               std::to_string(a.target.z));
            tdc.meta.push_back("height=" + std::to_string(a.height));
            tdc.meta.push_back("W=" + std::to_string(W));
            tdc.meta.push_back("H=" + std::to_string(H));
            tdc.meta.push_back("bg=" + a.bg_arg);
            engine_tri_dump_configure(tdc);
            std::fprintf(stderr, "dump configured: K=%d, %zu ROI(s)\n",
                         a.dump_k, tdc.rois.size());
        } catch (const std::exception& e) {
            std::fprintf(stderr, "%s\n", e.what());
            return 1;
        }
    }

    // ---- camera tables ----
    float intr[4] = {(float)a.fx, (float)a.fy, (float)(W * 0.5),
                     (float)(H * 0.5)};
    if (!a.intr_arg.empty()) {
        double v[4];
        if (std::sscanf(a.intr_arg.c_str(), "%lf,%lf,%lf,%lf", v, v + 1, v + 2,
                        v + 3) != 4) {
            std::fprintf(stderr, "bad --intr\n");
            return 1;
        }
        for (int k = 0; k < 4; k++) intr[k] = (float)v[k];
    }
    float fixed_c2w[12];
    bool have_fixed = false;
    if (!a.c2w_arg.empty()) {
        double v[12];
        if (std::sscanf(a.c2w_arg.c_str(),
                        "%lf,%lf,%lf,%lf,%lf,%lf,%lf,%lf,%lf,%lf,%lf,%lf", v,
                        v + 1, v + 2, v + 3, v + 4, v + 5, v + 6, v + 7, v + 8,
                        v + 9, v + 10, v + 11) != 12) {
            std::fprintf(stderr, "bad --c2w (need 12 floats)\n");
            return 1;
        }
        for (int k = 0; k < 12; k++) fixed_c2w[k] = (float)v[k];
        have_fixed = true;
    }
    float dist[8] = {0};
    std::vector<float> rgb((size_t)H * W * 3), ts((size_t)H * W);
    std::vector<uint8_t> bytes((size_t)H * W * 3);

    double total_ms = 0;
    for (int fr = 0; fr < a.frames; fr++) {
        const double frac =
            a.frames == 1 ? 0.0 : (double)fr / (double)a.frames;
        const double theta = a.start_deg + a.sweep_deg * frac;
        float c2w[12], vm[16];
        if (have_fixed) std::memcpy(c2w, fixed_c2w, sizeof c2w);
        else orbit_c2w(a.target, a.up, a.radius, a.height, theta, c2w);
        engine_viewmat_local(c2w, vm);
        if (a.roll_deg != 0.0) {
            const double rc = std::cos(a.roll_deg * kPi / 180.0);
            const double rs = std::sin(a.roll_deg * kPi / 180.0);
            float tv[16];
            std::memcpy(tv, vm, sizeof vm);
            for (int c = 0; c < 4; c++) {
                tv[c] = (float)(rc * vm[c] - rs * vm[4 + c]);
                tv[4 + c] = (float)(rs * vm[c] + rc * vm[4 + c]);
            }
            std::memcpy(vm, tv, sizeof vm);
        }

        const auto t0 = std::chrono::steady_clock::now();
        set_camera_params(W, H, "PINHOLE", "NONE",
                          BufferView<3>(vm, 4, {1, 4, 4}),
                          BufferView<2>(intr, 4, {1, 4}),
                          BufferView<2>(dist, 4, {1, 8}));
        forward_3dgs("triangle", a.sh_degree, /*packed=*/false,
                     /*output_median=*/false, /*dist_type=*/0,
                     /*output_normal=*/false, /*sb_lobes=*/-1);
        backend::device_synchronize();
        if (const char* e = backend::last_error()) {
            std::fprintf(stderr, "backend error frame %d: %s\n", fr, e);
            return 1;
        }
        const auto t1 = std::chrono::steady_clock::now();

        // Dump readback happens right after the frame's device work; the
        // PNG below is the usual visual artifact.
        if (!a.dump_dir.empty()) {
            try {
                engine_tri_dump_write(a.dump_dir);
            } catch (const std::exception& e) {
                std::fprintf(stderr, "dump write: %s\n", e.what());
                return 1;
            }
        }

        engine_copy_render_to_host(BufferView<4>(rgb.data(), 4, {1, H, W, 3}),
                                   {}, BufferView<4>(ts.data(), 4, {1, H, W, 1}),
                                   {}, {});
        auto to8 = [](float v) {
            return (uint8_t)(std::clamp(v, 0.0f, 1.0f) * 255.0f + 0.5f);
        };
        for (size_t i = 0; i < bytes.size(); i++) bytes[i] = to8(rgb[i]);
        char path[1024];
        std::snprintf(path, sizeof path, "%s/frame_%05d.png",
                      a.out_dir.c_str(), fr);
        if (!stbi_write_png(path, W, H, 3, bytes.data(), W * 3)) {
            std::fprintf(stderr, "png write failed: %s\n", path);
            return 1;
        }
        const double ms =
            std::chrono::duration<double, std::milli>(t1 - t0).count();
        total_ms += ms;
        std::fprintf(stderr,
                     "frame %d/%d theta=%.1f cam=(%.2f,%.2f,%.2f) "
                     "render %.1f ms  corner rgb=(%.3f,%.3f,%.3f) "
                     "center rgb=(%.3f,%.3f,%.3f)\n",
                     fr, a.frames - 1, theta, c2w[3], c2w[7], c2w[11], ms,
                     rgb[0], rgb[1], rgb[2],
                     rgb[((size_t)H / 2 * W + W / 2) * 3],
                     rgb[((size_t)H / 2 * W + W / 2) * 3 + 1],
                     rgb[((size_t)H / 2 * W + W / 2) * 3 + 2]);
    }
    if (!a.dump_dir.empty()) engine_tri_dump_deactivate();
    std::fprintf(stderr, "done: %d frames, avg %.1f ms/frame\n", a.frames,
                 a.frames ? total_ms / a.frames : 0.0);
    return 0;
}
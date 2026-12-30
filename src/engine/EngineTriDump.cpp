// Debug contributor dump implementation (card t_a43bf628; disposable debug
// branch). Arena lifecycle: configure() stores the ROI table, arm_frame()
// allocates + header-fills the device arena per triangle frame, the Vulkan
// fwd kernel records into it, write() reads it back and formats files.
// Layout constants below are the contract with rasterize_fwd_triangle.slang
// and tools/debug/tri_dump_recon.py.

#include "engine/EngineTriDump.h"

#include "engine/TriangleKernels.h"

#include "core/PoolSlots.h"
#include "core/Tensor.h"

#include <cctype>
#include <cstdio>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <stdexcept>
#include <vector>

// Global scope, matching the engine API convention (see EngineDebug.cpp).
namespace {

// Arena word layout (uint32 words; floats stored via bit reinterpretation).
constexpr uint32_t kMagic = 0x54524944u;  // "DIRT" little-endian
constexpr uint32_t kVersion = 1;
constexpr uint32_t kHdrWords = 8;    // magic, version, K, n_rois, w, h, words, r
constexpr uint32_t kRoiWords = 10;   // x0,y0,x1,y1,npix,rec_base,rt_base,ovf,r,r
constexpr uint32_t kRecWords = 16;   // splat_id, flat_idx, order, alpha, rgb3,
                                     // bary3 (w,u,v), ch3, T_in, vis, pad
constexpr uint32_t kRtWords = 8;     // ncontrib, nstored, ovf_flag, T_final,
                                     // rgb3, pad

bool g_enabled = false;
TriDumpConfig g_cfg;
DeviceVector<uint32_t> g_arena;
uint32_t g_frame_w = 0, g_frame_h = 0;
bool g_arena_fresh = false;  // zero the arena once after (re)allocation

std::string roi_file_tag(const std::string& name) {
    std::string out;
    for (char c : name)
        out += (std::isalnum((unsigned char)c) || c == '_' || c == '-') ? c : '_';
    return out;
}

// Per-ROI derived layout; computed once per arm_frame from the config.
struct RoiLayout {
    int npix = 0;
    uint32_t rec_base = 0, rt_base = 0;
};

std::vector<RoiLayout> compute_layout(int K, uint32_t frame_w, uint32_t frame_h) {
    std::vector<RoiLayout> lay(g_cfg.rois.size());
    uint32_t rec_cursor = kHdrWords + (uint32_t)g_cfg.rois.size() * kRoiWords;
    for (size_t r = 0; r < g_cfg.rois.size(); r++) {
        const TriDumpRoi& roi = g_cfg.rois[r];
        const int64_t w = roi.x1 - roi.x0, h = roi.y1 - roi.y0;
        if (w <= 0 || h <= 0)
            throw std::runtime_error("engine_tri_dump: ROI '" + roi.name +
                                     "' has an empty rect");
        if (roi.x0 < 0 || roi.y0 < 0 || roi.x1 > (int)frame_w ||
            roi.y1 > (int)frame_h)
            throw std::runtime_error("engine_tri_dump: ROI '" + roi.name +
                                     "' exceeds the frame " +
                                     std::to_string(frame_w) + "x" +
                                     std::to_string(frame_h));
        if (!roi.mask.empty() && roi.mask.size() != (size_t)w * h)
            throw std::runtime_error("engine_tri_dump: ROI '" + roi.name +
                                     "' mask size != rect area");
        lay[r].npix = (int)(w * h);
        lay[r].rec_base = rec_cursor;
        rec_cursor += (uint32_t)lay[r].npix * (uint32_t)K * kRecWords;
    }
    for (size_t r = 0; r < g_cfg.rois.size(); r++) {
        lay[r].rt_base = rec_cursor;
        rec_cursor += (uint32_t)lay[r].npix * kRtWords;
    }
    return lay;
}

void write_manifest(const std::vector<uint32_t>& h,
                    const std::vector<RoiLayout>& lay,
                    const std::filesystem::path& dir) {
    const uint32_t n_rois = h[3];
    std::ofstream f(dir / "dump_manifest.json");
    if (!f)
        throw std::runtime_error("engine_tri_dump: cannot write manifest in " +
                                 dir.string());
    f << "{\n";
    f << "  \"magic\": \"0x" << std::hex << h[0] << std::dec << "\",\n";
    f << "  \"version\": " << h[1] << ",\n";
    f << "  \"K\": " << h[2] << ",\n";
    f << "  \"width\": " << h[4] << ",\n";
    f << "  \"height\": " << h[5] << ",\n";
    f << "  \"arena_words\": " << h[6] << ",\n";
    f << "  \"meta\": [";
    for (size_t i = 0; i < g_cfg.meta.size(); i++) {
        if (i) f << ", ";
        // JSON-escape the payload lines (quotes/backslashes only; the harness
        // feeds paths + flag strings).
        std::string esc;
        for (char c : g_cfg.meta[i]) {
            if (c == '"' || c == '\\') esc += '\\';
            esc += c;
        }
        f << "\"" << esc << "\"";
    }
    f << "],\n";
    f << "  \"rois\": [\n";
    for (uint32_t r = 0; r < n_rois; r++) {
        const uint32_t* ro = h.data() + kHdrWords + r * kRoiWords;
        // Per-pixel scan for the record stats (cheap: npix words apart).
        int64_t n_records = 0, max_contrib = 0;
        const uint32_t rt_base = ro[6];
        for (int p = 0; p < lay[r].npix; p++) {
            const uint32_t* rt = h.data() + rt_base + (uint32_t)p * kRtWords;
            n_records += rt[1];
            if ((int64_t)rt[0] > max_contrib) max_contrib = rt[0];
        }
        f << "    {\"name\": \"" << g_cfg.rois[r].name << "\""
          << ", \"rect\": [" << ro[0] << ", " << ro[1] << ", " << ro[2]
          << ", " << ro[3] << "]"
          << ", \"npix\": " << lay[r].npix
          << ", \"overflow_pixels\": " << ro[7]
          << ", \"records\": " << n_records
          << ", \"max_contrib\": " << max_contrib << "}";
        f << (r + 1 < n_rois ? ",\n" : "\n");
    }
    f << "  ]\n}\n";
}

}  // namespace

TriangleFwdDumpDesc g_triangle_fwd_dump;

void engine_tri_dump_configure(const TriDumpConfig& cfg) {
    if (cfg.K < 1)
        throw std::runtime_error("engine_tri_dump: K must be >= 1");
    if (cfg.rois.empty())
        throw std::runtime_error("engine_tri_dump: no ROIs configured");
    for (size_t i = 0; i < cfg.rois.size(); i++)
        for (size_t j = i + 1; j < cfg.rois.size(); j++)
            if (cfg.rois[i].name == cfg.rois[j].name)
                throw std::runtime_error("engine_tri_dump: duplicate ROI name '" +
                                         cfg.rois[i].name + "'");
    g_cfg = cfg;
    g_enabled = true;
}

bool engine_tri_dump_enabled() { return g_enabled; }

void engine_tri_dump_arm_frame(uint32_t width, uint32_t height) {
    if (!g_enabled) {
        g_triangle_fwd_dump.arena = 0;
        return;
    }
    const int K = g_cfg.K;
    std::vector<RoiLayout> lay = compute_layout(K, width, height);

    uint32_t total = kHdrWords + (uint32_t)g_cfg.rois.size() * kRoiWords;
    for (const RoiLayout& l : lay) {
        total += (uint32_t)l.npix * (uint32_t)K * kRecWords;
        total += (uint32_t)l.npix * kRtWords;
    }
    if ((uint32_t)g_arena.size() != total) {
        g_arena.resize_dynamic(VramCategory::Other, "debug.tri_dump", total);
        g_arena_fresh = true;
    }
    if (!g_arena.data_ptr())
        throw std::runtime_error("engine_tri_dump: arena allocation failed");
    if (g_arena_fresh) {
        g_arena.zero();
        g_arena_fresh = false;
    }

    // Header fill (host) + per-ROI table; overflow counters reset per frame.
    std::vector<uint32_t> hdr(kHdrWords + (uint32_t)g_cfg.rois.size() * kRoiWords, 0u);
    hdr[0] = kMagic;
    hdr[1] = kVersion;
    hdr[2] = (uint32_t)K;
    hdr[3] = (uint32_t)g_cfg.rois.size();
    hdr[4] = width;
    hdr[5] = height;
    hdr[6] = total;
    for (size_t r = 0; r < g_cfg.rois.size(); r++) {
        uint32_t* ro = hdr.data() + kHdrWords + (uint32_t)r * kRoiWords;
        const TriDumpRoi& roi = g_cfg.rois[r];
        ro[0] = (uint32_t)roi.x0;
        ro[1] = (uint32_t)roi.y0;
        ro[2] = (uint32_t)roi.x1;
        ro[3] = (uint32_t)roi.y1;
        ro[4] = (uint32_t)lay[r].npix;
        ro[5] = lay[r].rec_base;
        ro[6] = lay[r].rt_base;
        ro[7] = 0;  // overflow counter (shader InterlockedAdd target)
    }
    backend::memcpy_sync(g_arena.data_ptr(), hdr.data(), hdr.size() * sizeof(uint32_t),
                         backend::MemcpyKind::HostToDevice);
    g_frame_w = width;
    g_frame_h = height;
    g_triangle_fwd_dump.arena = (uint64_t)g_arena.data_ptr();
}

void engine_tri_dump_write(const std::string& dir_str) {
    if (!g_enabled || !g_arena.data_ptr() || g_frame_w == 0)
        throw std::runtime_error("engine_tri_dump: write() before a configured frame");
    const int K = g_cfg.K;
    std::vector<RoiLayout> lay = compute_layout(K, g_frame_w, g_frame_h);
    const uint32_t total = g_arena.size();

    std::vector<uint32_t> h(total);
    backend::memcpy_sync(h.data(), g_arena.data_ptr(), total * sizeof(uint32_t),
                         backend::MemcpyKind::DeviceToHost);
    if (h[0] != kMagic || h[1] != kVersion)
        throw std::runtime_error("engine_tri_dump: arena header magic/version mismatch");

    namespace fs = std::filesystem;
    std::error_code ec;
    fs::create_directories(dir_str, ec);
    if (ec)
        throw std::runtime_error("engine_tri_dump: cannot create " + dir_str + ": " +
                                 ec.message());
    const fs::path dir = dir_str;

    write_manifest(h, lay, dir);

    for (size_t r = 0; r < g_cfg.rois.size(); r++) {
        const TriDumpRoi& roi = g_cfg.rois[r];
        const RoiLayout& l = lay[r];
        const std::string tag = roi_file_tag(roi.name);

        // Fixed-stride binary: [npix u32][K u32] then npix x (kRtWords +
        // K*kRecWords) words. Uns stored record slots stay zero (arena zeroed).
        const std::string bin_path = (dir / ("roi_" + tag + ".bin")).string();
        std::ofstream bin(bin_path, std::ios::binary);
        if (!bin)
            throw std::runtime_error("engine_tri_dump: cannot write " + bin_path);
        const uint32_t hdr2[2] = {(uint32_t)l.npix, (uint32_t)K};
        bin.write(reinterpret_cast<const char*>(hdr2), sizeof(hdr2));
        const uint32_t stride = kRtWords + (uint32_t)K * kRecWords;
        std::vector<uint32_t> blk(stride);
        for (int px = 0; px < l.npix; px++) {
            const uint32_t* rt = h.data() + l.rt_base + (uint32_t)px * kRtWords;
            const uint32_t* rec = h.data() + l.rec_base + (uint32_t)px * (uint32_t)K * kRecWords;
            std::memcpy(blk.data(), rt, kRtWords * sizeof(uint32_t));
            std::memcpy(blk.data() + kRtWords, rec, stride - kRtWords > 0
                                                       ? (stride - kRtWords) * sizeof(uint32_t)
                                                       : 0);
            bin.write(reinterpret_cast<const char*>(blk.data()), stride * sizeof(uint32_t));
        }

        // Per-pixel summary JSONL (gate/forensics quick-look without the bin).
        std::ofstream jl(dir / ("roi_" + tag + ".jsonl"));
        if (!jl)
            throw std::runtime_error("engine_tri_dump: cannot write jsonl for " + roi.name);
        jl.precision(9);
        const int rw = roi.x1 - roi.x0;
        auto f32 = [](uint32_t bits) {
            float f;
            std::memcpy(&f, &bits, sizeof(f));
            return f;
        };
        for (int px = 0; px < l.npix; px++) {
            const uint32_t* rt = h.data() + l.rt_base + (uint32_t)px * kRtWords;
            const int py = roi.y0 + px / rw;
            const int pxx = roi.x0 + px % rw;
            jl << "{\"px\": " << pxx << ", \"py\": " << py << ", \"n\": " << rt[0]
               << ", \"ns\": " << rt[1] << ", \"ovf\": " << rt[2] << ", \"T\": "
               << f32(rt[3]) << ", \"rgb\": [" << f32(rt[4]) << ", " << f32(rt[5])
               << ", " << f32(rt[6]) << "]}\n";
        }

        // Mask sidecar (mask ROIs only): uint8, row-major within the rect.
        if (!roi.mask.empty()) {
            std::ofstream mk((dir / ("roi_" + tag + "_mask.bin")).string(),
                             std::ios::binary);
            if (!mk)
                throw std::runtime_error("engine_tri_dump: cannot write mask for " +
                                         roi.name);
            mk.write(reinterpret_cast<const char*>(roi.mask.data()),
                     (std::streamsize)roi.mask.size());
        }
    }
    std::fprintf(stderr, "engine_tri_dump: wrote %zu ROI dumps to %s\n",
                 g_cfg.rois.size(), dir_str.c_str());
}

void engine_tri_dump_deactivate() {
    g_triangle_fwd_dump.arena = 0;
    g_enabled = false;
    g_cfg = TriDumpConfig();
    g_arena = DeviceVector<uint32_t>();
    g_frame_w = g_frame_h = 0;
    g_arena_fresh = false;
}
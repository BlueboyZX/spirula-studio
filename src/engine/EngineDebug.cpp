// Debug instrumentation implementation (ts-debug-instrumentation branch).
// See EngineDebug.h for the design. Engine-level C++ only: host-side ID
// table + JSONL event log + strided world sampling + snapshot orchestration.
// The snapshot PLY writer itself lives in EngineCheckpoint.cpp (TS-6 export
// path); the app-side ROI/metrics orchestration lives in src/app/
// DebugInstrument.cpp.

#include "engine/EngineDebug.h"

#include "engine/Engine.h"
#include "engine/EngineCommon.h"
#include "engine/EngineInternal.h"
#include "engine/EngineState.h"
#include "core/Sha256.h"

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <filesystem>
#include <fstream>
#include <stdexcept>
#include <vector>

// Global scope, matching the engine API convention (see EngineDebug.h).
namespace {

bool g_enabled = false;
std::string g_dir;
std::ofstream g_events;
int64_t g_events_since_flush = 0;

std::vector<int64_t> g_ids;  // row -> stable ID, -1 = none
int64_t g_next_id = 0;
int64_t g_n_split = 0;
int64_t g_n_terminate = 0;

// The event log is the lineage backbone: flush often enough that a crash
// loses at most this many events, rarely enough that a 1M-splat run's
// thousands-of-events-per-round throughput is not dominated by syscalls.
constexpr int64_t kEventFlushEvery = 4096;

void json_float(std::ostream& os, double v) {
    // %.9g round-trips float32 exactly and stays compact.
    char buf[32];
    std::snprintf(buf, sizeof buf, "%.9g", v);
    os << buf;
}

void events_flush() {
    if (g_events.is_open()) g_events.flush();
    g_events_since_flush = 0;
}

void events_write() {
    if (++g_events_since_flush >= kEventFlushEvery) events_flush();
}

}  // namespace

void engine_debug_configure(const EngineDebugConfig& cfg) {
    // Full reset: a re-configure (e.g. a second session in one process)
    // starts from a clean ID table and a fresh log.
    g_enabled = false;
    g_ids.clear();
    g_next_id = 0;
    g_n_split = 0;
    g_n_terminate = 0;
    g_events_since_flush = 0;
    if (g_events.is_open()) g_events.close();
    if (cfg.dir.empty()) return;  // empty dir = disabled

    namespace fs = std::filesystem;
    std::error_code ec;
    fs::create_directories(cfg.dir, ec);
    if (ec)
        throw std::runtime_error("engine_debug_configure: cannot create " +
                                 cfg.dir + ": " + ec.message());
    g_dir = cfg.dir;
    const fs::path log_path = fs::path(g_dir) / "densify_events.jsonl";
    g_events.open(log_path, std::ios::out | std::ios::trunc);
    if (!g_events)
        throw std::runtime_error("engine_debug_configure: cannot open " +
                                 log_path.string());
    g_enabled = true;
}

bool engine_debug_enabled() { return g_enabled; }

void engine_debug_ids_assign(int64_t n) {
    if (n < 0) return;
    if ((int64_t)g_ids.size() < n) {
        const int64_t old = (int64_t)g_ids.size();
        g_ids.resize((size_t)n, -1);
        // Only brand-new rows get an ID here; a retired row (-1) keeps its
        // retirement until a child is born there (engine_debug_log_split).
        for (int64_t i = old; i < n; ++i) g_ids[(size_t)i] = g_next_id++;
    }
}

int64_t engine_debug_id_at(int64_t row) {
    if (row < 0 || (size_t)row >= g_ids.size()) return -1;
    return g_ids[(size_t)row];
}

void engine_debug_log_split(int64_t iter, const char* path,
                            int64_t parent_row, int64_t child_row, int corner,
                            bool degenerate, bool parent_medial,
                            const float* parent_mean, const float* parent_scale,
                            const float* child_mean, const float* child_scale) {
    if (!g_enabled) return;
    // Grow the ID table if the child row is new (the "add" path appends
    // tail rows beyond the previous cur).
    if ((int64_t)g_ids.size() <= child_row)
        g_ids.resize((size_t)child_row + 1, -1);
    // A parent that was terminated before this event (degenerate case only:
    // relocate always reuses every dead row, so add can only sample a
    // terminated parent when relocate was skipped entirely) logs -1.
    const int64_t parent_id = engine_debug_id_at(parent_row);
    // The child is a new triangle: it gets a fresh ID regardless of what the
    // row held before (a relocated dead row's old ID was retired by the
    // terminate hook at mark time).
    const int64_t child_id = g_next_id++;
    g_ids[(size_t)child_row] = child_id;
    ++g_n_split;

    g_events << R"({"iter":)" << iter
             << R"(,"type":"split","path":")" << path
             << R"(","parent":)" << parent_id
             << R"(,"child":)" << child_id
             << R"(,"corner":)" << corner
             << R"(,"degenerate":)" << (degenerate ? "true" : "false")
             << R"(,"parent_medial":)" << (parent_medial ? "true" : "false")
             << R"(,"dpos":[)";
    json_float(g_events, (double)child_mean[0] - (double)parent_mean[0]);
    g_events << ',';
    json_float(g_events, (double)child_mean[1] - (double)parent_mean[1]);
    g_events << ',';
    json_float(g_events, (double)child_mean[2] - (double)parent_mean[2]);
    g_events << R"(],"dscl":[)";
    json_float(g_events, (double)child_scale[0] - (double)parent_scale[0]);
    g_events << ',';
    json_float(g_events, (double)child_scale[1] - (double)parent_scale[1]);
    g_events << ',';
    json_float(g_events, (double)child_scale[2] - (double)parent_scale[2]);
    // Opacity (hardness) and colour (ch/dc/sh) are carried verbatim from the
    // parent by _engine_densify_triangle -- zero deltas by construction.
    g_events << R"(],"dopacity":0.0,"dcolor":[0.0,0.0,0.0]})" << '\n';
    events_write();
}

void engine_debug_log_terminate(int64_t iter, int64_t row, const char* reason) {
    if (!g_enabled) return;
    const int64_t id = engine_debug_id_at(row);
    if (id < 0) return;  // already retired / never assigned
    g_ids[(size_t)row] = -1;
    ++g_n_terminate;
    g_events << R"({"iter":)" << iter
             << R"(,"type":"terminate","id":)" << id
             << R"(,"reason":")" << reason << R"("})" << '\n';
    events_write();
}

void engine_debug_event_counts(int64_t& n_split, int64_t& n_terminate) {
    n_split = g_n_split;
    n_terminate = g_n_terminate;
}

void engine_debug_sample_world(int64_t max_samples, EngineDebugWorldSample& out) {
    out = EngineDebugWorldSample{};
    if (!g_enabled) return;
    const auto& w = engine().world;
    const int64_t n = engine().cur_num_splats;
    if (n <= 0) return;
    const int64_t stride = max_samples > 0
        ? std::max<int64_t>(1, (n + max_samples - 1) / max_samples)
        : 1;

    // Full-tensor D2H (mirrors _tri_read_rows in EngineDensify.cpp), then a
    // deterministic strided gather on the host.
    std::vector<float3> means((size_t)n);
    std::vector<float3> dc((size_t)n);
    const int64_t ch_cols = w.ch_coeffs.size<1>();
    std::vector<float3> ch((size_t)n * (size_t)ch_cols);
    backend::memcpy_sync(means.data(), w.means.data_ptr(),
                         (size_t)n * sizeof(float3), backend::MemcpyKind::DeviceToHost);
    backend::memcpy_sync(dc.data(), w.features_dc.data_ptr(),
                         (size_t)n * sizeof(float3), backend::MemcpyKind::DeviceToHost);
    backend::memcpy_sync(ch.data(), w.ch_coeffs.data_ptr(),
                         (size_t)n * (size_t)ch_cols * sizeof(float3),
                         backend::MemcpyKind::DeviceToHost);

    const int64_t k = (n + stride - 1) / stride;  // sampled row count
    out.stride = stride;
    out.means.resize((size_t)k * 3);
    out.dc.resize((size_t)k * 3);
    out.ch.resize((size_t)k * 6);
    // float3 = {x, y, z}; &v.x + c yields component c (CUDA-layout POD).
    for (int64_t i = 0, j = 0; i < n; i += stride, ++j) {
        for (int c = 0; c < 3; ++c) {
            out.means[(size_t)j * 3 + (size_t)c] = (&means[(size_t)i].x)[c];
            out.dc[(size_t)j * 3 + (size_t)c] = (&dc[(size_t)i].x)[c];
        }
        for (int64_t x = 0; x < ch_cols; ++x)
            for (int c = 0; c < 3; ++c)
                out.ch[(size_t)j * 6 + (size_t)x * 3 + (size_t)c] =
                    (&ch[(size_t)i * (size_t)ch_cols + (size_t)x].x)[c];
    }
}

void engine_debug_snapshot(int64_t iter) {
    if (!g_enabled) return;
    namespace fs = std::filesystem;
    const fs::path dir = fs::path(g_dir) / "snapshots";
    std::error_code ec;
    fs::create_directories(dir, ec);
    if (ec)
        throw std::runtime_error("engine_debug_snapshot: cannot create " +
                                 dir.string() + ": " + ec.message());

    char stem[64];
    std::snprintf(stem, sizeof stem, "splat_%06lld", (long long)iter);
    const fs::path ply_path = dir / (std::string(stem) + ".ply");
    const fs::path ids_path = dir / (std::string(stem) + ".ids.bin");

    engine_debug_write_snapshot_ply(ply_path.string());

    // ID sidecar: int64[row] = stable ID, -1 = no live ID. Row i of the PLY
    // is world row i (faithful mode keeps every row, in order).
    const int64_t n = engine().cur_num_splats;
    {
        std::ofstream ids(ids_path.string(), std::ios::binary | std::ios::trunc);
        if (!ids)
            throw std::runtime_error("engine_debug_snapshot: cannot open " +
                                     ids_path.string());
        for (int64_t i = 0; i < n; ++i) {
            const int64_t id = engine_debug_id_at(i);
            ids.write(reinterpret_cast<const char*>(&id), sizeof id);
        }
        ids.close();
        if (!ids)
            throw std::runtime_error("engine_debug_snapshot: sidecar write "
                                     "failed for " + ids_path.string());
    }

    const std::string sha_ply = spirula::sha256_file(ply_path.string());
    const std::string sha_ids = spirula::sha256_file(ids_path.string());
    std::ofstream manifest(fs::path(g_dir) / "snapshots_manifest.jsonl",
                           std::ios::out | std::ios::app);
    if (!manifest)
        throw std::runtime_error("engine_debug_snapshot: cannot open manifest");
    manifest << R"({"iter":)" << iter
             << R"(,"splat_count":)" << n
             << R"(,"ply":")" << ply_path.filename().string()
             << R"(","ids":")" << ids_path.filename().string()
             << R"(","sha256":")" << sha_ply
             << R"(","sha256_ids":")" << sha_ids << R"("})" << '\n';
    manifest.flush();

    // Snapshot boundaries are natural lineage checkpoints: flush the event
    // log so every event predating a snapshot is on disk with it.
    events_flush();
}

void engine_debug_end() {
    events_flush();
    if (g_events.is_open()) g_events.close();
    g_enabled = false;
}
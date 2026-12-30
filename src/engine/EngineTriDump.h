// Debug contributor dump for the triangle rasterizer (card t_a43bf628;
// ts-debug-instrumentation branch -- disposable, never merged). Per-ROI-pixel
// blend-stack arena: every contributor of every ROI pixel in composite order
// (splat id, order, alpha, evaluated rgb, barycentrics, interpolated ch,
// entry T/vis) + the raw accumulated rgb and final T. Default OFF,
// single-frame use. Arena word layout + file formats: engine/EngineTriDump.cpp
// (layout constants) and tools/debug/README.md (consumer contract).
#pragma once

#include <cstdint>
#include <string>
#include <vector>

struct TriDumpRoi {
    std::string name;
    int x0 = 0, y0 = 0, x1 = 0, y1 = 0;  // half-open rect, pixel space
    std::vector<unsigned char> mask;     // optional [(y1-y0)*(x1-x0)], >=128 inside
};

struct TriDumpConfig {
    int K = 32;  // record cap per pixel; overflow is counted, never silent
    std::vector<TriDumpRoi> rois;
    // Provenance lines carried verbatim into dump_manifest.json (ply path /
    // sha256 / camera flags...). Filled by the caller; never hardcoded.
    std::vector<std::string> meta;
};

// Validates + stores the config; throws on malformed input (fail loudly).
void engine_tri_dump_configure(const TriDumpConfig& cfg);

bool engine_tri_dump_enabled();

// Called by the engine forward on every triangle frame: arms the arena for a
// width x height render when configured (host fills the header, H2D upload,
// descriptor set), else disarms. Throws on allocation/validation failure.
void engine_tri_dump_arm_frame(uint32_t width, uint32_t height);

// D2H readback + per-ROI files into <dir> (dump_manifest.json, roi_<name>.bin,
// roi_<name>.jsonl, roi_<name>_mask.bin). Requires the frame's device work
// synchronized. Throws on failure; re-readable (does not consume state).
void engine_tri_dump_write(const std::string& dir);

// Disarms the descriptor and clears the config (idempotent).
void engine_tri_dump_deactivate();
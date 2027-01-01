#pragma once

// Spatial cube-size knob for triangle densification (card t_1b9fa053, branch
// ts-probe-cube-knob). Bins live splat centroids into absolute size^3 cells,
// computes each cell's mean world max-edge, and flags rows with
// me > multiple x cell mean. Actions (bitmask): SUBDIV steers the relocate
// draw onto flagged rows, REMOVE deletes flagged rows in cells with occupancy
// >= k, FUND_ADD steers the add draw onto survivors of removed cells.
// Engine-side helpers only; the thin hooks live in EngineDensify.cpp.
// See M:/Projects/spirula-quality/phase28/verdict_report.md for the probe
// this implements (records win over this comment).

#include "engine/EngineConfig.h"

#include <cstdint>
#include <vector>

namespace cube_knob {

// One refine round's binning result (host-side).
struct Binning {
    bool valid = false;          // the round binned (knob ON + sane inputs)
    int64_t cur = 0;             // rows seen
    int64_t n_alive = 0;
    int64_t n_flagged = 0;       // flagged rows among alive
    int64_t n_cells = 0;         // non-empty cells
    int64_t n_cells_ge_k = 0;    // non-empty cells with occupancy >= k
    // Occupancy histogram: {1}, {2-7}, {8-15}, {16-63}, {64-255}, {256+}.
    int64_t hist[6] = {0, 0, 0, 0, 0, 0};
    float lo[3] = {0.0f, 0.0f, 0.0f};   // robust-core bounds (p5)
    float hi[3] = {0.0f, 0.0f, 0.0f};   // robust-core bounds (p95)
    std::vector<char> flagged;          // [cur]; 1 = flagged (alive rows)
    std::vector<int64_t> cell_of;       // [cur]; cell index, -1 when dead
    std::vector<int64_t> cell_idx;      // ascending non-empty cell indices
    std::vector<int64_t> cell_count;    // parallel to cell_idx
    std::vector<float> cell_mean;       // parallel; mean world max-edge
};

// A removal decision over rows [0, cur): keep = the ascending survivors,
// old_to_new maps surviving rows to new indices (-1 when removed).
struct RemovalPlan {
    std::vector<int64_t> keep;         // ascending surviving old indices
    std::vector<int64_t> old_to_new;   // [cur]; -1 for removed rows
    std::vector<int64_t> removed;      // ascending removed old indices
    std::vector<int64_t> removed_cells; // unique cells that held removals
    int64_t new_cur = 0;
    bool fired = false;
};

// The removal set: flagged AND alive AND cell occupancy >= k, ascending.
// max_frac caps |R| as a fraction of n_alive (safety; 0 = no cap).
std::vector<int64_t> removal_set(const Binning& b, const std::vector<int64_t>& alive,
                                 int k, double max_frac);

// Plan the compaction for `rem` over rows [0, cur). Pure bookkeeping; no
// state touched. `cell_of` (nullable) fills removed_cells for the add draw.
RemovalPlan plan_removal(int64_t cur, const std::vector<int64_t>& rem,
                         const int64_t* cell_of = nullptr);

// Whether the row permutation can be carried: quantized optimizer state and
// quantized world values pack rows into blocks whose bounds do not survive a
// permutation, so removal must not fire on a quantized run.
bool state_carryable();

// Drop the per-run binning cache (robust-core bounds, one-shot warnings).
// Called at each run's first refine round so a new dataset re-derives them.
void reset_run();

// Apply `plan`: permute the host geometry vectors in place and carry every
// index-consumed device array through the permutation. Returns false when a
// quantized state blocks the carry (nothing is modified then).
bool apply_removal(int64_t cur, std::vector<float3>& means, std::vector<float4>& quats,
                   std::vector<float3>& scales, std::vector<float2>& hard,
                   const RemovalPlan& plan);

// Run the binning pass: me = world max-edge per row, absolute size cells over
// robust-core bounds (p5/p95 of alive centroids, once per run), flag
// me > multiple x cell mean. False + one log line on invalid inputs.
bool bin(int step, const DensifyConfig& cfg, int64_t cur, const float* means,
         const float* quats, const float* scales, const int64_t* alive,
         int64_t n_alive, Binning& out);

}  // namespace cube_knob
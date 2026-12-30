// Debug instrumentation for the triangle-splat training loop (card
// t_0d2ff222; ts-debug-instrumentation branch -- disposable, never merged).
// Design rationale: the card's comments. In short:
// - stable IDs: host-side int64 row->ID table; assigned at seeding and at
//   every densify birth, retired at terminate (never resurrected).
// - event log: JSONL split/terminate lines, stable parent->child IDs +
//   pre-split parameter deltas (the lineage backbone).
// - snapshots: faithful full-state splat PLY (every row, unfiltered) +
//   int64 ID sidecar + sha256 manifest; round-trips the TS-6 reader.
// No-op unless engine_debug_configure() ran.
#pragma once

#include <cstdint>
#include <string>
#include <vector>

// Global scope: Engine.h declares the engine_* surface namespace-free, and
// the hook call sites (EngineDensify.cpp, EngineCheckpoint.cpp) are too.

struct EngineDebugConfig {
    std::string dir;             // output dir; created on configure
    int64_t sample_stride = 0;   // 0 = auto (cap the per-step sample count)
};

struct EngineDebugWorldSample {
    // Strided host-side samples of the live world tensors. means/dc are
    // [k*3] floats, ch is [k*6]; k = number of samples actually taken.
    int64_t stride = 0;
    std::vector<float> means;
    std::vector<float> dc;
    std::vector<float> ch;
};

// Creates <dir>, opens <dir>/densify_events.jsonl (append) + the manifest.
// Throws on failure -- instrumentation must never fail silently.
// sample_stride = 0 keeps per-step sampling near max_samples_per_step.
void engine_debug_configure(const EngineDebugConfig& cfg);

// True once configure() succeeded and before end(). Every hook below is a
// no-op when false, so the default-OFF path costs one bool load.
bool engine_debug_enabled();

// Flushes + closes the event log. Idempotent; safe to call any time.
void engine_debug_end();

// Grows the ID table to n rows; rows without an ID yet (index >= previous
// size) get the next free ID. Retired rows (-1) are NOT resurrected -- a
// row's ID is only re-assigned when a child is born there.
void engine_debug_ids_assign(int64_t n);

// ID of row `row` (-1 when out of range or retired). Defined since the
// instrumentation suite; declared for the contrast-cap key-cache integrity
// check (card t_94b7ab29).
int64_t engine_debug_id_at(int64_t row);

// Split event: child_row born as corner `corner` (0..2) of parent_row.
// degenerate = child inherited the parent's row; parent_medial = the parent's
// row was replaced in place this round. Param pointers may alias live arrays.
void engine_debug_log_split(int64_t step, const char* kind,
                            int64_t parent_row, int64_t child_row, int corner,
                            bool degenerate, bool parent_medial,
                            const float* parent_p, const float* parent_s,
                            const float* child_p, const float* child_s);

// Terminate event: row `row` was marked dead at `step`.
void engine_debug_log_terminate(int64_t step, int64_t row, const char* reason);

// Faithful full-state splat PLY (every row, unfiltered; defined in
// EngineCheckpoint.cpp) + int64 ID sidecar + sha256 manifest. The caller
// must hold the engine mutex (the training loop does).
void engine_debug_snapshot(int64_t step);

// Snapshot PLY writer; defined in EngineCheckpoint.cpp (write_ply is
// TU-local there). Called by engine_debug_snapshot.
void engine_debug_write_snapshot_ply(const std::string& path);

// Strided D2H sample of the live world tensors for host-side ROI stats.
// Caller must hold the engine mutex.
void engine_debug_sample_world(int64_t max_samples, EngineDebugWorldSample& out);

// Cumulative split/terminate event counts since configure().
void engine_debug_event_counts(int64_t& n_split, int64_t& n_terminate);
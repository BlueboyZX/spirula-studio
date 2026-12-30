// App-side orchestrator for the debug instrumentation suite (card
// t_0d2ff222; ts-debug-instrumentation branch -- disposable, never merged).
// TrainerCore wiring (no-ops unless cfg.debug_instrument): begin() once from
// setup_engine_steps after seeding, step() once per completed iteration,
// end() on the way out of train_steps. The engine-level half lives in
// engine/EngineDebug.h. Output dir = cfg.debug_instrument_dir, else
// <run output>/debug; ROI specs/camera are runtime input -- no hardcoded
// paths. Design rationale: the card's comments.
#pragma once

#include <cstdint>
#include <map>
#include <mutex>
#include <string>

#include "config/TrainConfig.h"

namespace spirula {

// Configures EngineDebug, parses ROI specs/camera, opens <dir>/metrics.jsonl
// (+ roi_stats.jsonl when ROIs given). Throws on malformed specs -- fail
// loudly at startup, never silently drop instrumentation.
void debug_instrument_begin(const TrainConfig& cfg, const std::string& run_out_dir);

// One call per completed iteration: metrics line, ROI stats line (when
// configured), snapshot schedule (every 250 through 5k, every 1000 after).
// engine_mutex is taken only around the device work.
void debug_instrument_step(int64_t completed, std::mutex& engine_mutex,
                           const std::map<std::string, float>& losses,
                           int64_t splats);

// Flushes + closes the logs. Idempotent.
void debug_instrument_end();

}  // namespace spirula
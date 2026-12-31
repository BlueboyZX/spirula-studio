// Scale-floor steering for the seat coverage hole (card t_10637500; branch
// ts-probe-scale-opacity -- disposable, never merged). In-volume sub-slat
// splats get a bounded per-round log-space scale ramp toward the one-slat
// target (0.04 world). Volume: CoverageSteer's frozen DEF-A test (reused).
// Knobs: SS_SCALE_OPACITY_STEER* env (spirula::env); unset = structurally OFF.
#pragma once

#include <cstdint>

// Global scope: matches the engine_* surface convention (see CoverageSteer.h).

// Parses + validates the SS_SCALE_OPACITY_STEER* knobs on first call; throws
// on invalid values (fail-fast). True only when the master gate is set.
bool scale_opacity_steer_enabled();

// sf: past late_frac * stop_step, grow the log-scale rows (stride 3, densify
// layout) of in-volume sub-slat splats (max_edge < edge) toward the one-slat
// target: per-round factor <= 1 + grow, hard ceiling cap. Before the dead mask.
void scale_opacity_steer_ramp(int step, int64_t cur, int64_t stop_step,
                              const float* means, const float* quats,
                              float* scales);
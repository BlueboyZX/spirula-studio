// Coverage-aware densification steering (card t_521cadb2; branch
// ts-probe-coverage-fix -- disposable, never merged). Seat-volume region
// priority (pre-approved fallback 1: the engine visit counters read all-zero
// in this recipe, so visibility is not extractable at densify time): cf gives
// splats inside the frozen DEF-A seat volume a densify draw boost; sp ramps
// the hardness logits of sub-feature splats in that volume late in training.
// Volume: phase14 seat_volume_geom.json (triangulated, view-independent).
// Knobs: SS_COVERAGE_STEER* env (spirula::env); unset = structurally OFF.
#pragma once

#include <cstdint>

// Global scope: matches the engine_* surface convention (see ContrastCap.h).

// Parses + validates the SS_COVERAGE_STEER* knobs on first call; throws on
// invalid values (fail-fast). True only when the master gate is set.
bool coverage_steer_enabled();

// cf mode: probs[i] *= boost for rows whose mean is inside the DEF-A seat
// volume (radius x rad). means stride 3 (densify layout).
void coverage_steer_boost_probs(int step, int64_t cur, const float* means,
                                float* probs);

// sp mode: past late_frac * stop_step, ramp the hardness logit
// (hard_x[i*hard_stride], in/out) by op_rate per round toward op_cap for
// in-volume rows under the feature-scale edge. Call before the dead mask
// (floater-band escape).
void coverage_steer_ramp_hardness(int step, int64_t cur, int64_t stop_step,
                                  const float* means, const float* quats,
                                  const float* scales, float* hard_x,
                                  int64_t hard_stride);

// Frozen DEF-A membership test, exported for sibling modules (probe-4
// reuse, no geometry fork). rad = module state (default 1.0 = exact DEF-A).
bool coverage_steer_in_seat_volume(const float* mean);
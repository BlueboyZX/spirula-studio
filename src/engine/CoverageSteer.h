// Coverage-aware densification steering (card t_521cadb2; branch
// ts-probe-coverage-fix -- disposable, never merged). cf: visible splats in
// under-populated grid cells or below the feature-scale edge get their
// densify draw weight boosted; sp: visible sub-feature splats get a bounded
// late hardness-logit ramp. Knobs: SS_COVERAGE_STEER* env (spirula::env);
// unset = structurally OFF, every hook a no-op behind one bool load.
// Rationale + receipts: docs/notes/coverage-steer-probe.md.
#pragma once

#include <cstdint>

// Global scope: matches the engine_* surface convention (see ContrastCap.h).

// Parses + validates the SS_COVERAGE_STEER* knobs on first call; throws on
// invalid values (fail-fast). True only when the master gate is set.
bool coverage_steer_enabled();

// cf mode: probs[i] *= boost for visible rows in under-populated grid cells
// or under the feature-scale edge. means/quats/scales stride 3/4/3; visit =
// packed counters (null = no visibility data, round skipped + logged once).
void coverage_steer_boost_probs(int step, int64_t cur, const float* means,
                                const float* quats, const float* scales,
                                float* probs, const uint32_t* visit);

// sp mode: past late_frac * stop_step, ramp the hardness logit
// (hard_x[i*hard_stride], in/out) by op_rate per round toward op_cap for
// visible sub-feature rows. Call before the dead mask (floater-band escape).
void coverage_steer_ramp_hardness(int step, int64_t cur, int64_t stop_step,
                                  const float* means, const float* quats,
                                  const float* scales, float* hard_x,
                                  int64_t hard_stride, const uint32_t* visit);
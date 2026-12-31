// Cluster-anchored void seeding (card t_6385f208; branch
// ts-probe-cluster-seed -- disposable, never merged). The seat footprint
// is a population void the cluster-adjacent densification bypasses
// (phase18). seed: boost the draw weight of splats adjacent to the fp
// void, before both sampling channels. ramp (MODE=both): the probe-4
// bounded log-scale ramp gated to the seeded set -- the bridging combo.
// Volume: CoverageSteer's DEF-A test (reused) + fp-box distance
// (phase17/18 convention). Knobs: SS_CLUSTER_SEED_STEER* env; unset =
// structurally OFF.
#pragma once

#include <cstdint>

// Global scope: matches the engine_* surface convention (see CoverageSteer.h).

// Parses + validates the SS_CLUSTER_SEED_STEER* knobs on first call; throws
// on invalid values (fail-fast). True only when the master gate is set.
bool cluster_seed_steer_enabled();

// seed lever: probs[i] *= boost for void-adjacent rows (inside DEF-A,
// within seed_rad of the fp box; 0 inside). Call after the probs loop,
// before both sampling channels read probs (the CoverageSteer cf spot).
void cluster_seed_steer_boost_probs(int step, int64_t cur, const float* means,
                                    float* probs);

// ramp lever (MODE=both): past ramp_late * stop_step, grow the log-scale
// rows of void-adjacent sub-slat rows (max_edge < ramp_edge) toward the
// one-slat target: per-round <= 1 + grow, hard ceiling ramp_cap.
void cluster_seed_steer_ramp_scales(int step, int64_t cur, int64_t stop_step,
                                    const float* means, const float* quats,
                                    float* scales);
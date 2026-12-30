// GT contrast-keyed extent cap for triangle-splat training (card
// t_94b7ab29; ts-probe-contrast-cap -- disposable, never merged).
// Per-splat screen-size cap gated on m2_range: GT luminance max-min inside
// the splat's footprint at the poses_bounds row-0 camera (probe_c_phase1.py
// mirror). G1: key > T -> cap R x slat; G2: R_eff ramps [c_lo, c_hi].
// NaN key -> no fire -> untouched. kSlatNorm = 0.5*13.158/1200 (fx cancels
// when fx <= W). Cache: row-indexed key + ID stamp, full pass per refine
// round (staleness <= 1 round). OFF = no-op behind one bool load; full
// conventions + receipts: phase13 smoke.
#pragma once

#include <cstdint>
#include <string>

// Global scope: matches the engine_* surface convention (see EngineDebug.h).

// Loads + validates the GT key source (poses_bounds row 0 + paired image:
// gt_image empty = first sorted file under <data>/<image_dir>) and stores
// the gate params. Throws on any failure; call once before training.
void contrast_cap_configure(const std::string& data_dir,
                            const std::string& image_dir,
                            const std::string& gt_image,
                            const std::string& mode,
                            float ratio, float threshold,
                            float c_lo, float c_hi, float r_lo, float r_hi);

// True once configure() succeeded. Every hook below is a no-op when false,
// so the default-OFF path costs one bool load (EngineDebug discipline).
bool contrast_cap_enabled();

// Recomputes every row's key from its current geometry (means stride 3,
// quats stride 4, scales stride 3 -- the densify layouts). Caller holds
// the engine mutex; the cache grows with cur.
void contrast_cap_refresh(int64_t cur, const float* means, const float* quats,
                          const float* scales);

// Per-row effective clip limit: base_limit when OFF or the key does not
// fire; min(base_limit, kSlatNorm * R_eff) when it does. Counts fires
// (contrast_cap_round_stats); throws on a stamp<->ID integrity violation.
float contrast_cap_effective_limit(int64_t row, float base_limit);

// Round stats for telemetry: measured rows, fires since the last refresh,
// key percentiles p10/p50/p90 over measured keys, last refresh duration.
// Resets the fire counter.
void contrast_cap_round_stats(int64_t& measured, int64_t& fired,
                              double& p10, double& p50, double& p90,
                              double& refresh_ms);

// Cache bytes currently allocated (key + stamp arrays).
int64_t contrast_cap_cache_bytes();
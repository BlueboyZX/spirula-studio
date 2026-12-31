# Coverage-steer densification probe — design memo (probe-3, card t_521cadb2)

Branch `ts-probe-coverage-fix` @ 874ab48b (ts-probe-contrast-cap). PROBE ONLY:
closed verdict taxonomy, measured negatives first-class, no adoption, no
fix-completion claim (in-visor verification is Master's, always).

This file is the card-mandated P0 design memo (AGENTS.md: long rationale lives
in docs/notes/). Zero code impact; the implementation stays inside the card's
file family (see Wiring below).

## 1. Receipts the design answers to (DIAG-SEAT, phase14)

- Seat hole: see-through gap in the bench seat band at theta 100-120 deg
  (worst 120); PRE-EXISTING across eras and runs; real in soup geometry.
- MECHANISM=MIXED: (a) seat-centre UNDER-ALLOCATION / LOW-GRADIENT primary
  ~55% — seat share of densification collapses 0.00176 -> 0.00018 over iter
  250-6000 while the scene grows 100k -> 1M; (b) partial bicycle OCCLUSION
  secondary ~25% (frustum-visible 156/194 = 80.4% — not rare-view); (c) late
  small/semi-transparent splats = direct see-through cause ~20% (fill 177 ->
  2978 at iter 6000-9000 coincides progressive-resolution-full; partial
  anneal -25% -> final 2467).
- Seat splats are SUB-SLAT and SEMI-TRANSPARENT: 73.7% below one slat width,
  median 5.85 px vs 13.158 px slat; world scales 0.004-0.009 vs slat width
  ~0.04; opacity logit p50 0 (sigmoid 0.5). The seat is under-covered, not
  empty (dbgB carries MORE splats, same hole) -> size/coverage limit + local
  gap. CAP-INTERACTION=NEUTRAL: cap stays OFF throughout this probe.
- Seat centre (triangulated, view-independent): C=(0.7474, 1.1352, 0.0191).

Triangle-branch allocation mechanics (EngineDensify.cpp, `_engine_densify_
triangle`): split/relocate parents are drawn multinomial over
`probs[i] = sigmoid(annealed hardness) * max_world_edge`. The seat's splats
are mid-opacity and small, so their draw weight is structurally low while the
scene densifies 10x around them — the receipts' allocation collapse is exactly
this draw starving. That draw is the lever both variants below pull.

## 2. Variant choice

**A1 (primary) = mandate variant (b), coverage-floor priority ("cf" mode).**
Visible splats whose neighbourhood population or own extent falls below a
feature-scale floor get a densification-draw boost, so seat gaps stop starving
during main densification.

Why (b) over (a): the mandate's (a) wants per-splat visibility-weighted CREDIT
accumulation; the triangle branch has no credit accumulator to hook (allocation
is a pure per-round draw), so (a) would mean new state plus new semantics with
no precedent in this branch. (b) maps 1:1 onto the existing multinomial draw,
mirrors the eff_limit per-row hook discipline of the contrast-cap probe, and
its fire test uses signals that already exist host-side at refine time: the
means grid, the max world edge, and the visit counters. (b)'s extent term
directly encodes the receipts' size/coverage-limit finding (sub-slat splats).
Visibility is the visit counter (renders >= 1 over the run; the seat is 80%
frustum-visible per receipts, so its splats are rendered).

**A2 = mandate variant (c), sub-slat promotion ("sp" mode)** — visible splats
below the local feature scale get a bounded opacity-logit ramp late in
training. This attacks the direct see-through cause (small + semi-transparent
arrivals) and the partial-anneal loss (late floater-band kills), which A1's
allocation lever does not touch.

**A2 decision rule (pre-approved fallback 2):** if any kill criterion fires on
A1 (steering destabilises densification), A2 becomes a cf strength sweep
(weaker boost) instead of sp — the card is not abandoned. If A1 survives its
kill checks, A2 runs sp as designed.

Rejected: mandate (d) recipe-only early-resolution arm — zero code, but it
changes whole-run dynamics (confound stated in the mandate) and tests no
mechanism of the fix family; a strength sweep is the more informative reserve.

## 3. Mechanism spec

Both modes share one configure path and one hook site family inside the
triangle densify branch; both are refine-round-only and engine-side.

Visibility (both modes): `visit_renders(counter) > 0` (counter layout per
core/SplatVisitState.h / visit.slang: renders low 16 bits, unrendered streak
high 16 bits). If the visit buffer is not allocated, the round's steering is
skipped and logged once (never a silent guess).

**cf (A1).** Per refine round, after the probs loop:
1. Uniform grid over the means, cell size `cell`; per-cell population counts;
   median over non-empty cells.
2. Fire test per splat: visible AND (cell population < `pop_frac` x median
   OR max world edge < `edge`).
3. Fired splats: `probs[i] *= boost` (relocate and add draws both read the
   boosted probs; the draw stays multinomial, so the boost is a relative
   priority, not a guaranteed split).

**sp (A2).** Per refine round, before the dead/alive mask loop (so promoted
splats are judged against the floater band WITH their ramp — the anneal
partial-anneal receipts):
1. Fire test per splat: step >= `late_frac` x stop_step AND visible AND max
   world edge < `edge`.
2. Fired splats: hardness logit += `op_rate` per refine round, clamped at
   `op_cap` (bounded ramp; sigmoid(1.5) ~ 0.82 opacity).

Parameter defaults and their receipts derivation:

| env knob (SS_ prefix) | default | derivation |
|---|---|---|
| COVERAGE_STEER | off | master gate; unset = structurally OFF |
| COVERAGE_STEER_MODE | cf | cf / sp |
| COVERAGE_STEER_BOOST | 4.0 | cf draw multiplier; one order above the 10x seat share collapse, bounded so opaque large splats still outrank it |
| COVERAGE_STEER_CELL | 0.05 | world-units grid cell; ~1/7 of the seat slab major sigma (0.356) -> several cells per slab |
| COVERAGE_STEER_POP_FRAC | 0.25 | cell floor as fraction of median non-empty population |
| COVERAGE_STEER_EDGE | 0.02 | feature scale, world units: half the ~0.04 slat width; seat splats 0.004-0.009 fire, bench-normal ~0.04 does not |
| COVERAGE_STEER_LATE_FRAC | 0.3 | sp window opens at 0.3 x stop (iter 9000 of 30k) = the late-fill / anneal boundary on the snapshot curve |
| COVERAGE_STEER_OP_RATE | 0.05 | logit ramp per refine round |
| COVERAGE_STEER_OP_CAP | 1.5 | ramp ceiling (opacity ~0.82); bounded by construction |

## 4. Wiring decision — SS_ env vars, not TrainConfig X-macro flags

The card's file family lists TrainConfig.h for flags, but an X-macro field is
compile-coupled to the i18n catalog (TrainFields.h: a table field with no
catalog entry is a compile error), catalog edits are forbidden by the card,
and the config -> engine wiring lives in TrainerCore.cpp, also outside the
family. The in-scope wiring is therefore the repo's established experimental
knob pattern: SS_-prefixed environment variables read through spirula::env
(AGENTS.md repository conventions; EngineDensify.cpp already reads
SS_DENSIFY_SCORE_LOG / SS_DENSIFY_STATS_LOG / SS_VISIT_LOG the same way).
Configure throws loudly on invalid values (contrast-cap fail-fast precedent).
Default OFF is structural: no env var -> the enabled() check is one cached
bool and every hook block is skipped; no device reads, no host passes, zero
behaviour change (probe-2a OFF==baseline discipline). TrainConfig.h is left
untouched; the deviation from the scope table is stated here for the record.

Binary-identity check (G0): grep the feature string COVERAGE_STEER in
build_vulkan/spirula.exe — the env names are string literals in the module.

## 5. Telemetry

Configure echoes all knobs once. Per refine round (ON only):
`[coverage-steer] step=... mode=... rows=... vis=... fired=... fire=... cells=
... med_pop=...` plus mode-specific applied counts (cf: boosted draws; sp:
ramped rows, cap hits). Fire rate = fired/vis. Expected seat-population delta
vs A0 is an offline P3 analysis (phase14 DEF-A/B frozen seat geometry applied
to the new soups/snapshots), not engine telemetry.

## 6. Campaign layout (P2)

Three sequential arms, 30k iters, q7_main-matched recipe VERBATIM (probe-2b
campaign.sh flag set), cap OFF, debug instrumentation ON for every arm
(including A0 — in-campaign consistency + snapshot lifecycle traces for P3):
- A0 control: no SS_COVERAGE_STEER (structurally baseline). Reproduction check
  vs banked control frame metrics within the +-15% bench_union discipline.
- A1: SS_COVERAGE_STEER=1 (mode cf defaults).
- A2: sp per the decision rule above.
Kill criteria (stop remaining arms, report with receipts): canopy vivid >
1.25x control; PSNR drop > 0.5 dB vs A0; splats > 1.5x; seat metrics worse
than A0. GPU contention protocol: free-memory receipt before each arm
(probe-2b wait-loop pattern). Every train invocation: --disable-viewer 1
--keep-viewer-alive 0.

## 7. Verdict taxonomy (P4, closed)

COVERAGE-FIXED (hole closed at theta 100-120 on mask + tight-crop evidence
AND seat splats reach slat scale AND all guardrails pass) / PARTIAL (coverage
improves, hole not closed) / NO-GAIN / VOID (infrastructure failure).
Verification package = best arm's theta 105/120 splat + mesh renders ->
candidate for Master's in-visor check. The probe never declares a fix
complete. Measured negatives are first-class verdicts.

## 8. Pre-approved fallbacks carried

1. Per-splat visibility/gradient signal not extractable at densify time ->
   seat-volume-region priority using the phase14 DEF-A/B volumes as a region
   mask. (Not expected: all cf/sp signals are host-side at refine time; the
   G0 smoke verifies the visit counters are populated.)
2. Kill criteria fire on A1 -> A2 = cf strength sweep only (section 2).
3. GPU contention -> free-memory receipt protocol (section 6).

## 9. P1 addendum — fallback 1 ACTIVATED (G0 smoke findings)

The 7500-iter flag-ON smoke (G0) produced two findings that activate
fallback 1; the v2 mechanism below replaces the section-3 grid design.

**Finding 1 — visibility signal dead in this recipe.** The engine visit
counters (engine().optim.visit_counters, allocated at EngineOptim.cpp:413,
SplatVisitState bit layout) read ALL-ZERO at every refine round (steps
500-1000, >=100k rows each): `vis=0` in every cf telemetry line. The
write-path gating lives outside the card's file family (TrainerCore /
EngineOptim / kernel setup), so the signal is not extractable at densify
time within scope. The visibility term is dropped; region membership
replaces it.

**Finding 2 — grid overflow crash (fixed by removal).** The v1 uniform grid
computed `total = dims[0]*dims[1]*dims[2]` in int64; an outlier-mean round
overflowed the product to a wrapped value, the 16M-cell guard missed it, and
`g_counts.resize((size_t)total)` threw "vector too long" at step 1100. The
grid machinery is removed entirely in v2 (no allocation, no overflow
surface). Lesson recorded for receipts.

**v2 mechanism — seat-volume region priority (fallback 1, verbatim):**

- Region: the frozen DEF-A seat volume (phase14 seat_volume_geom.json —
  triangulated seat centre C=(0.7474, 1.1352, 0.0191), PCA axes, per-axis
  std). Membership mirrors p1_seat_volume.py exactly: |proj_major| <=
  rad x 1.0 x std_major, |proj_mid| <= rad x 1.0 x std_mid, |proj_minor|
  <= rad x 1.5 x std_minor, rad default 1.0 = exact DEF-A.
- cf: fire = in-volume -> probs[i] *= boost (draw-priority for the
  under-allocated region; the receipts' mechanism-(a) lever).
- sp: fire = in-volume AND max_edge < edge AND step >= late_frac x
  stop_step -> bounded hardness-logit ramp (the receipts' mechanism-(c)
  lever, sub-slat promotion).
- No visibility gate: DEF-A is view-independent; DIAG-SEAT's ~25%
  occlusion component means some boosted splats are bicycle-occluded from
  some views — bounded waste, kill criteria guard the outcome.

**Knob table delta** (overrides section 3): COVERAGE_STEER_CELL and
COVERAGE_STEER_POP_FRAC removed (grid gone); COVERAGE_STEER_RAD added
(default 1.0); COVERAGE_STEER_EDGE default 0.02 -> 0.04 = one slat width in
world units, receipts-faithful (q7 DEF-A tri_max_edge p50 0.0247, p75
0.0530; edge < 0.04 selects the sub-slat majority, 73.7% per phase14).
All other defaults unchanged. Telemetry lines: cf prints rows/in_vol/fire/
boost; sp prints rows/fired/applied/capped.
# Scale-opacity steer probe — design memo (probe-4, card t_10637500)

Branch `ts-probe-scale-opacity` @ 7d558eb8 (ts-probe-coverage-fix). PROBE ONLY:
closed verdict taxonomy, measured negatives first-class, no adoption, no
fix-completion claim (in-visor verification is Master's, always).

This file is the card-mandated P0 design memo (AGENTS.md: long rationale lives
in docs/notes/). Design brief: phase15 report + receipts (probe-3). The P0
recon produced one finding that changes the lever menu (section 1.2); it is
recorded here with receipts BEFORE the campaign, per the card's memo-changes
mechanism.

## 1. Receipts the design answers to

### 1.1 probe-3 verdict (phase15/report.md)

- Seat hole: see-through gap theta 100-120 deg (worst 120); PRE-EXISTING
  across eras (q3+q7+dbgB); persists under 3.8x seat population (cf +67%,
  sp +278%) — the hole is a SIZE/COVERAGE limit, not a population limit.
- Under the population surge the scale metrics landed exactly on dbgB's
  failure values: frac>=1slat@theta120 0.19 vs control 0.274; ext_p50
  5.2-5.4 px vs the 13.158 px slat; seat splats stay sub-slat.
- Seat centre C=(0.7474, 1.1352, 0.0191); DEF-A volume frozen (phase14
  seat_volume_geom.json; PCA box, rad 1.0 = exact DEF-A). One slat width =
  max_edge 0.04 world (receipts-faithful sub-slat threshold, probe-3 sp).
- Seat share collapse 0.0017 -> 0.00018 @iter 250-6000 is gradient-driven;
  densify-side levers move WHERE splats go, not WHETHER they reach feature
  scale. Densify-side family is closed (cf/sp not re-run — card out-of-scope).

### 1.2 P0 measurement-integrity finding (new receipts, banked soups)

probe-3's "opacity p50 0" (report §5 table; card baseline; DIAG-SEAT's
"semi-transparent splats", phase14 memo) measured a DEAD column:

- The soup PLY `opacity` property is `world.opacities` — the 3DGS column
  (EngineCheckpoint.cpp:253 `d.opacity = capture.view(s.world.opacities...)`,
  :431 `row[p++] = opacity[i]`). The triangle render path never reads it:
  rendered alpha = hardness.x x edge-coverage, capped 0.995
  (primitive_opaque_triangle.slang:71-83 `float o = hardness.x; return
  min(o * w, 0.995f)`; EngineState.h:119 "hardness (.x base opacity, .y
  edge-hardness exponent)"; docs/notes/triangle-splatting.md:83; the
  triangle PLY carries hardness_0/hardness_1 separately,
  EngineCheckpoint.cpp:436-437).
- Empirical check (frozen DEF-A geometry, phase11 venv; scripts banked at
  phase16/scripts/): the `opacity` column is dead seed data — 90.0% exactly
  0.0, remainder -2.197225, distribution byte-identical across a0/a2/q7
  (never trained: the triangle backward produces no gradient for it; never
  read: the rasterizer ignores it). The true column `hardness_0` = hardness.x:
  min 0.9999, max 1.0, mean 0.999907, 100% >= 0.99, scene-wide AND seat-wide,
  identical across a0/a1/a2/q7.
- Consequences: (1) every splat in the scene — the seat included — renders
  ~fully opaque where it exists; the see-through hole is PURE coverage: gaps
  between sub-slat splats. (2) probe-3's sp ramp (+0.05/round toward cap 1.5
  on hardness.x) ramped an already-saturated column; render-invisible via the
  0.995 cap and sigmoid saturation of the anneal remap — the "opacity-inert"
  conclusion held in effect, the mechanism story did not. (3) The card's
  lever (b) premise ("DIAG-SEAT: opacity p50 0 -> target 0.5") is
  invalidated: there is no opacity deficit; a ramp toward 0.5 would LOWER
  opacity — the wrong direction for a see-through hole.

## 2. Seam discovery (P0 recon, file:line)

Both levers the card contemplated live in the triangle densify branch's
host-side row buffers; NO backend file is needed (the backend-side
`ct_opacities` in src/backend/vulkan/kernels/Optimizer.cpp is the 3DGS
color-trust counter — inventory-only, not this seam):

- Row buffers: EngineDensify.cpp:656-659 `_tri_read_rows(cur, means, quats,
  scales, hard)` per refine round; implementations :254-287 map
  means/quats/scales/hardness to/from `world.means/quats/scales/hardness`
  (memcpy_sync D2H :263-270, H2D write-back :279-286 via `_tri_write_rows`
  at :953).
- Hook precedents: sp ramp :688-696 (before the dead/alive mask — "promotion
  is judged with it"); cf boost :758-764 (before both sampling channels).
  A ramp re-applies every refine round (refine_every=100, receipts: probe-3
  a2 log fires at steps 9000-29900).
- Opacity column identity: hardness.x = mapped base opacity; the anneal feed
  (EngineSetup.cpp:116-156, recipe `--anneal-enable 1`, campaign.sh:98) owns
  it per step: identity `raw += device - written` (:145-147) then remap
  `device = floor + (1-floor)*sigmoid(raw)` (:149-151); hardness.y is
  schedule-owned (:152). Per-step Adam updates the same column at
  cfg.lr_opacities (EngineOptim.cpp:954-961) and scales in the geometry
  pass (:896).
- Scale convention: LOG space (TriangleDensify.h:77-78 `exp(scale[0])`,
  :144-146 `log(sx)`; parked parameterization sz = scale.z -
  (scale.x+scale.y)/2). The established scale-manipulation precedent is the
  screen clip's log-space subtract: EngineDensify.cpp:557-559
  `scales.x/y/z -= lg` (MIRROR the shape: add, not multiply).
- Screen-clip interaction: the clip (EngineDensify.cpp:451+) fires on rows
  over `cfg.max_screen_size` (0.08 normalized screen radius); ramp-grown seat
  splats (~13 px at bench distance) sit far below the limit — no conflict.
  The clip runs BEFORE the hook (:669), so the ramp sees clipped scales.
- Membership reuse (card mandate): CoverageSteer.cpp's anonymous-namespace
  `in_seat_volume` (:66-75) is exported via a thin wrapper
  (`coverage_steer_in_seat_volume`) — the frozen DEF-A geometry is reused,
  not forked. rad = module state, default 1.0 = exact DEF-A (configured only
  when the SS_COVERAGE_STEER master gate is ON; probe-4 runs leave it at the
  frozen default).

## 3. Lever choice + A2 decision

**A1 (primary) = mandate lever (a), scale-floor ramp ("sf").** In-volume AND
sub-slat (max_edge < edge) splats get a bounded per-round log-space scale
ramp toward the one-slat target (0.04 world), late window, overshoot cap 2x
slat. This attacks the size ceiling directly — the verdict bars are scale
metrics (frac>=1slat, ext_p50), and probe-3 showed size is the binding
constraint.

**Lever (b) NOT implemented — premise invalidated by section 1.2 receipts.**
The opacity column is saturated (>= 0.9999 scene-wide); there is no deficit
to ramp and the card's 0.5 target is the wrong direction. This is the
scale-only branch of the card's A2 decision rule; the untested half is
declared in the verdict as a first-class measured negative (saturation
receipts), not a seam failure — the seam itself is fully reachable
(section 2).

**A2 = scale strength sweep** (card's scale-only branch: "scale strength
sweep OR scale+hardness compound"). Compound is rejected with receipts:
hardness.x is saturated (nothing to lift), hardness.y is schedule-owned
(EngineSetup.cpp:152 overwrites it every step), and probe-3 showed the
hardness side is scale-inert. The sweep's free dimension is the ramp rate:
A2 grows 0.50/round vs A1's 0.15 — rows reach the one-slat target in ~3
rounds instead of ~15, the strongest bounded form of the lever. If A2 also
fails to close the hole, the hole is not ramp-closable at any rate within
this mechanism (structural), which is the informative discrimination.

Pre-approved fallback 2 carried: if a kill criterion fires on A1 (ramp
destabilizes), A2 becomes the strength sweep anyway per the card — the
sweep IS the fallback shape; a weaker-rate variant (grow 0.05) is the
reserve if the fast form destabilizes.

## 4. Mechanism spec (sf mode)

Per refine round, after the contrast-cap refresh + screen clip, before the
dead/alive mask (sp-hook placement precedent — promotion and the probs draw
weight judge WITH the ramped geometry; the probs loop :738-757 reads the
ramped max_edge, and relocate/add children derive from ramped parent
geometry):

1. Fire test per row: `coverage_steer_in_seat_volume(mean)` AND finite
   `max_edge < edge` AND `step >= late_frac * stop_step`.
2. Fired row: `lg = min(log(1 + grow), log(cap / max_edge))` (per-round
   factor bounded by 1+grow; hard ceiling `cap` = 2x slat — vestigial at
   grow <= 0.5 since firing stops at `edge`, kept as the documented
   safety bound); `scales.x/y/z += lg` (clip-mirror log-space shape; the
   parked parameterization keeps sz invariant under a common shift, so the
   triangle grows uniformly — all edges scale by exp(lg), exact).
3. Persistence between rounds: the ramp re-applies every refine round;
   Adam's per-step scale drift (weak for low-contribution seat splats) is
   the only opposing force — the equilibrium is MEASURED by telemetry
   (section 6), not assumed. probe-3's sp precedent establishes that a
   per-round host write survives the round churn; the ramp's effect on
   rendered extent is this probe's hypothesis.
4. Non-finite max_edge rows: skipped (the mask handles dead rows; sp
   precedent :167).

Knob table (SS_ prefix via spirula::env; fail-fast validation, contrast-cap
precedent):

| env knob | default | derivation |
|---|---|---|
| SCALE_OPACITY_STEER | off | master gate; unset = structurally OFF |
| SCALE_OPACITY_STEER_EDGE | 0.04 | one slat width in world units (probe-3 sp, receipts-faithful); fire test `me < edge` |
| SCALE_OPACITY_STEER_LATE_FRAC | 0.3 | sp window precedent: opens 0.3 x stop (iter 9000 of 30k) |
| SCALE_OPACITY_STEER_GROW | 0.15 | per-round max_edge growth <= 1+grow; A1 default; A2 sweeps 0.50 |
| SCALE_OPACITY_STEER_CAP | 0.08 | overshoot ceiling = 2x slat (card lever spec); indicator bound A0 + 5 pp |

No RAD knob: membership reuses CoverageSteer's frozen DEF-A test (section
2). No MODE knob: single lever (section 3) — trimmed API per the /WX
discipline.

## 5. Wiring decision — SS_ env vars, not TrainConfig X-macro

Same decision and receipts as probe-3 (memo section 4): X-macro fields are
compile-coupled to the forbidden i18n catalog; the established experimental
knob pattern is SS_-prefixed env vars via spirula::env. Default OFF is
structural: no env var -> one cached bool, hook never called, no device
reads, no host pass, zero behaviour change (probe-3 G0 leg-2 pattern;
probe-2a OFF==baseline discipline). cmake/sources.txt globs cover
src/engine/*.cpp (lines 36/61) — the new module needs no registry edit.
TrainConfig.h untouched. Binary-identity check (G0): grep the feature
string SCALE_OPACITY_STEER in build_vulkan/spirula.exe — the env names are
string literals in the module.

## 6. Telemetry (G0 leg 5)

Configure echoes all knobs once. Per refine round (ON only):
`[scale-opacity-steer] step=... rows=... in_vol=... fired=... me_p50_before=
... me_p50_after=... over_cap_frac=...` — me_p50 = median max_edge over
FIRED rows before/after the ramp (the per-round in-volume scale delta the
card's telemetry leg requires; after = before x exp(lg), exact under
uniform growth), over_cap_frac = fraction of in-volume rows with max_edge
> cap (the overshoot indicator, reported per arm; P3 recomputes from the
soups). Expected seat-scale delta vs A0 is an offline P3 analysis (frozen
DEF-A geometry on the fresh soups), not engine telemetry.

## 7. Campaign layout (P2)

Three sequential arms, 30k iters, q7_main-matched recipe VERBATIM (probe-3
campaign.sh flag set), cap OFF, debug instrumentation ON for every arm
(in-campaign consistency + snapshot lifecycle traces for P3):

- A0 control: no SS_SCALE_OPACITY_STEER (structurally baseline). Expect
  defA ~1256 +- variance (cross-run seat variance 1256-2620 is real),
  frac>=1slat ~0.27, ext_p50 ~6.2 px. Reproduction check vs the banked
  control within the +-15% bench_union discipline.
- A1: SS_SCALE_OPACITY_STEER=1 (grow 0.15 defaults).
- A2: SS_SCALE_OPACITY_STEER=1 SS_SCALE_OPACITY_STEER_GROW=0.5 (strength
  sweep, section 3).

Kill criteria vs A0 (card, criterion-4 pre-resolved): canopy vivid > 1.25x
control; PSNR drop > 0.5 dB; splats > 1.5x; seat SCALE metrics
(frac>=1slat@theta120, ext_p50@theta120) materially worse than A0 -> fires.
Count-only regression with scale improved does NOT fire (the probe's
hypothesis is scale). Overshoot indicator bound = A0 + 5 pp. GPU
contention protocol: free-memory receipt before each arm (probe-3 wait-loop
pattern). Every train invocation: --disable-viewer 1 --keep-viewer-alive 0.

## 8. Verdict taxonomy (P4, closed) — bars UNCHANGED

Pre-registered bars stand (card): COVERAGE-FIXED requires the hole closed at
theta=105 AND theta=120 (mask + tight-crop evidence: no see-through
background) AND frac>=1slat@theta120 >= 0.40 AND ext_p50@theta120 >= 8.0 px
AND all guardrails pass. PARTIAL = scale or coverage improves, hole not
closed. NO-GAIN = levers fire (telemetry) but neither scale nor hole moves —
first-class. VOID = infrastructure failure. No bar change is proposed: the
bars are scale/hole/guardrail-based; the invalidated opacity target was a
diagnostic, not a bar. The report carries a first-class measurement-
integrity section (1.2) alongside the verdict. Verification package = best
arm's theta 105/120 splat renders + 3-arm tight-crop composite (mesh
renders if budget allows — probe-3 shipped splat-only, stated). The probe
never declares a fix complete; in-visor confirmation is Master's.

## 9. Pre-approved fallbacks carried

1. One-lever-only reachability -> run the reachable lever, declare the
   untested half. (Reached via receipts, not seam failure: the opacity half
   is declared untested-with-receipts, section 3.)
2. Kill criteria fire on A1 -> strength-sweep-only A2 (section 3: the sweep
   IS the fallback; weaker-rate reserve noted).
3. GPU contention -> free-memory receipt protocol (section 7).

## 10. Honesty notes

- The measurement-integrity finding corrects a probe-3/DIAG-SEAT receipt;
  the correction is reported with the banked-soup evidence and does not
  retroactively invalidate probe-3's hole-persistence receipts (tight-crop
  evidence stands on its own).
- Wide/downsampled render passes are NOT trustworthy for hole claims —
  tight crops + masks bind (phase14 protocol).
- The rainbow bench-slat streaks in renders are the known TS pathology
  (honesty rule), not probe artifacts.
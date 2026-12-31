# Cluster-seed-steer probe — P0 orientation memo (card t_6385f208)

Branch `ts-probe-cluster-seed` off `ts-probe-scale-opacity` @ `4f35554d`
(HEAD verified before branching; tree clean). Disposable probe branch —
never merged. **Probe card, NOT a fix-completion claim** (Master's standing
rule: in-visor verification gates the hole verdict).

Family: phase14 (DIAG-SEAT) → phase15 (probe-3 coverage-fix, PARTIAL) →
phase16 (probe-4 scale-opacity, PARTIAL) → phase17 (hole-forensics) →
phase18 (starvation diagnostic, approved #493) → **phase19 (this card)**.

## 1. Seam inventory (read at P0, file:line)

### EngineDensify.cpp — the densify function `_engine_densify_triangle` (:627)
- Hook-init block: `cs_on` / `so_on` at **:674-677** (inside `refine_round`).
- sp ramp (CoverageSteer): **:694-700**, before the dead mask.
- sf ramp (ScaleOpacitySteer): **:704-709**, before the dead mask.
- probs loop (credit formula): **:748-770** — `probs[i] = sigmoid((hx−f)/(1−f))·me`,
  `me` = max pairwise vertex distance of `verts_from_row`.
- cf boost (CoverageSteer): **:771-777**, after probs, **before both sampling
  channels read them** — the precedent position for a sampling-share lever.
- relocate sampling: **:788** (`sample_multinomial(probs_alive...)`);
  relocate child writes: **:824-853** (corner children into dead slots;
  degenerate child inherits the parent row).
- add sampling: **:879** (`sample_multinomial(probs, cur, n_gs...)`);
  add child writes: **:916-944** (corner children into new tail rows).
- Parent geometry writes (medial): relocate **:855-869**, add **:945-959**.

### TriangleDensify.h — placement is deterministic
- `split4` (**:153-178**): medial + 3 corner children are a deterministic
  function of the parent triangle's vertices. Corner-child centroid offset
  from the parent mean = `(2a − b − c)/6` (derived), bounded by the parent's
  max edge — **no randomness, no host-controlled position freedom**.
- `sample_multinomial` (**:183-205**): the only sampling channel; consumes
  `probs` (all-zero CDF → uniform fallback).

### Precedents (INVENTORY-ONLY, mirrored not edited)
- `CoverageSteer.{h,cpp}`: SS_ env pattern (`spirula::env` / `env_on`,
  fail-fast `configure()`, per-round stderr telemetry), frozen seat-volume
  constants with provenance comments, `coverage_steer_in_seat_volume()`
  exported for sibling reuse (probe-4 precedent — works standalone: struct
  default `rad=1.0` = exact DEF-A even when CoverageSteer itself is OFF).
- `ScaleOpacitySteer.{h,cpp}`: bounded log-space scale ramp pattern
  (`lg = min(log(1+grow), log(cap/me))`, common shift keeps sz invariant,
  hard ceiling), `late_frac` gate vs `stop_step`, median telemetry.
- `cmake/sources.txt`: `src/engine/*.cpp` is globbed in BOTH `[cuda]` (:36)
  and `[portable]` (:61) lists — **no registry edit needed** for the new
  module (verified at P0).

### Geometry banks (read-only refs)
- `phase14/analysis/seat_volume_geom.json`: seat center C, PCA axes/std,
  DEF-A membership (mirrored verbatim in CoverageSteer.cpp:38-47).
- `phase18/scripts/p3_dynamics.py` `regions()` (**:90-100**): fp box =
  `|proj_major| ≤ 0.12, |proj_mid| ≤ 0.12, |proj_minor| ≤ THICK(=1.5·std_minor)`;
  band = DEF-A & ~fp. This memo's distance convention mirrors it exactly.

## 2. Band → footprint gap measurement (phase19/scripts/p0_gap_probe.py)

Tooling validation: q7 era reproduces banked counts EXACT — DEF-A 1420,
n_fp 19, ρ_fp 0.0718 (phase18 §2); dbgB era: n_fp 28, ρ 0.0609, band 2439
(phase18 §4.3). Receipts: `phase19/analysis/p0_gap_probe.json`,
`phase19/logs/p0_gap_probe.log`.

| quantity | q7 | dbgB final |
|---|---|---|
| min band→box distance | 0.00057 | 0.00072 |
| band→box p50 | 0.1717 | 0.1431 |
| band within 0.04 (1 slat) | 52 (3.7%) | 39 (1.6%) |
| band within 0.08 (2 slats) | 131 (9.4%) | 544 (22.3%) |
| band within 0.12 | 216 (15.4%) | 970 (39.8%) |
| band max_edge p50 (step/gen) | 0.0242 | 0.0216 |
| gens to box center @ band me_p50 | 4.96 | 5.55 |
| fp max_edge p50 (void remnant) | 0.1134 | 0.1223 |

**Reading — can boundary-born splats physically reach the void?**
Contact exists (band splats touch the box, min ≈ 0.0006-0.0007), and a
corner child of a boundary-band parent is born within ~me of the box edge.
But (i) the near-boundary population is small (39-52 splats within one
slat; 131-544 within two), (ii) the per-generation step is sub-slat
(me_p50 0.022-0.024 vs box half-width 0.12 → ~5-5.6 generations of
*perfect* inward ratcheting to reach the box center), and (iii) phase18
measured the ratchet failing at scale (31 footprint births of 3,821,008;
fp pop 4-28 across the run). **Boundary seeding can place splats at the
void edge; it cannot bridge the 0.24-wide void by itself** — consistent
with the card's mechanism statement, now measured on banked geometry.

## 3. a3 feasibility verdict: **INFRA-BOUND** (dropped with receipt)

1. **Placement determinism (source):** both channels write children only
   at `split4` corner positions (EngineDensify.cpp:824-853 relocate,
   :916-944 add); corner centroids are deterministic functions of the
   parent triangle (TriangleDensify.h:153-178). No host-reachable position
   freedom exists outside parent-corner geometry.
2. **Detection seam exists, output channel does not:** `means[]` is
   host-side each refine round (:660 `_tri_read_rows`; phase18 §4.6
   confirmed host-reachability), so spatial-density gap detection is
   computable — but its ONLY host-reachable output channel is the sampling
   weights (`probs`), i.e. the a1 mechanism. A "gap-detector placement"
   implemented through sampling is a1 with a dynamic weight function —
   refuted standalone by the card's dead-ends (§4: void-seeding alone =
   probe-3 a1) and by probe-3's measurement (placement moves WHERE, not
   WHETHER).
3. **Physical reach (measured §2):** bridging needs ~5+ coordinated
   sub-slat generations; measured ratchet failure (phase18).
4. **True gap-filling placement** = non-cluster-adjacent births =
   relocate-architecture rewrite = **out of scope** (card SCOPE).

Per the pre-approved fallback ("INFRA-BOUND → drop a3 with receipt"),
**the campaign runs a0/a1/a2 only**. Do NOT force a3.

## 4. Arm design (decisions locked at P0)

Membership ("void-adjacent"): splat distance to the fp box (PCA frame,
frozen phase14/18 constants, DEF-A gate via `coverage_steer_in_seat_volume`
reuse) ≤ radius.

- **a0 — control** (no lever; master gate structurally OFF). Reproduction
  gate per card: PSNR within ±0.2 dB of 22.10 AND hole present θ=105/120,
  else STOP (pre-approved fallback).
- **a1 — cluster-anchored sampling boost** (`MODE=seed`): `probs *= BOOST`
  for void-adjacent members, applied at the cf-hook position (before both
  sampling channels). Defaults: **BOOST=32**, **SEED_RAD=0.08** (2 slats —
  measured target set 131/544 splats; 0.04 is too small to move sampling
  mass, 0.12 reaches a full box-width out and stops being "adjacent").
  Expected PARTIAL (pre-registered; placement-alone is a measured dead
  end) — its value is the a1-vs-a2 contrast.
- **a2 — a1 + gated scale ramp** (`MODE=both`): the a1 boost PLUS a
  probe-4-parameterization bounded log-scale ramp gated to the
  void-adjacent/seeded set: **RAMP_RAD=0.12** (seed ring + one slat of
  child-landing slack), EDGE=0.04, GROW=0.15, CAP=0.08, LATE=0.3 (probe-4
  defaults). Ramp at the sf-hook position (before the dead mask), boost at
  the cf position. The bridging combination — the arm carrying the new
  information.
- **a3 — DROPPED, INFRA-BOUND** (§3).

Env knobs (SS_ pattern, NOT TrainConfig X-macro):
`SS_CLUSTER_SEED_STEER` (master), `_MODE` (seed|both), `_BOOST`,
`_SEED_RAD`, `_RAMP_RAD`, `_RAMP_EDGE`, `_RAMP_GROW`, `_RAMP_CAP`,
`_RAMP_LATE`. Fail-fast validation; unset = structurally OFF (lever OFF ≡
baseline). Feature string `CLUSTER_SEED_STEER` in binary (identity grep).

## 5. Build / gates / campaign plan

- Build: `build_develop.bash`, WERROR=ON, zero NEW warnings (baseline-
  normalized). Binary identity by feature-string grep, never mtime
  (shared-build-dir trap: probe-4's SCALE_OPACITY_STEER binary lives in
  `build_vulkan/`).
- Gates: lever OFF ≡ baseline smoke; 7500-iter smoke rc=0 per implemented
  arm; G0 renderer byte-reproduction (`e5c2155f…`, q7 θ=105) before any
  arm comparison; a0 reproduction gate before a1/a2.
- Campaign: 30k iters/arm, q7_main-matched config (phase16 campaign.sh
  recipe verbatim), cap OFF, dataset path resolved ONLY inside phase19/
  script configs; GPU free-memory receipt ≥ 2500 MiB per arm; every train
  invocation `--disable-viewer 1 --keep-viewer-alive 0`.
- Bank: `phase19/` (runs/arms/logs/analysis/renders/scripts) + sha256
  manifests (LF-safe).
## P3 verdict addendum (2026-12-31, card t_6385f208)

Campaign complete (3x30k arms, all rc=0; G0 renderer gate PASS both
legs -- rebuilt harness byte-reproduces e5c2155f... EXACT). Verdicts
are CANDIDATES pending Master's in-visor verification (standing rule):

- a0 (control/null): CONTROL REPRODUCED -- PSNR avg25 22.1945 (22.10
  +/-0.2), hole present (rho@0.12 0.1878, below bar at every sweep
  scale).
- a1 (direct-claim, seed boost x32 @ rad 0.08): PARTIAL -- rho@0.12
  0.3390 over the 0.25 bar (primary E; below at E=0.08), footprint
  pop 3.2x control (48->155), lifecycle floor not crossed, hole
  structurally present at th=105. Expected shape (placement-alone
  refuted by probe-3).
- a2 (direct-claim, seed + ramp): PARTIAL -- rho@0.12 1.4727 (5.9x
  bar, stable across the E-sweep), footprint pop 7.1x a1 / 23x
  control (1107), lifecycle floor CROSSED + sustained (2/7/197/1107),
  hole structurally present at th=105 (marginally least open; best-
  covered seat at th=120).
- Combo (a2 vs a1): scale-ramp-adds-bridging on the density channel
  (rho 4.34x, pop 7.14x, floor crossed only by a2). Caveat: the 2D
  structural channel has NOT confirmed hole closure at th=105 --
  density-vs-structural divergence reported honestly (bank report
  §4); Master's in-visor check is the arbiter.
- a3: INFRA-BOUND (dropped with receipt, §3 above).

Kill checks: bench streaks DOWN on both arms (bench_union 4108 ->
3178/3177 at th=161.5); PSNR |delta| <= 0.049 dB; canopy_vivid a2
1.083x a0 (side observation, below the 1.25x bar, disclosed with
numbers). Bank: M:/Projects/spirula-quality/phase19/ (report.md +
receipts.md + 496-file sha256 manifest). Verification package:
tight crops th=105/120 + composite (phase19/renders/).

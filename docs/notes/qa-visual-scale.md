# Visual-scale QA pre-screen

Why this exists: in the QUAL-5/QUAL-6 cycles the dB ledger and a
far-huge tail statistic both read "fine" while the renders still showed
unacceptable large triangles and green-shifted highlights -- "0.000% far-huge
but eyes say no". The misses shared one shape: the defect lived in the
*visible* class (mid-size splats in the top third of the frame, near
white-highlight regions), not in the tail the old gates counted. This note
banks the numeric pre-screen that must pass before any render package goes
to in-visor verification.

## The three metrics

All three are computed from the checkpoint PLY plus fixed QA cameras (a
GT-viewpoint camera and an orbit camera at the frame the reviewer actually
looks at), mirroring the engine's own projection and screen-radius math
(`TriangleDensify.h`: tight projected-bbox spans, `rad = 0.5 * max(dx/min(fx,
W), dy/min(fy, H))`).

1. **Screen-extent px at QA cameras.** Fraction of visible splats whose
   projected extent exceeds 50 / 100 / 180 px. At the QA orbit intrinsics
   (fx = 1150, 1280x720) 180 px is about a quarter of the frame height --
   the scale band the eye reads as "canopy blob" rather than detail.
2. **Top-third visible-huge fraction.** Same cameras; top third = centroid
   v < H/3; fraction of `rad > 0.078` (the ~180 px band at QA orbit
   intrinsics). This is the region-weighted version of metric 1 and the one
   that caught the QUAL-6 regression the plain far-huge % missed.
3. **White-pixel counts in frame regions.** A white mask (luminance > 0.55,
   saturation < 0.18) inside the subject box, counted and channel-stats'd on
   the GT photo and on every rendered frame. This is the highlight-fidelity
   metric: white tubes must stay white, not drift green or purple.

Plus, for any screen-size-clip change, a **C1 fire/escape accounting**: at
the configured limit, compare the true (unclamped) projected extent against
the image-clamped extent the packed AABB path decodes. `escape = true >
limit and clamped <= limit` is the class a clamped-input clip structurally
cannot fire on. An unclamp-parity fix must drive the escape count toward
zero; receipts report both counts before and after.

## Tooling

The scripts live in the quality-analysis workspace outside the repo (paths
in the QUAL wave cards and the wiki, never committed here):

- `p3_analysis.py` -- the metric definitions above, transcribed from the
  engine's projection and SH-color paths (phase 6; read-only precedent).
- `q7_receipt_metrics.py` -- the wave-2 wrapper: diffs two checkpoints on
  all three metrics at both QA cameras, plus coverage (centroid-stamp IoU
  against a rendered GT-view frame, sky-hole fraction in the top band) and
  tube-region expected-RGB from the splat side.
- `parse_metrics.py` -- training-log metric extraction (metrics log tail =
  mean over the eval window, not the last eval).
- `tri_render_harness` (`build_harness.sh`) -- stills at chosen cameras and
  the full orbit sweep; frames go to a FRESH directory per build, old frame
  dirs are never touched.

Run the analysis scripts with a python that has numpy + pillow; the harness
builds against the fork checkout.

## Checklist (numeric pre-screen, before in-visor verification)

1. Train the run; parse the log: PSNR/SSIM/LPIPS matrix + the determinism
   twin spread (same config twice; a delta inside the twin spread is noise).
2. Run the size-check script on the checkpoint PLY at both QA cameras;
   compare against the anchor table below. Flag any regression in
   `>180 px %` or top-third visible-huge % that the fix was supposed to move
   down.
3. Render harness stills (GT viewpoint + good orbit angles) and the full
   orbit; run the frame-region white counts on the rendered frames and
   compare with the GT photo reference.
4. Label every artifact with its source checkpoint + build + era. The
   QUAL-6 lesson: the attached "evidence" image turned out to be pixel-
   identical to an OLD build's frame -- provenance first, diagnosis second.
5. Only after 1-4 pass (or the deltas are explained) does the package go to
   in-visor verification. Eyes still decide; the pre-screen just stops the
   obvious misses from reaching them.

## Anchor values (bicycle, 30k, fixed era)

Reproduced exactly by `q7_receipt_metrics.py` run as q5-vs-q5 (self-check):

| quantity (orbit-658 camera)        | q3 era  | q5    |
|------------------------------------|---------|-------|
| % extent > 180 px                  | 34.49   | 2.60 (n=18,431) |
| top-third visible-huge % (rad>.078)| 34.93   | 1.86  |
| top-third visible-huge n           | 56,895  | 5,795 |
| C1 escape @ limit 0.3 (n / %)      | --      | 3,110 / 88.9 |
| GT camera % extent > 180 px        | --      | 8.36  |
| GT camera top-third visible-huge % | --      | 3.22  |

Predicted escape class at the triangle-scoped 0.08 limit (q5 geometry):
orbit-658 12,427 of 17,904 true-over-limit splats (69.4%); GT camera
7,919 of 12,230 (64.8%). A successful unclamp-parity build should show the
training-log `clip-unclamped` counters catching this class and the
post-training escape numbers collapsing toward zero.

## Caveats

- A tighter screen-size limit can legitimately LOWER PSNR while raising
  visual quality: the old near-white oversized fill was accidentally
  flattering the ledger (QUAL-4 section 4.4). Judge on the visual-scale
  metrics, the stills, and the reviewer's eyes -- report dB honestly
  including any drop.
- Tighter limits can widen coverage holes (fewer oversized splats to paper
  over gaps). Account for them numerically (the coverage block above);
  "not improved" in the delta notes is an accepted state when the visual
  scale gain is real.
- The reference implementation's 0.3 limit is a loose floater backstop by
  design -- the visible class sits below it there too. A triangle-scoped
  tighter limit deviates from the reference on purpose; document the
  deviation wherever the value is set (PR-honesty requirement).
# Triangle splatting: the opaque-triangle primitive (port design notes)

`--primitive triangle` would train opaque triangle splats — the maintainer's own
Python-era implementation (branch `251016-triangle-splatting`, merged to master
2025-11-08 as `142559a0`) — on the native C++/Slang engine. That implementation
was never carried through the native rewrite and was deleted from master in
mid-2026. These notes reconstruct what it did, map every registration point it
must occupy in the native tree, and plan the port subsystem by subsystem. They
are the design authority for the triangle-port work; the port completes the
maintainer's own migration rather than introducing a foreign primitive.

Status: **partially implemented.** The triangle primitive trains end-to-end
natively (Vulkan; CUDA forward), exports a triangle-tagged splat PLY and feeds
`spirula mesh` through TriangleSoup, the OpaqueStrategy annealing schedule is
implemented as the opt-in `anneal_enable` setting (TS-5c) and now maps the
learned raw logit through the reference's sigmoid curve —
`floor + (1−floor)·σ(logit)` (QUAL-3; TS-5c deviation 1 resolved; checkpoints
record the parameterization as `triangle_opacity_format` in state.json) — and
the densification port is implemented as the opt-out `triangle_densify_enable`
setting (TS-5b, default ON): midpoint subdivision + MCMC relocation + geometry
freeze + triangle MCMC noise, host-side, with attribute carry; OFF reproduces
the fixed seed count. Under `--speed` levels the triangle keeps the level's
run length but not the short-run compression bundle — its densify schedule is
absolute-step against the run's own horizon, so compression churns the cap
early (QUAL-2; see [quality campaign](#quality-campaign-cadence--inherited-recipe-audit)).
The Gauss-Newton Hessian diagonal remains **design
only** (second-order optimizer workstream) — see the port plan below.

## Citation convention

Two trees are referenced.

- **Native** citations (`src/...`, `viewer/...`, `tools/...`, `docs/...`) point
  at the current tree.
- **Python-era** citations point at files that exist only in git history, on
  `origin/dev-mid2026` (tip `61417d5f`, 2026-05-06), under `spirulae_splat/...`
  and `scripts/export_ply_triangle.py`. They were removed from master by
  `dabd91f0` (2026-05-24) and `cf2bc545` (2026-06-03). Read any of them with
  `git show origin/dev-mid2026:<path>`. This directory is excluded from
  `tools/check_comments.sh` precisely so a design note can cite code that is no
  longer in the tree.

## Port source

The six files that carry the implementation, with the line counts at
`origin/dev-mid2026` (the last *working* state — see [intent](#intent-deprecation-or-incomplete-migration)):

| file (dev-mid2026 path) | lines | role |
|---|---|---|
| `spirulae_splat/splat/cuda/csrc/PrimitiveOpaqueTriangle.cuh` | 764 | world/screen/render-output rows, projection + VJP wrappers |
| `spirulae_splat/splat/cuda/csrc/Projection.opaque_triangle.cu` | 130 | libtorch hetero projection fwd/bwd bindings |
| `spirulae_splat/splat/cuda/slang/primitive_opaque_triangle.slang` | 428 | screen-space projection, antialias, alpha fast/precise |
| `spirulae_splat/splat/cuda/slang/primitive_opaque_triangle_eval3d.slang` | 337 | eval3d ray-space projection, alpha, colour, sorting depth |
| `spirulae_splat/strategy/opaque.py` | 349 | `OpaqueStrategy`: opacity/hardness schedules, relocate, densify |
| `scripts/export_ply_triangle.py` | 154 | soup → mesh PLY (verts, faces, normals, vertex colours) |

Master's own later edits to `PrimitiveOpaqueTriangle.cuh` were produced by
`334ad9f1 "major primitive refactoring (not working yet)"` and
`cec3eb1b "... (half working)"` (2026-05-09/10) — the primitive was left broken
mid-refactor, which is why `dev-mid2026` is the reference state, not master.

Commit lineage (all reachable from master): `8df64ea6` prepare refactor →
`5b031f7f` opaque triangle primitive → `32fbad7d` training MVP → `2e9657d8`
working training → `a0f84e3b`/`5aa8b473`/`77fe3aee` densification + opacity
tuning → `86a8fd56` pruning → `d92d5c9c` fisheye → `8f1a3459` densification
strategy → `38fa41e8` DOF fix + **working mesh export** → `8e610908` split
densification → `917d8ae8` colour+depth into splat → `2252d88f` vertex colour +
per-pixel depth, linear→ray depth → `64c0d2e4` 3DGUT for opaque triangles →
`27688170` normal-map consistency + large triangles → `43d726de` stop geometry
optimizer near end → `4d04280c`/`3b816713` per-pixel sorting rasterization →
`8eac234d` dedicated MCMC noise → `39465b8d` fix triangle splatting and
svraster → `a82d1b27` fix needle-like triangles in meshing.

## What the Python era built

### Parameter layout — a 2DGS-style row, not explicit vertices

The learnable per-splat row is 2DGS-shaped, **not** nine stored vertex floats
(`PrimitiveOpaqueTriangle.cuh:96-104`):

- `mean` (float3), `quat` (float4, w-first per repo convention), `scale`
  (float3, log).
- `hardness` (float2) — `.x` is the base opacity, `.y` the edge-hardness /
  antialias exponent.
- `sh_coeffs` (16 × float3) — spherical-harmonic colour, `sh_coeffs[0]` = DC.
- `ch_coeffs` (2 × float3) — per-vertex colour offsets.

The three triangle vertices are **derived deterministically** from
`mean + quat + scale`; the explicit `vert0/vert1/vert2` fields are present but
commented out (`PrimitiveOpaqueTriangle.cuh:101`, `:118`, `:177`), and the
export path regenerates them with `quat_scale_to_triangle_verts`
(`scripts/export_ply_triangle.py:54`). This matters for the port: the world row
is close to the existing `3dgs`/`2dgs` six-tensor row, not the genuinely new
nine-float vertex row a from-scratch triangle would need. The genuinely new
attributes are `hardness` (float2) and `ch_coeffs` (2 × float3).

There is **no separate opacity scalar.** Per-splat opacity is `hardness.x`,
ramped by the strategy's opacity floor (below); the fragment caps alpha at
0.995 (`primitive_opaque_triangle_eval3d.slang:270`).

`ch_coeffs` give each vertex its own colour: the three vertex colours are the
SH base colour plus zero-sum offsets
(`primitive_opaque_triangle.slang:145-147` — `+ch0`, `−ch0/2 + ch1·√0.75`,
`−ch0/2 − ch1·√0.75`), so the offsets average out across the triangle.

### The fragment — eval3d ray–triangle intersection

The rasterization contract is **eval3d**, the same one `3dgut`/`2dgs` ride
(`engine_primitive_eval3d`, `src/engine/EngineState.h:48-51`): one world-space
ray per pixel, a fragment answers with alpha and colour along that ray. From
`primitive_opaque_triangle_eval3d.slang`:

- `ray_triangle_intersection_uvt` hits the triangle, returning barycentric
  `u, v` and ray parameter `t` (`:238-254`).
- **Alpha** (`evaluate_alpha_opaque_triangle`, `:258-271`): a barycentric
  spatial falloff `opac = min(min(u,v), √0.5·(1−u−v))·(2+√2)`, shaped by
  `hardness.y` into `w = 1 − (1−opac)^(1/(1−h))`, scaled by base opacity
  `o = hardness.x`, capped `min(o·w, 0.995)`. Edges are antialiased through
  `hardness`, not a screen-space low-pass.
- **Colour** (`evaluate_color_opaque_triangle`, `:306-317`): barycentric
  interpolation of the three vertex colours,
  `color = rgbs[0]·(1−u−v) + rgbs[1]·u + rgbs[2]·v`, with hit depth.
- **Sorting depth** (`evaluate_sorting_depth_opaque_triangle`, `:295-303`):
  the ray parameter `t`; the projection writes the centroid camera-z for
  pinhole and ray depth for fisheye (`:111`, `2252d88f`, `2306acc4`).

A screen-space variant also exists (`primitive_opaque_triangle.slang`, with
`evaluate_alpha_opaque_triangle_fast`/`_precise` signed-distance windows,
`:309-356`), but the eval3d path is the one that matches the native raster
stack and is the port reference.

**Backward is Slang autodiff.** Every `_vjp` wraps `bwd_diff(...)` over
`DifferentialPair`s (`primitive_opaque_triangle_eval3d.slang:274-303`,
`primitive_opaque_triangle.slang:208-246`); the CUDA side re-exports the same
math via `[CudaDeviceExport]`. Crucially the differentiable projection takes
`mean, quat, scale` directly (`primitive_opaque_triangle.slang:161`), so the
vertex-derivation chain rule is inside the autodiff — the port must keep it
that way (see [gradient verification](#gradient-verification)).

Rasterization is per-pixel sorted (`4d04280c`/`3b816713`), which lands on the
native tile-CSR + `(tile_id<<32 | depth)` sort unchanged — the depth-ordered
compositing the method needs comes free.

### Strategy — `OpaqueStrategy` (`spirulae_splat/strategy/opaque.py`)

- **Opacity floor ramp** (`:49-59`): `map_opacities` returns
  `floor + (1−floor)·sigmoid(opacities)` with `floor` easing to
  `final_opacity_floor = 0.9999` — triangles are driven to opaque by the end.
- **Hardness schedule** (`:53-55`): eased toward `final_hardness`.
- **Scale clipping** (`:126-140`): oversized triangles (radius > `max_scale2d`)
  are shrunk while their opacity is raised to encourage relocation;
  `max_scale3d` clips the log scale.
- **MCMC relocation** (`:142-149`, `:253-289`): probability = opacity × radius;
  the relocate mask unions oversize, `opacity ≤ min_opacity`, a hard prune at
  warmup, floater removal as the floor rises, and a quantile cut.
- **Densification with splitting** (`8e610908`, `_add_new_gs`).
- **Geometry-optimizer freeze** (`:213-217`): past `geometry_optimizer_stop_iter`
  the geometry parameters (`means`, `scales`, `quats`) stop updating
  (`43d726de`).
- **Dedicated MCMC noise** for triangles (`8eac234d`).
- The screen row carries a **Gauss-Newton Hessian diagonal**
  (`PrimitiveOpaqueTriangle.cuh:587`), i.e. it participated in the second-order
  optimizer work (`f003f7fd`, `ae247180`, `504fe710`).

### Cameras, mesh export, normal consistency

- **Cameras:** PINHOLE and FISHEYE; ORTHO is a `// TODO`
  (`primitive_opaque_triangle.slang:107`). Equisolid-fisheye training
  (`fac37ac8`) and >180° fisheye sorting depth (`2306acc4`) were added.
- **Mesh export** (`scripts/export_ply_triangle.py`, `38fa41e8` "working mesh
  export"): regenerate the three vertices per splat, emit one PLY vertex row
  per triangle corner with faces as three consecutive indices, face normals
  from `cross(v1−v0, v2−v0)`, per-vertex uint8 RGB from SH+`ch`, NaN/Inf
  filtering, and an equirectangular sky map. This is the soup→mesh path.
- **Normal-map consistency** (`27688170`): normals derived from triangle
  geometry kept consistent with the rendered normal; large-triangle fix.
- **Needle-like triangles** were fixed in the *mesher* (`a82d1b27`,
  2026-06-24, `MeshingHost.cpp`) — after the splatting primitive itself was
  deleted. See [intent](#intent-deprecation-or-incomplete-migration).

## Intent: deprecation or incomplete migration?

**Verdict: migration incomplete, not an intentional kill of the idea — but the
maintainer's stated direction is meshing, and the port must therefore be framed
as triangle-soup → mesh, not triangle-soup as a user-facing endpoint.**

Evidence both ways:

- *Towards deprecation.* Issue #7 (harry7557558, 2026-05-28): *"There were a
  few old commits that implement a variation of 2DGS as well as opaque triangle
  splatting, but 2DGS support has been removed, and triangle splatting is
  likely also very broken at this time... a disconnected/weakly connected
  triangle soup isn't very useful either, so I decided that they are not
  directions to pursue. However, I do have plan to experiment with meshing...
  as mesh is a widely supported representation."* The code was deleted around
  the same window (`dabd91f0` 2026-05-24, `cf2bc545` 2026-06-03).
- *Towards incomplete migration.* The deletions were **broad Python-era
  cleanup**, not a triangle-specific kill: `cf2bc545 "strip dead code"` removed
  `PrimitiveVoxel.cuh`, `Primitive3DGUT_SV.cuh`, `svraster.py` and the
  triangle files together; `dabd91f0 "remove libtorch"` removed every
  `Projection.*.cu` binding. Master's last triangle edits were a refactor the
  maintainer labelled *"not working yet" / "half working"* — broken mid-flight,
  not removed as a decision. The primitive also received six months of
  sustained investment (`32fbad7d`…`39465b8d`) before the cleanup.
- *The trajectory answers issue #7's objection.* The complaint was that a
  **disconnected soup** is not useful *as an endpoint*; the maintainer then
  built soup→mesh (`38fa41e8` working mesh export; `a82d1b27` needle-triangle
  mesher fix, landed after the splatting code was deleted) and the native tree
  carries a splat-consuming `src/mesh` pipeline. Triangle splats are valuable
  precisely as the soup that meshing consumes.
- *Roadmap statements do not bar contributions.* The native tree **did** gain
  the related surfel primitive `2dgs` via PR #360 ("2DGS surfel primitive",
  external contributor mlisi1, opened 2026-11-17, merged by harry7557558
  2026-11-18) — against the same issue #7 stance.

The honest caveat, recorded for review rather than resolved here: the
maintainer personally wrote-then-removed this code and said it is "not a
direction to pursue." The port's acceptance case is that it **completes the
maintainer's own migration** and lands as soup→mesh, which is the direction the
maintainer said they *would* pursue. Whether to proceed, or to sound out the
maintainer first, is a review decision (see [open questions](#open-questions)).

## Native registration-point map

Where a new primitive type is encoded today (the `2dgs` sweep, 28 files, plus
the lane analysis). Every one of these is a seam the triangle primitive must
occupy.

1. **Primitive types + contract.** `src/primitives/*.cuh` — the `_BasePrimitive3DGS`
   world row (`PrimitiveBase3DGS.cuh:48-56`) and `Eval3DPrimitive`
   (`3dgut`/`2dgs`); packed screen rows `SCR2_STRIDE=10`, `SCRG_STRIDE=7`
   (`shaders/screen_layout.h:13-24`). Fragment + projection math live in shared
   Slang (`shaders/projection_utils.slang` `evaluate_2dgs` + fused VJP;
   `primitive_3dgs.slang` `projection_3dgs<...,surfel>`).
2. **Engine dispatch (runtime string tags).** `src/engine/EngineState.h:26-51`
   (`engine_primitive_pixel_type` → `RenderOutputType`, `engine_primitive_eval3d`,
   `engine_distortion_type`); string switches in `EngineForward.cpp:371-451`
   and `:587-616` (projection + raster forward), `EngineLoss.cpp:203-245` /
   `:361-391` (raster backward), `EngineOptim.cpp:760-898` (optimizer),
   `EngineSetup.cpp:11-62` (`set_data_3dgs` buffer views).
3. **Attribute enumeration — six hardcoded stores.** `WorldSplats`
   (`EngineState.h:105-138`), `SplatGrad` + 16-bit quant accumulators
   (`:230-249`), `SplatOptim` g1/g2 + quant Adam state (`:253-297`),
   `set_data_3dgs`'s six `BufferView`s (`EngineSetup.cpp:11-62`), the kernels'
   `in_splats` vector (`EngineForward.cpp:290-298`), and the FPBO/optimizer/
   densify-quant shaders (`shaders/fpbo.slang:745-811`,
   `DensifyQuantCopy.cuh:85-148`, `Relocation.cu:86-132`). Triangle adds
   `hardness` (float2) and `ch_coeffs` (2 × float3) to each.
4. **CUDA codegen.** `tools/codegen/generate_kernel_instantiation.py`
   (`kPrimitives`, `k2DGS`) + `tools/codegen/generate_headers.py:93-140`
   (`HEADER_SOURCES`). One primitive ≈ +150-200 generated TUs. **Deferred to
   the CUDA card** — Vulkan-first.
5. **Vulkan backend.** Primitive as a Slang specialization constant
   (`kEval3d` 0/1/2, `ProjectionFwd.cpp:123-127/182-186/256-259`) or entry
   point; ~8-10 shaders, ~6-10 launcher `.cpp` files; `StepTimingTable.h` rows
   are build-enforced (the SPIR-V tool fails on a missing row).
6. **Config / UI.** One X-macro row drives CLI/GUI/JSON/presets:
   `src/config/TrainConfig.h:199` (`primitive`, choices
   `"3dgs|mip|3dgut|2dgs"`), `src/app/cli/TrainConfigArgs.h`. Hardcoded lists:
   `TrainScreen.cpp:678-686`, `ViewportPanel.h:33`, `RenderPanel.cpp:69`,
   `SettingCosts.h:37-40`, `kTrainPresets`/`train_apply_preset`
   (`TrainConfig.h:570-673`), i18n `TrainFields.h:2230/2236`. **Trap:** the
   hardcoded array counts (e.g. `TrainScreen.cpp:680`) fail only at runtime.
7. **Densify geometry.** Long-axis split reads quats + log-scales
   (`Relocation.cu:47-68`), dead test `splat_scale_is_dead` (`:227`),
   noise/region kernels (`Densify.cuh:289-300/343-358`), split filter
   (`DensifySplitFilter.cu:51-63`). Sampling and scoring are attribute-agnostic.
8. **Storage / quantization / checkpoint / export.** Quantization is per-cell
   and attribute-blind — vertex/σ cells fit with **no codec change**. The
   primitive tag threads through `SplatFormats.h:38`, `SplatFormats.cpp:302`,
   `SplatPly.cpp:213` (a `SplatRenderMode` PLY comment), `SplatPlyMetadata.h:9/34`,
   `SplatSog.cpp:122/425`, `SplatCompressedPly.cpp:244`, and
   `ModelExport.cpp:42/124/161/227` + `ModelExport.h:20` (format policy; e.g.
   `2dgs` refuses Spz/Glb/Usd at `ModelExport.cpp:124`). TAR resume is
   slot-generic but `TargetLayout`/`CheckpointLayout` and `state.json` need
   triangle fields.
9. **Mesh pipeline.** `src/mesh/` (`Meshing.cu`, `MeshStages.h`,
   `OccupancyEvaluator.cpp`, `MeshExport.cpp`, …). Triangle output *is* a
   triangle soup, so the field machinery is optional (see
   [export & mesh](#export--mesh-wiring-answering-issue-7)).
10. **Viewer.** `viewer/src/splat_store.h:12` (`primitive_code`); the embedded
    webviewer and native GUI viewport render **through the engine**
    (`RenderWorker.cpp:280/701` pass a primitive string), so a training preview
    needs only engine dispatch + config. The standalone WASM viewer has a mesh
    draw path (`_drawMesh`) that can carry a raw triangle list.
11. **Eval.** Fully primitive-agnostic (`EvalMetrics`, LPIPS score RGB). The
    only primitive-aware line is the render callback
    `engine_eval_forward(i, cfg.primitive, ...)` (`TrainerCore.cpp:3545-3548`),
    a string pass-through.
12. **i18n.** `src/i18n` (`Locale`), `tools/check_i18n.sh`, `TrainFields.h` —
    ~12 locales for the new config/help strings.
13. **Tests.** Parity rows in `projection_parity`, `render_parity`,
    `raster_bwd_parity`, `optimgeo_parity`, `fpbo_parity` (as `2dgs` carries);
    a gradient test alongside `surfel_grad_test`; engine tests
    (`empty_view_render`, `equirect_seam`, `stochastic_render`,
    `hardware_splat_test`, `render_project_test`, `splat_formats_test`); the
    `docs/testing.md` parity matrix.

## Port plan per subsystem

- **Primitive + fragment (the hard part).** New `PrimitiveTriangle` world row
  (2DGS-shaped mean/quat/scale + `hardness` + `ch_coeffs`, verts derived), a
  new screen-layout row, and Slang `evaluate_triangle` + fused VJP and
  `projection_triangle` (pinhole/fisheye) ported from
  `primitive_opaque_triangle_eval3d.slang`. Keep the vertex derivation inside
  the differentiable projection so `bwd_diff` yields `v_mean/v_quat/v_scale`.
  Fit the existing `RasterizationFwd/Bwd` launcher contract and packed
  screen-row + aabb machinery.
- **Engine dispatch.** Add the `triangle` arms to `EngineState.h` (pixel type
  `RGB_DN` — a triangle has a plane normal like `2dgs`; `eval3d` → true;
  distortion routing), `EngineForward/Loss/Optim/Setup` string switches.
- **Attribute stores.** Extend the six enumerations with `hardness` +
  `ch_coeffs`; the quant codec needs no change (attribute-blind).
- **Densify / optim.** Port `OpaqueStrategy` (below).
- **Config / UI / i18n.** One X-macro choice + CLI + the hardcoded GUI lists +
  presets + `SettingCosts` row + i18n strings. Update every primitive array.
- **Storage / export.** Triangle PLY property set + `SplatRenderMode` tag +
  checkpoint/adapt fields + `ModelExport` case and refusals (non-PLY formats
  refuse, as for `2dgs`).
- **Mesh.** Triangle-soup → `MeshData` adapter feeding `write_mesh`.
- **Viewer.** Engine-dispatch preview (~30-60 lines); soup-as-mesh needs no
  WASM work; a native triangle mode is a follow-up.
- **Tests.** Parity rows, the gradient test, engine/format tests.

## Scope decisions

- **Primitive tag: `triangle`.** Consistent with the short lowercase tags
  (`2dgs`, `3dgut`, `mip`); the internal C++/Slang type keeps the maintainer's
  `OpaqueTriangle` name, and "opaque" is implied by the design (the opacity
  floor ramps to ~1). Alternatives considered: `ts` (too cryptic),
  `opaque_triangle` (inconsistent with the others). *Decision for review.*
- **Cameras: pinhole + fisheye via the eval3d ray–triangle path.** Ray-space
  intersection is lens-exact, so fisheye/equirectangular/distortion come with
  the contract (as they do for `2dgs`); the Python era already carried
  equisolid fisheye and >180° sorting depth. The screen-space **tile-bin AABB
  must be conservative** under distortion (triangle edges project to curves);
  fragment evaluation stays exact. ORTHO was a `// TODO` in the Python era —
  best-effort, not a blocker.
- **Endpoint: opaque.** Matches the Python-era design (alpha capped 0.995,
  opacity floor → 0.9999) and the name. Translucent triangle splatting (true
  back-to-front blending) is a distinct, harder problem — a follow-up, not the
  MVP.
- **Backend: Vulkan-first.** CI is Vulkan-only and the CUDA backend is legacy;
  shared Slang compiles to both, so the CUDA codegen (~150-200 TUs) is deferred
  to a dedicated card. This is a documented deviation from the repo's
  dual-backend parity policy until that card lands.
- **`hardness` / `ch_coeffs` storage: per-splat attributes.** New world-row
  slots + PLY properties + checkpoint fields; initialised/scheduled by the
  strategy. The quant codec is unaffected.

## Gradient verification

The highest technical risk is the **backward pass**, and it is a known field
failure mode: the dtsplat preprint alleges TS+ discards interior barycentric
position gradients, leaving analytic vertex gradients 2-5 orders of magnitude
low so limb-scale motion silently stalls. The plan is to make finite-difference
receipts part of the PR, not a post-hoc surprise.

- **Harness.** A `triangle_grad_test` in the style of the existing
  `surfel_grad_test` (which checks device gradients against exact dual numbers
  of a host model, holding the device to that model's fp32 error). Build a
  small host-model triangle scene, compute the forward loss on a host
  reference, and for **every** learnable parameter — `mean`, `quat`, `scale`,
  `hardness.x`, `hardness.y`, `sh_coeffs`, `ch_coeffs` — compare the device
  backward gradient against a finite-difference (or dual-number) reference.
- **The specific assertion.** Vertex-position gradients must **not** be orders
  of magnitude low: assert the per-parameter gradient-norm ratio is within
  fp32 error, with a dedicated check on the mean/quat/scale chain through the
  derived vertices.
- **Why the port is positioned to pass.** The Python era kept the
  vertex-derivation inside the differentiable Slang projection
  (`primitive_opaque_triangle.slang:161`), so `bwd_diff` autodiff — not a
  hand-derived vertex VJP — computes the chain. The port must preserve that
  structure; the FD test is the receipt that it did.
- **Parity.** `raster_bwd_parity` and friends carry triangle rows; CUDA rows
  arrive with the CUDA card.

## Densification port plan

`OpaqueStrategy` (`opaque.py`) maps onto the native densify/optim path as
follows — some mechanisms already exist natively, some are new:

- **Opacity-floor + hardness schedules** — implemented as the opt-in
  `anneal_enable` setting (TS-5c): the per-step ramps resolve in
  `build_step_config` and feed the world row after the optimizer; no
  `3dgs`/`2dgs` analogue ramps opacity to ~1.
- **MCMC relocation, prob = opacity × radius** — implemented (TS-5b) as a
  host-side branch in `EngineDensify.cpp`: sampled parents subdivide into the
  dead slots; the probability is mapped opacity × max world-space edge (the
  live reference `_get_probs` is sigmoid-only — its radius term is commented
  out; documented in code). Mask unions: non-finite opacity, min opacity in
  the refine window, hard prune at the warmup epoch, floater band against the
  anneal floor; the quantile cut stays dead (`if False:` in the reference).
- **Split densification** (`8e610908`) — implemented (TS-5b): midpoint 1→4
  subdivision (`TriangleDensify.h`), replacing the long-axis quat/scale split
  (`Relocation.cu:47-68`) that triangles cannot use; children carry hardness,
  ch_coeffs, features_dc and features_sh by row index.
- **Geometry-optimizer freeze near end** (`43d726de`) — implemented (TS-5b):
  geometry channels zero their LR past (29/30)·run via the native `lr <= 0`
  skip channel; colors keep learning.
- **Dedicated MCMC noise** (`8eac234d`) — implemented (TS-5b): per-step mean
  jitter from `pendensify.slang`'s edge-covariance kernel, gated by the
  anneal-floor band; runs every step including past the freeze, at the
  pre-freeze amplitude.
- **Gauss-Newton Hessian diagonal** (`PrimitiveOpaqueTriangle.cuh:587`) —
  remains **design only**: second-order optimizer workstream.
- Scale clipping (`max_scale2d`/`max_scale3d`) and the `radii`/`max_blending`
  state — cut with reasons: the reference's clip thresholds default to `inf`
  (no-ops), and triangles have no radii; the mask unions use the opacity /
  hardness analogues above instead.

## Quality campaign: cadence under speed levels + inherited-recipe audit

The 2026-12 quality campaign (cards QUAL-1/QUAL-2) measured the triangle
recipe against the `3dgs` baseline on bicycle @30k — harness convention:
avg = mean over the 25 interval evals, final = the last eval; every run
banked under the QUAL-2 card — and fixed one recipe defect.

### The preset×cadence interaction

`--speed` levels pace a SHORT run: balanced/fast/ultrafast compress every
densify schedule step-count by `schedule_scale` (1/30), double the rates for
the first quarter of the run (`rate_boost`), reset split parents and start
split-opacity quick (`kTrainSpeedFields`). That bundle is right for a
translucent primitive racing a short budget. It is wrong for the triangle:
its densify schedule is stated in ABSOLUTE steps against the run's own
horizon (the reference recipe), and compressing it churns the 1M cap early —
cap at ~step 170 with ~3000 densify rounds and 26k+ dead splats, versus cap
at ~step 5300 with 299 rounds uncompressed. The uncompressed cadence is
worth +0.74 dB avg (bicycle @30k: 21.357 quality-preset vs 20.615 balanced).

### The fix

`train_resolve_macros` applies the compression bundle only when
`primitive != "triangle"` (commit `59d42da6`). The triangle keeps the level's
run length but not the bundle, so `--speed balanced` gives a triangle the
reference densify cadence without the quality-preset trick. Every other
primitive resolves byte-identically — the `compress` branch puts the same
fields as before — proven by receipt: a 3DGS balanced @30k run on the new
binary lands 25.655/26.488 avg/final against the saved 25.680/26.517, inside
the run-to-run noise floor, the diff being triangle-gated. The pre-fix
triangle behavior stays reachable: the bundle's five fields are ordinary
editable flags and a hand-set value always wins over level resolution
(`train_config_test` pins both the exemption and the escape hatch).

### Receipts (bicycle @30k, ON+ON unless noted)

| run | binary | avg PSNR | final PSNR | avg SSIM | cap@step | rounds | dead max |
|---|---|---|---|---|---|---|---|
| E1b old balanced | pre-fix | 20.615 | 21.883 | 0.4870 | ~170 | ~2999 | 26716 |
| E2 quality preset | pre-fix | 21.357 | 22.357 | 0.5132 | ~5300 | 299 | 9114 |
| R1 balanced (action #1) | post-fix | 21.307 | 22.206 | 0.5125 | 5300 | 299 | 9428 |

R1 vs E2: −0.050 avg / −0.151 final — inside the 0.23 dB run-to-run floor
(the same-config determinism pair spreads 0.014 avg / 0.216 max per eval;
TS-5b smokes spread 0.31). Verdict: the quality-preset cadence is reached
natively under `--speed balanced`, +0.692 avg / +0.323 final over the old
balanced behavior.

### Inherited-recipe audit + sweep (action #2)

Every per-splat reg and loss weight the trainer populates for a triangle run
was enumerated against what the triangle forward actually reads (full trace
banked under the QUAL-2 card). Summary:

- Live-and-suspect inherited terms — all CLI-exposed, all swept at ON+ON
  @30k on the action-#1 cadence: `scale_reg` (constant shrink pressure on
  log-scales; the triangle's scales ARE its extent), `erank_reg` (isotropy
  pressure against the parked-scale shape parameter), `dc_reg` (L2 pull of
  the base color toward 0). The reference OpaqueStrategy has no such terms.
- Dead columns: `opacities` and `features_sh` are still allocated, seeded
  and Adam-churned, but the triangle forward reads hardness.x + DC/ch only —
  `opacity_reg`/`sh_reg` act on columns that cannot reach the render on
  sRGB datasets (opacity feeds the DC/SH color trust radius on linear-color
  datasets). Documented, predicted-null, not swept.
- Modality/weight-gated off on bicycle: alpha loss (no mask), normal
  supervision (no GT), distortion regs (weight 0), depth terms (weight 0).
- `quat_norm_reg` redundant (the projection normalizes); `sb_reg` inert
  (lobes 0); decay/pca/overexposure weights 0.

Sweep verdict (Δ vs R1, 21.307 avg / 22.206 final): `--scale-reg 0`
21.304/22.289 (null); `--erank-reg 0` 21.387/22.386 (+0.080/+0.180 — below
the noise floor) at 6.7x the wall time (9749 s vs 1444 s; the profile is
slow from step 0 and sustains ~350 ms/step vs R1's 20-90, consistent with
anisotropy-free elongated triangles raising raster cost — recorded, not
chased); `--dc-reg 0` 21.319/22.447 (+0.012 avg — null; the +0.241 final
point is single-eval noise — the determinism pair moves single evals up to
0.216). No inherited reg shows headroom beyond run-to-run noise → no code
change from the audit (a measured negative), and no stacked win to bank.

### Residual

Recommended config (default recipe on the action-#1 cadence, R1) 21.307 avg
/ 22.206 final vs the 3DGS baseline 25.680 / 26.517: residual ≈ 4.37 dB avg
/ 4.31 final @30k. The best measured cell (erank-reg 0; +0.08/+0.18 over R1,
within noise, 6.7x cost) leaves ≈ 4.29 / 4.13. The recipe is no longer the
binding constraint at this budget; the opacity-parameterization workstream
(QUAL-3, gated on this card) is the next lever.

### Opacity parameterization: sigmoid reparameterization (QUAL-3, phase 2b)

The residual's co-primary suspect (QUAL-1 action #3): the reference learns a
**raw logit** per splat and renders `floor + (1−floor)·sigmoid(logit)`
(`opaque.py:57-59`, applied at forward time in `model.py:999-1001`); the
native port learned **linear opacity** directly in `hardness.x` (TS-5c
deviation 1, the affine floor lift — chosen because no sigmoid
reparameterization existed in the native feed then). QUAL-3 ports the
reference curve. Design decisions (round log, 2026-12-29):

- **Where the sigmoid lives: the TS-5c feed hook (device write-back), not
  the kernel.** `engine_anneal_feed_step` already owns the per-step floor
  remap, the shadow bookkeeping ("no compounding"), resume re-init, and the
  densify carry; the port swaps its affine map for
  `col ← floor + (1−floor)·σ(raw)`. The kernel-side alternative (logit in
  `hardness.x`, map inside `evaluate_alpha_opaque_triangle` so Slang autodiff
  derives the σ′ VJP) would need a new per-step floor uniform through the
  triangle launchers + CUDA codegen regen + parity/FD signature changes — a
  kernel API change this card does not carry. The feed hook reaches the
  identical functional map with zero shader/codegen surface.
- **Documented deviation vs the reference autograd.** Adam's moments live on
  the mapped column; the feed transfers Adam's column-space delta into the
  logit shadow (`raw += col_adam − written`, the TS-5c identity, unchanged).
  The reference scales Adam's gradient by `(1−floor)·σ′(x)` before
  normalization. Adam's scale-invariance plus the sigmoid's soft saturation
  preserve the parameterization's qualitative effect — opacity motion
  proportional to σ′ near the 0.9999 floor, so saturated splats self-stabilize
  instead of being pushed linearly past it. The 30k receipt adjudicates
  sufficiency.
- **Column semantics.** `hardness.x` (device column, shader input, checkpoint
  column, splat-PLY export) stays the **mapped** opacity when annealing is
  on — render-correct everywhere, shader untouched, FD/parity magnitudes
  unchanged by construction. The **logit** is the persistent learned
  parameter, held in the anneal shadow. Anneal off: unchanged TS-5 linear
  behavior (byte-preservation discipline).
- **Checkpoint format.** Saved files keep the mapped (linear-range) column —
  `.npy` slot dumps and `splat.ply` exports are format-identical to before.
  The parameterization is recorded in `state.json`:
  `triangle_opacity_format: "sigmoid_v1"` (anneal-on triangle run) /
  `"linear_v1"` (anneal-off triangle run), plus `triangle_anneal_floor`
  (the floor at save time). Resume under `sigmoid_v1` recovers the logit
  exactly where invertible: `raw = σ⁻¹((col − floor_save)/(1 − floor_save))`,
  clamped at the float32 domain edge (splat opacity within ~1e-7 of the floor
  or of 1 — invisible by construction); the column needs no rewrite (already
  render-correct), and the first live feed re-derives it under the live
  floor. Triangle checkpoints **without** the marker (pre-port, affine era)
  fail loudly on load — never silently misread; migration = re-run (campaign
  checkpoints are reproducible).
- **Shadow mechanics.** The shadow grows-only and gains an init flag: a row
  the feed sees for the first time (densify tail, resume) recovers its logit
  from the column via the same σ⁻¹ rule instead of the affine-era
  "treat the column as raw" identity; seeded/carried rows keep the delta
  identity. `engine_anneal_shadow_carry` copies the flag with the pairs.
- **Seeding.** `engine_seed_triangle_attrs` keeps its linear-target API
  (default 0.1): the column starts at the linear target as before, and the
  first feed recovers `raw = σ⁻¹(target)` — the starting column is
  byte-identical to the affine-era seed (floor 0 pre-warmup), with the logit
  parameterization given its natural starting point. The call records
  whether the run is sigmoid-parameterized (checkpoint marker).
- **Densify gate.** The noise gate's probability quantity becomes the exact
  reference `_get_probs` value — bare `σ(logit) = (col − floor)/(1 − floor)`
  under the sigmoid parameterization (no second sigmoid); anneal-off keeps
  the TS-5b `σ(col)` behavior. Relocate masks keep comparing the **mapped**
  column against the prune/floater thresholds, exactly as the reference
  compares `map_opacities` — the sigmoid changes the raw distribution, not
  the mask input semantics (QUAL-1 action #3 audit: no anneal-floor ×
  kill-mask interaction; the mapped column is now strictly bounded in
  `(floor, 1)` where the affine raw could exceed 1 — no new dead zone, since
  late-run col ≥ floor → 0.9999 clears both prune thresholds as before).
- **Gradient receipts.** No shader change → no codegen regen; `triangle_grad_test`
  and the parity fixtures re-run unchanged (the FD harness tests the device
  VJPs, which the feed-hook placement leaves untouched).

## Export & mesh wiring (answering issue #7)

Issue #7's objection was that a *disconnected soup* is not useful. The answer
is to land the soup as a **mesh**, which is the widely-supported
representation the maintainer said they would pursue.

- **PLY export.** Port `scripts/export_ply_triangle.py` to the native
  `SplatPly`/`ModelExport` path: one vertex row per triangle corner, faces as
  three consecutive indices, face normals from the triangle, per-vertex
  colours from SH + `ch_coeffs`, NaN/Inf filtering. Non-PLY formats refuse, as
  for `2dgs`.
- **Soup → mesh.** The trained output is already a triangle soup, so a
  triangle-PLY → `MeshData{V,F,N,C,UV}` adapter (~100-200 lines) feeds
  `write_mesh` directly, skipping TSDF/Delaunay for geometry. The real work is
  colour (SH → vertex colours or a texture bake; the existing bake is generic)
  and stage policy (skip hole-filling/watertight assumptions on a soup; keep
  dedup / floater / orientation / degenerate fixes). `Delaunay3D`/TSDF/
  `OccupancyEvaluator` stay reusable for hybrid workflows.
- **Cleanup is a follow-up.** A direct soup→mesh is non-watertight; turning it
  into a clean, printable mesh (merge, denoise, remesh — cf.
  `docs/notes/mesh-merge.md`) is desirable but separable from the MVP.

## License & attribution

- **Same-repo GPL-3.0 port.** The Python-era triangle code is the maintainer's
  own original GPL-3.0 code in this repository; porting it to the native tree
  is governed by the repo's GPL-3.0 license and completes the maintainer's own
  migration. No third-party code is introduced.
- **Paper is reference only.** Triangle Splatting (arXiv 2505.19175, CC BY 4.0)
  is a design reference; methods and ideas are not copyrightable and no code is
  vendored from it.
- **Zero Inria-derived CUDA.** Every released triangle-splatting CUDA rasterizer
  in the ecosystem carries the Inria/MPII non-commercial "Gaussian-Splatting
  License"; vendoring any of it into a GPL-3.0 fork would violate GPL §10. The
  port uses the maintainer's original Slang/CUDA plus standard ray–triangle
  intersection math — no Inria/GRAPHDECO headers (the native `src/kernels/` and
  `src/shaders/` were verified clean of them).
- **Attribution.** The maintainer's copyright is preserved (same repo); PR
  #360 (`2dgs`) is the precedent for a primitive contribution landing.

## Risks & open questions

**Risks**

1. *Maintainer direction (issue #7).* The maintainer called triangle splatting
   "not a direction to pursue." Mitigation: land it as soup→mesh (the
   direction they *did* pursue), follow the PR #360 precedent, and keep the
   upstream-PR decision behind an explicit review gate.
2. *Backward-pass vertex gradients* (the TS+ allegation). Mitigation: the
   finite-difference harness above, run before any training run.
3. *New attribute storage* (`hardness`, `ch_coeffs`) touches six enumeration
   stores, the PLY layout, checkpoints and resume — a wide, if mechanical,
   sweep.
4. *Dual-backend parity burden.* Vulkan-first deviates from the repo's
   parity policy until the CUDA card; must be documented.
5. *Runtime-only traps.* The hardcoded primitive arrays
   (`TrainScreen.cpp:678-686`, `RenderPanel.cpp:69`, `ViewportPanel.h:33`,
   `SettingCosts.h`) fail at runtime, not compile time; every one must be
   updated and exercised.

**Open questions (for review)**

- Proceed with the port as scoped, or sound out the maintainer first given
  issue #7? (The decision this card's intent check surfaces.)
- Primitive tag: confirm `triangle` (vs an alternative).
- Is `hardness.x` the strategy's `opacities` tensor, or a separate parameter
  mapped to it? — **Resolved (QUAL-3 recon + port):** the reference keeps the
  learned raw logits in `params["opacities"]` and applies `map_opacities` at
  forward time (`model.py:999-1001`); the native `hardness.x` is the **mapped**
  column (the shader's input, the checkpoint column), and the logit lives in
  the anneal shadow. QUAL-3 ports the reference curve itself — see
  [opacity parameterization](#opacity-parameterization-sigmoid-reparameterization-quality-3-phase-2b).
- Mesh MVP: direct soup→PLY mesh (matches `export_ply_triangle.py`), with
  cleanup/remesh as a follow-up — confirmed?
- Is a native standalone-viewer triangle mode in scope, or is soup-as-mesh
  (≈ zero viewer work) enough for the MVP?
- ORTHO camera support: best-effort or deferred?

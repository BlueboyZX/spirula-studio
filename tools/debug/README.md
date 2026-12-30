# tools/debug — contributor-dump tooling (card t_a43bf628)

Disposable debug instrumentation on the `ts-debug-instrumentation` branch:
never merge, never PR. Vulkan/Slang path only; single-frame use; every surface
is flag-gated and default OFF.

## Pieces

- `tri_dump_harness.cpp` — single-frame triangle render (PLY soup → seed →
  forward) with `--dump-dir/--dump-k/--dump-roi`. ROI specs use card A's
  syntax (`name:rect:x0,y0,x1,y1` or `name:mask.png`, half-open pixel rects;
  mask PNGs must be exactly W×H grayscale, inside ≥ 128).
- `build_tri_dump.sh` — compiles the harness against the repo's prebuilt
  Vulkan static libs (`build_develop.bat -DSS_BACKEND=vulkan` first). Env
  overrides: `MSVC_DIR`, `WINSDK_DIR`, `WINSDK_VER`, `VULKAN_SDK`, `OUT_DIR`.
- `tri_dump_recon.py` — the reconstruction gate: replays each pixel's stack
  in composite order and compares against the kernel's raw accumulated rgb/T
  (default tolerance 1e-5). Writes `recon_receipt.json`; exit 0 iff every ROI
  matches ≥ 99.9% of non-overflow pixels.

Engine side: `src/engine/EngineTriDump.{h,cpp}` (arena lifecycle + file
formatting), `src/engine/TriangleKernels.h` (`g_triangle_fwd_dump` descriptor),
recording in `src/backend/vulkan/shaders/rasterize_fwd_triangle.slang`.

## Arena word layout (uint32; floats stored via bit reinterpretation)

Header (8 words): magic `0x54524944` ("DIRT"), version 1, K, n_rois, width,
height, total words, reserved. Then n_rois × 10-word ROI entries: x0, y0, x1,
y1, npix, rec_base, rt_base, overflow_count (InterlockedAdd target), 2 pad.

Per ROI pixel, fixed stride (8 + K×16 words):

- Side block (8): ncontrib, nstored, ovf_flag (ncontrib > K), T_final, rgb3
  (the kernel's raw `pix_rgb` — the gate's target), pad.
- Records (K × 16): splat_id, flatten_idx, composite-order index, alpha,
  rgb3 (evaluated, pre-blend), bary3 (w = vert0, u = vert1, v = vert2),
  ch3 (per-vertex ch offsets interpolated at that barycentric), T_in
  (transmittance at entry), vis (= alpha × T_in), pad.
  IMPORTANT: EVERY field -- including splat_id and flatten_idx -- is
  float32-encoded: the kernel writes `asuint(float(x))` for all of them
  (see the record path in rasterize_fwd_triangle.slang). Decode an id word
  as `struct.unpack('<f', struct.pack('<I', w))[0]` and round to int --
  NOT as a raw uint32. Ids are < 2^24, so float32 is exact. (Found the
  hard way in card t_b6531a58 phase-4 forensics; consumer decoders in
  phase11/analysis updated accordingly.)

Records beyond `nstored` stay zero (arena zeroed on allocation). Overflowing
pixels are counted per ROI (`overflow_pixels` in the manifest) and are
exceptions in the recon gate, never silent.

## Files written per dump dir

- `dump_manifest.json` — K, frame size, meta lines (ply path + sha256, camera
  flags, ...), per-ROI rect/npix/records/overflow stats.
- `roi_<name>.bin` — `[npix u32][K u32]` then per pixel the fixed stride
  above (row-major within the rect).
- `roi_<name>.jsonl` — one line per pixel: px, py, n, ns, ovf, T, rgb3 (quick
  look without parsing the bin).
- `roi_<name>_mask.bin` — mask ROIs only: uint8 row-major inside the rect.
- `recon_receipt.json` — written by `tri_dump_recon.py`.

## Smoke recipe (fix3 soup, θ=161.5°, bench ROI)

```
bash tools/debug/build_tri_dump.sh
build_vulkan/debug_tools/tri_dump_harness.exe \
  --ply <q7_main_30k.ply> --out <frame_dir> --frames 1 \
  --up 0,-1,0 --radius 4.2 --fx 1200 --fy 1200 \
  --target 0.252,0.359,0.208 --height 0 --start-deg 161.5 \
  --dump-dir <dump_dir> --dump-k 32 \
  --dump-roi "bench:rect:200,340,840,720"
python3 tools/debug/tri_dump_recon.py <dump_dir>
```
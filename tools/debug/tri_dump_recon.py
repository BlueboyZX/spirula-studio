#!/usr/bin/env python3
"""Reconstruction gate for the triangle contributor dump (card t_a43bf628).

Replays each ROI pixel's recorded blend stack in composite order and compares
the recomposited rgb + final transmittance against the kernel's raw accumulated
values (the dump's side block). A pixel matches when every rgb channel and T
are within tolerance (default 1e-5, float32 accumulation noise). Pixels whose
stack overflowed the K cap cannot be fully replayed and are reported as
documented exceptions, never counted as matches.

Reads a dump directory produced by engine_tri_dump_write (see
tools/debug/README.md for the word layout). Writes recon_receipt.json next to
the dump and prints a per-ROI table. Exit 0 when every ROI's match fraction
(excluding overflow exceptions) is >= --min-match (default 0.999), else 1.

Usage:  python3 tri_dump_recon.py <dump_dir> [--tolerance 1e-5]
                                   [--min-match 0.999] [--out receipt.json]
"""

import argparse
import json
import struct
import sys
from pathlib import Path

K_RT_WORDS = 8
K_REC_WORDS = 16
# Side block: ncontrib, nstored, ovf_flag, T_final, rgb3, pad.
RT_NCONTRIB, RT_NSTORED, RT_OVF, RT_T = 0, 1, 2, 3
RT_RGB = 4
# Record: id, flat_idx, order, alpha, rgb3, bary3, ch3, T_in, vis, pad.
REC_ALPHA, REC_RGB, REC_ORDER, REC_TIN, REC_VIS = 3, 4, 2, 13, 14


def f32(bits: int) -> float:
    return struct.unpack("<f", struct.pack("<I", bits & 0xFFFFFFFF))[0]


def load_roi(bin_path: Path):
    data = bin_path.read_bytes()
    npix, K = struct.unpack_from("<II", data, 0)
    stride = K_RT_WORDS + K * K_REC_WORDS
    expect = 8 + npix * stride * 4
    if len(data) != expect:
        raise SystemExit(f"{bin_path}: size {len(data)} != expected {expect}")
    return npix, K, stride, data


def replay_pixel(data, off, K):
    """Replay one pixel's stack; returns (err_rgb, err_T, ok_parts)."""
    rt = struct.unpack_from(f"<{K_RT_WORDS}I", data, off)
    n, ns, ovf = rt[RT_NCONTRIB], rt[RT_NSTORED], rt[RT_OVF]
    T_ref, rgb_ref = f32(rt[RT_T]), [f32(rt[RT_RGB + c]) for c in range(3)]
    if ns > K:
        raise SystemExit("dump corruption: nstored > K")
    rec_off = off + K_RT_WORDS * 4  # bytes: skip the side block
    T = 1.0
    rgb = [0.0, 0.0, 0.0]
    order_err = 0.0
    tin_err = 0.0
    for k in range(ns):
        rec = struct.unpack_from(f"<{K_REC_WORDS}I", data, rec_off + k * K_REC_WORDS * 4)
        order_err = max(order_err, abs(f32(rec[REC_ORDER]) - k))
        tin_err = max(tin_err, abs(f32(rec[REC_TIN]) - T))
        vis = f32(rec[REC_VIS])
        alpha = f32(rec[REC_ALPHA])
        for c in range(3):
            rgb[c] += f32(rec[REC_RGB + c]) * vis
        T *= (1.0 - alpha)
    err = max(abs(rgb[c] - rgb_ref[c]) for c in range(3))
    err_t = abs(T - T_ref)
    return n, ns, ovf, err, err_t, order_err, tin_err, T_ref, rgb_ref


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("dump_dir", type=Path)
    ap.add_argument("--tolerance", type=float, default=1e-5)
    ap.add_argument("--min-match", type=float, default=0.999)
    ap.add_argument("--out", type=Path, default=None)
    args = ap.parse_args()

    d = args.dump_dir
    manifest = json.loads((d / "dump_manifest.json").read_text())
    K = manifest["K"]
    receipt = {
        "dump_dir": str(d),
        "tolerance": args.tolerance,
        "min_match": args.min_match,
        "K": K,
        "meta": manifest.get("meta", []),
        "rois": [],
    }
    all_pass = True
    print(f"{'ROI':<16}{'npix':>9}{'match':>9}{'frac':>9}{'max_err':>12}"
          f"{'max_T_err':>12}{'ovf':>7}{'empty':>7}")
    for roi in manifest["rois"]:
        name = roi["name"]
        bin_path = d / f"roi_{name}.bin"
        npix, K_bin, stride, data = load_roi(bin_path)
        if K_bin != K:
            raise SystemExit(f"{bin_path}: K {K_bin} != manifest {K}")
        matches = 0
        overflow = 0
        empty = 0
        max_err = 0.0
        max_t_err = 0.0
        max_order_err = 0.0
        max_tin_err = 0.0
        worst_px = None
        for p in range(npix):
            off = 8 + p * stride * 4
            n, ns, ovf, err, err_t, oe, tie, T_ref, rgb_ref = replay_pixel(
                data, off, K)
            max_order_err = max(max_order_err, oe)
            max_tin_err = max(max_tin_err, tie)
            if ovf:
                overflow += 1
                continue  # documented exception: stack truncated at K
            if n == 0:
                empty += 1  # background pixel: rgb=0, T=1 must hold
            if err <= args.tolerance and err_t <= args.tolerance:
                matches += 1
            else:
                if worst_px is None or err > worst_px[1]:
                    worst_px = (p, err, err_t, n, ns, T_ref, rgb_ref)
            max_err = max(max_err, err)
            max_t_err = max(max_t_err, err_t)
        denom = npix - overflow
        frac = matches / denom if denom else 1.0
        ok = frac >= args.min_match
        all_pass = all_pass and ok
        print(f"{name:<16}{npix:>9}{matches:>9}{frac:>9.6f}{max_err:>12.3e}"
              f"{max_t_err:>12.3e}{overflow:>7}{empty:>7}{'  PASS' if ok else '  FAIL'}")
        receipt["rois"].append({
            "name": name,
            "rect": roi["rect"],
            "npix": npix,
            "matches": matches,
            "overflow_exceptions": overflow,
            "empty_pixels": empty,
            "match_fraction": frac,
            "max_err_rgb": max_err,
            "max_err_T": max_t_err,
            "max_order_err": max_order_err,
            "max_Tin_err": max_tin_err,
            "worst_pixel": worst_px,
            "pass": ok,
        })
    out = args.out or (d / "recon_receipt.json")
    out.write_text(json.dumps(receipt, indent=2) + "\n")
    print(f"receipt: {out}")
    print("GATE", "PASS" if all_pass else "FAIL")
    sys.exit(0 if all_pass else 1)


if __name__ == "__main__":
    main()
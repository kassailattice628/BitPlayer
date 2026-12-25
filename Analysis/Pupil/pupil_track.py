#!/usr/bin/env python3
"""Pupil tracking without DeepLabCut for the BitPlayer eye camera.

Per frame: dark pupil -> ellipse fit (glint removed) -> centre, axes,
corneal reflection (glint) position and quality flags. Per session: every
trial_XXX movie of a Movie_N folder, aligned to the frame times of
trial_XXX_frames.mat (frame_t_rel, frame_t_stim).

Usage (Ubuntu, any Python with numpy, opencv, scipy, pandas, matplotlib,
e.g. the DLC environment):

    python pupil_track.py /path/to/Movie_7
    python pupil_track.py /path/to/Movie_7 --out /path/to/results/Movie_7
    python pupil_track.py /path/to/Movie_7 --thr 0.45 --overlay 5
    python pupil_track.py /path/to/Movie_7/trial_003.avi     # one movie only
    python pupil_track.py /path/to/Movie_7 --trials 324 --threshold 33
        # redo trial_324 with a fixed threshold (grey level); the other
        # trials' results are kept and the session files are rebuilt

Output (default: <session>/pupil/):
    trial_XXX_pupil.csv   one row per frame (see COLUMNS below)
    pupil_summary.csv     one row per trial
    pupil_session.mat     the same data as arrays [trial x frame] for MATLAB
    pupil_overview.png    diameter and position of all trials, ok rate
    pupil_qc_trial_XXX.png  frames with the fitted ellipse (--overlay N)

Method (tested 2026-12-10 on Movie_7: 200/200 frames, centre jitter
0.05 px, about 1 ms per frame):
 1. Threshold per trial from the median image: the threshold is raised
    from the darkest pixels and the roundest, darkest blob (circularity x
    contrast with the surrounding ring) gives the pupil and iris levels;
    threshold = pupil level + thr * (iris - pupil level), thr = 0.5.
    --threshold T uses the grey level T instead (for a trial where the
    automatic levels fail, e.g. a half-closed eye; summary column
    threshold_set = manual).
 2. Occluders = thin bright structures (glints, whiskers, hairs: white
    top-hat > 60, or >= 250). Inside the pupil they are counted as pupil, so
    that a whisker across the pupil does not split it.
 3. Pupil = the largest dark, round (circularity >= 0.6) blob that does
    not touch the image border; when several qualify, the one nearest to
    the previous frame's pupil.
 4. Ellipse fit (cv2.fitEllipse) to the blob outline without the points
    next to an occluder.
 5. Glint position = centroid of the saturated blob nearest to the pupil
    (for head or camera drift: use cx - glint_x, cy - glint_y).

The pupil diameter is the MAJOR axis of the ellipse: the camera looks at
the eye at an angle, which shortens the minor axis, not the major one.

COLUMNS of trial_XXX_pupil.csv:
    frame         0-based frame index in the movie
    t_rel, t_stim frame time from the trigger / from the stimulus onset (s),
                  from trial_XXX_frames.mat (NaN if that file is missing)
    cx, cy        pupil centre (px, image coordinates, y down)
    major, minor  ellipse axes (px, full lengths); angle of the major axis
                  (deg, 0-180, clockwise from +x in the image)
    dia           = major (px); dia_mm with um_per_px
    area          blob area (px^2)
    glint_x, glint_y  glint centroid (px), NaN if none near the pupil
    resid         median distance of the outline from the ellipse (px)
    hidden_frac   fraction of the outline removed next to glints, whiskers
                  or hairs (not used for the fit)
    detected      a pupil was found
    flag_shape    minor/major < 0.75 (eyelid or lashes on the pupil?)
    flag_small    area < 60% of the trial median (blink, eyelid)
    flag_jump     centre moved > 8 px from the previous frame
    flag_hidden   hidden_frac > 0.5 (outline mostly hidden)
    flag_fit      resid > 1.0 px
    flag_near     within 3 frames of a frame that is not detected or has
                  flag_shape / flag_small (eyelid moving in or out)
    ok            detected and no flag
"""
from __future__ import annotations

import argparse
import glob
import os
import re
import sys
import time
from dataclasses import dataclass, asdict

import numpy as np

try:
    import cv2
except ImportError:  # pragma: no cover
    sys.exit("opencv is needed: pip install opencv-python")
import pandas as pd


# --------------------------------------------------------------------------
@dataclass
class Params:
    thr: float = 0.5          # threshold between pupil (0) and iris (1) level
    sat: int = 250            # glint level
    min_area: int = 20        # smallest pupil area (px^2); 2026-12-24: was 100
                              # (= 11 px across), constricted pupils (6-11 px)
                              # were not found
    circ_min: float = 0.6     # smallest circularity 4*pi*A/P^2
    glint_dilate: int = 5     # glint mask dilation (px)
    bright_tophat: int = 60   # occluder: brighter than its surroundings by this
                              # (white top-hat): glints, whiskers, hairs
    bridge: int = 11          # occluders inside the pupil up to about this width
                              # (px) are bridged
    blur: int = 5             # Gaussian blur kernel before thresholding
    shape_min: float = 0.75   # flag_shape below this minor/major
    small_frac: float = 0.6   # flag_small below this fraction of median area
    jump_px: float = 8.0      # flag_jump above this displacement per frame
    hidden_frac_max: float = 0.5
    resid_max: float = 1.0
    pad_frames: int = 3       # flag_near: frames this close to a blink-like frame
    um_per_px: float = 22.0   # used when frames.mat has no session.um_per_px


COLUMNS = ["frame", "t_rel", "t_stim", "cx", "cy", "major", "minor", "angle", "dia",
           "dia_mm", "area", "glint_x", "glint_y", "resid", "hidden_frac", "detected",
           "flag_shape", "flag_small", "flag_jump", "flag_hidden", "flag_fit", "flag_near", "ok"]


# --------------------------------------------------------------------------
def read_gray(path: str) -> np.ndarray:
    """All frames as uint8 (n, h, w). Colour-coded H.264 gives 3 equal channels."""
    cap = cv2.VideoCapture(path)
    if not cap.isOpened():
        raise IOError(f"cannot open {path}")
    frames = []
    while True:
        ok, f = cap.read()
        if not ok:
            break
        frames.append(f[:, :, 0] if f.ndim == 3 else f)
    cap.release()
    if not frames:
        raise IOError(f"no frames read from {path}")
    return np.stack(frames)


def _fill_holes(mask: np.ndarray) -> np.ndarray:
    """Fill holes (e.g. glints inside the pupil) of a 0/1 mask.

    The background is found by a flood fill from outside the image: a frame
    of background pixels is added first, so the fill also works when the
    image corner itself is dark (2026-12-24: a dark top-left corner was
    taken as background seed while it belonged to the mask, and the whole
    image became one blob, so no pupil was found).
    """
    h, w = mask.shape
    ff = np.zeros((h + 2, w + 2), np.uint8)
    ff[1:-1, 1:-1] = mask * 255
    seed_mask = np.zeros((h + 4, w + 4), np.uint8)
    cv2.floodFill(ff, seed_mask, (0, 0), 128)   # background reachable from outside
    return (ff[1:-1, 1:-1] != 128).astype(np.uint8)


def pupil_mask(img: np.ndarray, g: np.ndarray, thr: float, P: "Params"):
    """Dark mask with occluders (glints, whiskers, hairs) bridged.

    Occluders = thin bright structures (white top-hat > P.bright_tophat).
    Where an occluder lies inside the dark area (dark on both sides), it is
    counted as pupil; outside the pupil it is not. Returns (mask, occluder).
    """
    se = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (P.bridge, P.bridge))
    tophat = cv2.morphologyEx(img, cv2.MORPH_TOPHAT, se)
    occ = ((tophat > P.bright_tophat) | (img >= P.sat)).astype(np.uint8)
    # include the blurred halo around each occluder (it is neither dark nor bright)
    occ = cv2.dilate(occ, np.ones((P.glint_dilate, P.glint_dilate), np.uint8))
    dark = (g < thr).astype(np.uint8)
    bridged = cv2.morphologyEx(dark | occ, cv2.MORPH_CLOSE, se) & occ
    mask = dark | (bridged & cv2.dilate(dark, se))
    mask = cv2.morphologyEx(mask, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8))
    return _fill_holes(mask), occ


def estimate_levels(frames: np.ndarray, thr: float, P: "Params | None" = None) -> dict:
    """Pupil threshold for one movie, from its median image.

    The threshold is raised step by step from the darkest pixels; at each step
    the round dark blobs are scored (circularity x contrast with a ring around
    them). The best blob gives the pupil level (inside) and the iris level
    (ring); the threshold is pupil + thr * (iris - pupil). This works both for
    a large high-contrast pupil (Kowa, 2026-12) and a small low-contrast one
    with many glints (recordings before 2026-11).
    """
    P = P or Params()
    med = np.median(frames[:: max(1, len(frames) // 20)], axis=0).astype(np.uint8)
    g = cv2.GaussianBlur(med, (P.blur, P.blur), 0)
    h, w = g.shape
    lo, hi = np.percentile(g, [0.5, 60])
    best = None
    for t in np.arange(lo + 1, hi, 1.0):
        mask, _ = pupil_mask(med, g, t, P)
        n, lab, st, _ = cv2.connectedComponentsWithStats(mask, 8)
        for k in range(1, n):
            x, y, bw, bh, area = st[k]
            if area < P.min_area or area > 0.25 * h * w:
                continue
            if x == 0 or y == 0 or x + bw >= w or y + bh >= h:
                continue
            blob = (lab == k).astype(np.uint8)
            cnts, _ = cv2.findContours(blob, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
            c = max(cnts, key=cv2.contourArea)
            per = cv2.arcLength(c, True)
            circ = 4 * np.pi * area / per ** 2 if per else 0
            if circ < P.circ_min:
                continue
            r = max(3, int(np.sqrt(area / np.pi) * 0.4))
            ring = cv2.dilate(blob, np.ones((2 * r + 1, 2 * r + 1), np.uint8)) & (1 - blob)
            inside = float(np.median(med[blob > 0]))
            outside = float(np.median(med[ring > 0]))
            contrast = (outside - inside) / max(outside, 1.0)
            score = circ * contrast * np.sqrt(area)
            if best is None or score > best[0]:
                best = (score, inside, outside, t, area, circ)
    if best is None:
        # fall back: darkest 2 % vs median
        p2, p50 = np.percentile(g, [2, 50])
        return {"pupil_level": float(p2), "iris_level": float(p50),
                "threshold": float(p2 + thr * (p50 - p2)), "ratio": float(p50 / max(p2, 1)),
                "found": False}
    _, pupil, iris, t, area, circ = best
    return {"pupil_level": pupil, "iris_level": iris,
            "threshold": pupil + thr * (iris - pupil), "ratio": iris / max(pupil, 1.0),
            "found": True, "area_px": float(area), "circularity": float(circ)}


def _nan_row() -> dict:
    return {k: np.nan for k in ["cx", "cy", "major", "minor", "angle", "area",
                                "glint_x", "glint_y", "resid", "hidden_frac"]}


def detect_frame(img: np.ndarray, thr: float, P: Params, prev_xy=None) -> dict:
    """Pupil ellipse and glint of one frame."""
    out = _nan_row()
    h, w = img.shape
    g = cv2.GaussianBlur(img, (P.blur, P.blur), 0)
    sat = (img >= P.sat).astype(np.uint8)
    dark = (g < thr).astype(np.uint8)
    mask, occ = pupil_mask(img, g, thr, P)
    hidden = occ
    n, lab, stats, cents = cv2.connectedComponentsWithStats(mask, 8)

    cands = []
    for k in range(1, n):
        x, y, bw, bh, area = stats[k]
        if area < P.min_area or x == 0 or y == 0 or x + bw >= w or y + bh >= h:
            continue
        blob = (lab == k)
        if dark[blob].mean() < 0.5:
            continue
        cnts, _ = cv2.findContours(blob.astype(np.uint8), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
        c = max(cnts, key=cv2.contourArea)
        per = cv2.arcLength(c, True)
        if per == 0 or 4 * np.pi * area / per ** 2 < P.circ_min:
            continue
        cands.append((k, area, c))
    if not cands:
        return out
    if prev_xy is not None and len(cands) > 1 and np.all(np.isfinite(prev_xy)):
        k, area, c = min(cands, key=lambda t: np.hypot(*(cents[t[0]] - prev_xy)))
    else:
        k, area, c = max(cands, key=lambda t: t[1])

    pts = c[:, 0, :]
    keep = hidden[pts[:, 1], pts[:, 0]] == 0
    out["hidden_frac"] = float(1 - keep.mean())
    use = pts[keep] if keep.sum() >= 6 else pts
    if len(use) < 6:
        return out
    (cx, cy), (a, b), ang = cv2.fitEllipse(use.astype(np.float32))
    major, minor = max(a, b), min(a, b)
    ang_major = (ang if a >= b else ang + 90) % 180   # direction of the major axis
    out.update(cx=cx, cy=cy, major=major, minor=minor, angle=ang_major, area=float(area))

    # outline distance from the ellipse (in units of the radius -> px)
    th = np.deg2rad(ang)
    dx, dy = use[:, 0] - cx, use[:, 1] - cy
    u = (dx * np.cos(th) + dy * np.sin(th)) / (a / 2)
    v = (-dx * np.sin(th) + dy * np.cos(th)) / (b / 2)
    out["resid"] = float(np.median(np.abs(np.hypot(u, v) - 1)) * (a + b) / 4)

    # glint: saturated blob nearest to the pupil, within one diameter
    ns, slab, sst, scen = cv2.connectedComponentsWithStats(sat, 8)
    if ns > 1:
        d = np.hypot(scen[1:, 0] - cx, scen[1:, 1] - cy)
        j = int(np.argmin(d))
        if d[j] < major:
            out["glint_x"], out["glint_y"] = map(float, scen[1 + j])
    return out


def track_movie(frames: np.ndarray, P: Params, levels: dict | None = None):
    """DataFrame (one row per frame) and the levels used."""
    if levels is None:
        levels = estimate_levels(frames, P.thr, P)
    rows, prev = [], None
    for f in frames:
        r = detect_frame(f, levels["threshold"], P, prev)
        rows.append(r)
        if np.isfinite(r["cx"]):
            prev = np.array([r["cx"], r["cy"]])
    df = pd.DataFrame(rows)
    df.insert(0, "frame", np.arange(len(df)))
    df["dia"] = df["major"]
    add_flags(df, P)
    return df, levels


def add_flags(df: pd.DataFrame, P: Params) -> None:
    det = np.isfinite(df["cx"])
    df["detected"] = det
    med_area = np.nanmedian(df["area"]) if det.any() else np.nan
    df["flag_shape"] = det & (df["minor"] / df["major"] < P.shape_min)
    df["flag_small"] = det & (df["area"] < P.small_frac * med_area)
    step = np.hypot(df["cx"].diff(), df["cy"].diff())
    df["flag_jump"] = det & (step > P.jump_px)
    df["flag_hidden"] = det & (df["hidden_frac"] > P.hidden_frac_max)
    df["flag_fit"] = det & (df["resid"] > P.resid_max)
    blinkish = (~det | df["flag_shape"] | df["flag_small"]).to_numpy()
    if P.pad_frames > 0 and blinkish.any():
        k = np.ones(2 * P.pad_frames + 1)
        near = np.convolve(blinkish.astype(float), k, mode="same") > 0
    else:
        near = np.zeros(len(df), bool)
    df["flag_near"] = det & near & ~blinkish
    flags = df[["flag_shape", "flag_small", "flag_jump", "flag_hidden", "flag_fit",
                "flag_near"]].any(axis=1)
    df["ok"] = det & ~flags


# --------------------------------------------------------------------------
def load_frames_mat(path: str) -> dict:
    """frame_t_rel, frame_t_stim, stim_on_rel, um_per_px from trial_XXX_frames.mat."""
    out = {"t_rel": None, "t_stim": None, "stim_on_rel": np.nan, "um_per_px": np.nan}
    if not os.path.isfile(path):
        return out
    try:
        import scipy.io as sio
        m = sio.loadmat(path, squeeze_me=True, struct_as_record=False)
    except NotImplementedError:  # MATLAB v7.3 (HDF5)
        import h5py
        with h5py.File(path, "r") as f:
            for k_out, k_in in (("t_rel", "frame_t_rel"), ("t_stim", "frame_t_stim")):
                if k_in in f:
                    out[k_out] = np.array(f[k_in]).ravel()
        return out
    for k_out, k_in in (("t_rel", "frame_t_rel"), ("t_stim", "frame_t_stim")):
        if k_in in m:
            out[k_out] = np.atleast_1d(np.asarray(m[k_in], float))
    if "stim_on_rel" in m:
        out["stim_on_rel"] = float(np.asarray(m["stim_on_rel"], float))
    s = m.get("session")
    if s is not None and hasattr(s, "um_per_px"):
        try:
            out["um_per_px"] = float(s.um_per_px)
        except (TypeError, ValueError):
            pass
    return out


def find_trials(folder: str) -> list[tuple[str, str]]:
    """(trial name, movie path); mp4 preferred over avi."""
    names = {}
    for p in glob.glob(os.path.join(folder, "trial_*.*")):
        m = re.match(r"(trial_\d+)\.(mp4|avi)$", os.path.basename(p))
        if m and not p.endswith(".tmp.mp4"):
            if m.group(2) == "mp4" or m.group(1) not in names:
                names[m.group(1)] = p
    return sorted(names.items())


def analyze_session(folder: str, out: str | None, P: Params, overlay: int = 0,
                    trials: list[tuple[str, str]] | None = None,
                    threshold: float | None = None, merge: bool = False) -> pd.DataFrame:
    """threshold: fixed grey level instead of the automatic one.
    merge: only `trials` are analysed; the rows of the other trials in an
    existing pupil_summary.csv and their trial_XXX_pupil.csv are kept, and
    pupil_summary.csv, pupil_session.mat and pupil_overview.png are rebuilt
    from all of them."""
    out = out or os.path.join(folder, "pupil")
    os.makedirs(out, exist_ok=True)
    if trials is None:
        trials = find_trials(folder)
    if not trials:
        sys.exit(f"no trial_XXX.mp4 / .avi in {folder}")
    print(f"{len(trials)} trials in {folder} -> {out}")

    summary, per_trial = [], {}
    for name, movie in trials:
        t0 = time.time()
        try:
            frames = read_gray(movie)
        except IOError as e:
            print(f"{name}: {e}")
            summary.append({"trial": name, "movie": os.path.basename(movie), "error": str(e)})
            continue
        if threshold is None:
            df, lv = track_movie(frames, P)
        else:
            df, lv = track_movie(frames, P, levels={
                "pupil_level": np.nan, "iris_level": np.nan,
                "threshold": float(threshold), "ratio": np.nan})
        fm = load_frames_mat(os.path.join(folder, f"{name}_frames.mat"))
        n = len(df)
        for col in ("t_rel", "t_stim"):
            t = fm[col]
            df[col] = t[:n] if t is not None and len(t) >= n else np.nan
        umpx = fm["um_per_px"] if np.isfinite(fm["um_per_px"]) else P.um_per_px
        df["dia_mm"] = df["dia"] * umpx / 1000
        df = df[COLUMNS]
        df.to_csv(os.path.join(out, f"{name}_pupil.csv"), index=False, float_format="%.4f")
        per_trial[name] = df
        ok = df["ok"].to_numpy()
        row = {
            "trial": name, "movie": os.path.basename(movie), "frames": n,
            "frames_mat": fm["t_rel"] is not None,
            "detected": int(df["detected"].sum()), "ok": int(ok.sum()),
            "dia_median_px": float(np.nanmedian(df.loc[ok, "dia"])) if ok.any() else np.nan,
            "dia_median_mm": float(np.nanmedian(df.loc[ok, "dia_mm"])) if ok.any() else np.nan,
            "cx_sd_px": float(np.nanstd(df.loc[ok, "cx"])) if ok.any() else np.nan,
            "cy_sd_px": float(np.nanstd(df.loc[ok, "cy"])) if ok.any() else np.nan,
            "glint_found": int(np.isfinite(df["glint_x"]).sum()),
            "um_per_px": umpx, "stim_on_rel": fm["stim_on_rel"],
            "pupil_level": lv["pupil_level"], "iris_level": lv["iris_level"],
            "ratio": lv["ratio"], "threshold": lv["threshold"],
            "threshold_set": "auto" if threshold is None else "manual",
            "seconds": time.time() - t0,
        }
        for f in ("flag_shape", "flag_small", "flag_jump", "flag_hidden", "flag_fit", "flag_near"):
            row[f] = int(df[f].sum())
        summary.append(row)
        print(f"{name}: ok {row['ok']}/{n} (detected {row['detected']}), "
              f"dia {row['dia_median_px']:.1f} px = {row['dia_median_mm']:.2f} mm, "
              f"threshold {lv['threshold']:.1f} ({row['threshold_set']}), "
              f"{row['seconds']:.1f} s")
        if overlay > 0 and len(per_trial) <= overlay:
            plot_qc(frames, df, os.path.join(out, f"pupil_qc_{name}.png"), name)

    S = pd.DataFrame(summary)
    if merge:
        S, per_trial = _merge_previous(S, per_trial, out)
    S.to_csv(os.path.join(out, "pupil_summary.csv"), index=False, float_format="%.4f")
    save_mat(per_trial, os.path.join(out, "pupil_session.mat"), P)
    if per_trial:
        plot_overview(per_trial, os.path.join(out, "pupil_overview.png"), folder)
    tot = S["frames"].sum() if "frames" in S else 0
    okt = S["ok"].sum() if "ok" in S else 0
    print(f"Done: {len(per_trial)} trials, ok {okt}/{tot} frames. Results in {out}")
    return S


def _merge_previous(S: pd.DataFrame, per_trial: dict, out: str):
    """Add the other trials of an earlier run in `out` (summary rows and
    trial_XXX_pupil.csv) to the trials just analysed."""
    path = os.path.join(out, "pupil_summary.csv")
    if os.path.isfile(path):
        old = pd.read_csv(path)
        if "threshold_set" not in old:
            old["threshold_set"] = "auto"
        old = old[~old["trial"].isin(S["trial"])]
        S = pd.concat([old, S], ignore_index=True)
        S = S.sort_values("trial").reset_index(drop=True)
    per_trial = dict(per_trial)
    for name in S["trial"]:
        csv = os.path.join(out, f"{name}_pupil.csv")
        if name not in per_trial and os.path.isfile(csv):
            per_trial[name] = pd.read_csv(csv)
    return S, per_trial


# --------------------------------------------------------------------------
def save_mat(per_trial: dict, path: str, P: Params) -> None:
    """Arrays [trial x frame] for MATLAB (NaN-padded)."""
    import scipy.io as sio
    names = sorted(per_trial)
    nmax = max(len(per_trial[n]) for n in names)
    d = {"trial": np.array(names, dtype=object), "params": asdict(P),
         "columns_note": "rows = trials (see trial), columns = frames; see pupil_track.py"}
    for col in ("t_rel", "t_stim", "cx", "cy", "dia", "dia_mm", "minor", "angle",
                "glint_x", "glint_y", "ok", "detected"):
        a = np.full((len(names), nmax), np.nan)
        for i, n in enumerate(names):
            v = per_trial[n][col].to_numpy(dtype=float)
            a[i, :len(v)] = v
        d[col] = a
    sio.savemat(path, d, do_compression=True)


def plot_overview(per_trial: dict, path: str, folder: str) -> None:
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    names = sorted(per_trial)
    use_stim = all(np.isfinite(per_trial[n]["t_stim"]).any() for n in names)
    tcol = "t_stim" if use_stim else ("t_rel" if all(np.isfinite(per_trial[n]["t_rel"]).any()
                                                     for n in names) else "frame")
    xl = {"t_stim": "time from stimulus onset (s)", "t_rel": "time from trigger (s)",
          "frame": "frame"}[tcol]
    fig, ax = plt.subplots(2, 2, figsize=(11, 7))
    for n in names:
        df = per_trial[n]
        t = df[tcol].to_numpy(float)
        ok = df["ok"].to_numpy(bool)
        det = df["detected"].to_numpy(bool)
        for a_, col in ((ax[0, 0], "dia"), (ax[1, 0], "cx"), (ax[1, 1], "cy")):
            v = df[col].to_numpy(float)
            a_.plot(t, np.where(ok, v, np.nan), lw=0.8, alpha=0.7)      # ok: line
            bad = det & ~ok
            if bad.any():                                               # flagged: grey dots
                a_.plot(t[bad], v[bad], ".", color="0.6", ms=3, zorder=0)
            if (~det).any():                                            # not found: red ticks
                a_.plot(t[~det], np.zeros((~det).sum()), "|", color="red", ms=8,
                        transform=a_.get_xaxis_transform(), clip_on=False)
    ax[0, 0].text(0.01, 0.02, "line: ok   grey dots: flagged (not ok)   red ticks: no pupil",
                  transform=ax[0, 0].transAxes, fontsize=7, color="0.3")
    ax[0, 0].set_ylabel("pupil diameter (px)")
    ax[1, 0].set_ylabel("pupil x (px)")
    ax[1, 1].set_ylabel("pupil y (px)")
    for a_ in (ax[0, 0], ax[1, 0], ax[1, 1]):
        a_.set_xlabel(xl)
        if tcol == "t_stim":
            a_.axvline(0, color="k", lw=0.8, ls="--")
    okr = [per_trial[n]["ok"].mean() * 100 for n in names]
    ax[0, 1].bar(range(len(names)), okr, color="#4a7ab0")
    ax[0, 1].set_ylim(0, 105)
    ax[0, 1].set_ylabel("ok frames (%)")
    ax[0, 1].set_xlabel("trial")
    ax[0, 1].set_xticks(range(len(names)))
    ax[0, 1].set_xticklabels([n.replace("trial_", "") for n in names], rotation=90, fontsize=7)
    fig.suptitle(os.path.basename(os.path.normpath(folder)))
    fig.tight_layout()
    fig.savefig(path, dpi=120)
    plt.close(fig)


def plot_qc(frames: np.ndarray, df: pd.DataFrame, path: str, title: str) -> None:
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    from matplotlib.patches import Ellipse
    idx = np.linspace(0, len(frames) - 1, 6).astype(int)
    bad = df.index[df["detected"] & ~df["ok"]].tolist()
    if bad:
        idx[-1] = bad[0]   # show one flagged frame if there is one
    fig, axs = plt.subplots(1, 6, figsize=(15, 3))
    for a_, i in zip(axs, idx):
        a_.imshow(frames[i], cmap="gray", vmin=0, vmax=255)
        r = df.iloc[i]
        if r["detected"]:
            col = "lime" if r["ok"] else "red"
            a_.add_patch(Ellipse((r["cx"], r["cy"]), r["major"], r["minor"], angle=r["angle"],
                                 fill=False, color=col, lw=1))
            a_.plot(r["cx"], r["cy"], "+", color=col, ms=6)
        if np.isfinite(r["glint_x"]):
            a_.plot(r["glint_x"], r["glint_y"], "x", color="cyan", ms=5)
        flags = [f[5:] for f in ("flag_shape", "flag_small", "flag_jump", "flag_hidden", "flag_fit",
                                 "flag_near") if r[f]]
        a_.set_title(f"frame {i}" + (f"\n{','.join(flags)}" if flags else ""), fontsize=8)
        a_.axis("off")
    fig.suptitle(f"{title}  (green ok, red flagged, cyan x glint)", fontsize=9)
    fig.tight_layout()
    fig.savefig(path, dpi=110)
    plt.close(fig)


# --------------------------------------------------------------------------
def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("session", help="Movie_N folder with trial_XXX.mp4 (or .avi) and "
                    "trial_XXX_frames.mat, or one movie file")
    ap.add_argument("--out", default=None, help="output folder (default <session>/pupil)")
    ap.add_argument("--thr", type=float, default=Params.thr,
                    help="threshold between pupil (0) and iris (1) level (default 0.5)")
    ap.add_argument("--sat", type=int, default=Params.sat, help="glint level (default 250)")
    ap.add_argument("--um-per-px", type=float, default=Params.um_per_px,
                    help="used if frames.mat has no session.um_per_px (default 22)")
    ap.add_argument("--min-area", type=int, default=Params.min_area,
                    help="smallest pupil area in px^2 (default 20, about 5 px across)")
    ap.add_argument("--threshold", type=float, default=None,
                    help="fixed threshold (grey level 0-255) instead of the automatic one; "
                         "see 'threshold' in pupil_summary.csv for the usual values")
    ap.add_argument("--trials", type=int, nargs="+", default=None,
                    help="analyse only these trial numbers (e.g. --trials 323 324) and keep "
                         "the results of the other trials")
    ap.add_argument("--overlay", type=int, default=3,
                    help="QC images for the first N trials (default 3, 0 = none)")
    a = ap.parse_args(argv)
    P = Params(thr=a.thr, sat=a.sat, um_per_px=a.um_per_px, min_area=a.min_area)
    path = os.path.abspath(a.session)
    if os.path.isfile(path):
        # one movie: results go to the pupil folder next to it
        folder = os.path.dirname(path)
        name = re.match(r"(trial_\d+)\.", os.path.basename(path))
        if not name:
            sys.exit(f"not a trial_XXX movie: {path}")
        analyze_session(folder, a.out, P, overlay=a.overlay, trials=[(name.group(1), path)],
                        threshold=a.threshold, merge=True)
    elif os.path.isdir(path):
        trials = None
        if a.trials:
            allt = dict(find_trials(path))
            want = [f"trial_{k:03d}" for k in a.trials]
            missing = [w for w in want if w not in allt]
            if missing:
                sys.exit(f"not found in {path}: {', '.join(missing)}")
            trials = [(w, allt[w]) for w in want]
        elif a.threshold is not None:
            print("note: --threshold without --trials applies to every trial")
        analyze_session(path, a.out, P, overlay=a.overlay, trials=trials,
                        threshold=a.threshold, merge=trials is not None)
    else:
        sys.exit(f"not found: {path}")


if __name__ == "__main__":
    main()

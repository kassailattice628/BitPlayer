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

Output (default: <session>/pupil/):
    trial_XXX_pupil.csv   one row per frame (see COLUMNS below)
    pupil_summary.csv     one row per trial
    pupil_session.mat     the same data as arrays [trial x frame] for MATLAB
    pupil_overview.png    diameter and position of all trials, ok rate
    pupil_qc_trial_XXX.png  frames with the fitted ellipse (--overlay N)

Method (tested 2026-12-10 on Movie_7: 200/200 frames, centre jitter
0.05 px, about 1 ms per frame):
 1. Threshold per trial from the median image: Otsu on the darker half
    separates the eye from skin and fur, a second Otsu inside the eye
    separates pupil from iris; threshold = pupil level + thr * (iris -
    pupil level), thr = 0.5.
 2. Glint = pixels >= sat (250), dilated; counted as pupil so that it does
    not cut a hole in it.
 3. Pupil = the largest dark, round (circularity >= 0.6) blob that does
    not touch the image border; when several qualify, the one nearest to
    the previous frame's pupil.
 4. Ellipse fit (cv2.fitEllipse) to the blob outline without the points
    next to the glint.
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
    glint_frac    fraction of the outline removed next to the glint
    detected      a pupil was found
    flag_shape    minor/major < 0.75 (eyelid or lashes on the pupil?)
    flag_small    area < 60% of the trial median (blink, eyelid)
    flag_jump     centre moved > 8 px from the previous frame
    flag_glint    glint_frac > 0.3 (outline mostly hidden by the glint)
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
    min_area: int = 100       # smallest pupil area (px^2)
    circ_min: float = 0.6     # smallest circularity 4*pi*A/P^2
    glint_dilate: int = 5     # glint mask dilation (px)
    blur: int = 5             # Gaussian blur kernel before thresholding
    shape_min: float = 0.75   # flag_shape below this minor/major
    small_frac: float = 0.6   # flag_small below this fraction of median area
    jump_px: float = 8.0      # flag_jump above this displacement per frame
    glint_frac_max: float = 0.3
    resid_max: float = 1.0
    pad_frames: int = 3       # flag_near: frames this close to a blink-like frame
    um_per_px: float = 22.0   # used when frames.mat has no session.um_per_px


COLUMNS = ["frame", "t_rel", "t_stim", "cx", "cy", "major", "minor", "angle", "dia",
           "dia_mm", "area", "glint_x", "glint_y", "resid", "glint_frac", "detected",
           "flag_shape", "flag_small", "flag_jump", "flag_glint", "flag_fit", "flag_near", "ok"]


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


def estimate_levels(frames: np.ndarray, thr: float) -> dict:
    """Pupil and iris grey levels from the median image (two Otsu steps)."""
    med = np.median(frames[:: max(1, len(frames) // 20)], axis=0).astype(np.uint8)
    low = med[med < np.median(med)].reshape(-1, 1)
    t1, _ = cv2.threshold(low, 0, 255, cv2.THRESH_BINARY + cv2.THRESH_OTSU)
    eye = med[med < t1].reshape(-1, 1)
    t2, _ = cv2.threshold(eye, 0, 255, cv2.THRESH_BINARY + cv2.THRESH_OTSU)
    pupil = float(np.median(eye[eye < t2]))
    iris = float(np.median(eye[eye >= t2]))
    return {"pupil_level": pupil, "iris_level": iris,
            "threshold": pupil + thr * (iris - pupil), "ratio": iris / max(pupil, 1.0)}


def _nan_row() -> dict:
    return {k: np.nan for k in ["cx", "cy", "major", "minor", "angle", "area",
                                "glint_x", "glint_y", "resid", "glint_frac"]}


def detect_frame(img: np.ndarray, thr: float, P: Params, prev_xy=None) -> dict:
    """Pupil ellipse and glint of one frame."""
    out = _nan_row()
    h, w = img.shape
    g = cv2.GaussianBlur(img, (P.blur, P.blur), 0)
    sat = (img >= P.sat).astype(np.uint8)
    glint = cv2.dilate(sat, np.ones((P.glint_dilate, P.glint_dilate), np.uint8))
    dark = (g < thr).astype(np.uint8)
    mask = cv2.morphologyEx(dark | glint, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8))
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
    keep = glint[pts[:, 1], pts[:, 0]] == 0
    out["glint_frac"] = float(1 - keep.mean())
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
        levels = estimate_levels(frames, P.thr)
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
    df["flag_glint"] = det & (df["glint_frac"] > P.glint_frac_max)
    df["flag_fit"] = det & (df["resid"] > P.resid_max)
    blinkish = (~det | df["flag_shape"] | df["flag_small"]).to_numpy()
    if P.pad_frames > 0 and blinkish.any():
        k = np.ones(2 * P.pad_frames + 1)
        near = np.convolve(blinkish.astype(float), k, mode="same") > 0
    else:
        near = np.zeros(len(df), bool)
    df["flag_near"] = det & near & ~blinkish
    flags = df[["flag_shape", "flag_small", "flag_jump", "flag_glint", "flag_fit",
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


def analyze_session(folder: str, out: str | None, P: Params, overlay: int = 0) -> pd.DataFrame:
    out = out or os.path.join(folder, "pupil")
    os.makedirs(out, exist_ok=True)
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
        df, lv = track_movie(frames, P)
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
            "seconds": time.time() - t0,
        }
        for f in ("flag_shape", "flag_small", "flag_jump", "flag_glint", "flag_fit", "flag_near"):
            row[f] = int(df[f].sum())
        summary.append(row)
        print(f"{name}: ok {row['ok']}/{n} (detected {row['detected']}), "
              f"dia {row['dia_median_px']:.1f} px = {row['dia_median_mm']:.2f} mm, "
              f"ratio {lv['ratio']:.2f}, {row['seconds']:.1f} s")
        if overlay > 0 and len(per_trial) <= overlay:
            plot_qc(frames, df, os.path.join(out, f"pupil_qc_{name}.png"), name)

    S = pd.DataFrame(summary)
    S.to_csv(os.path.join(out, "pupil_summary.csv"), index=False, float_format="%.4f")
    save_mat(per_trial, os.path.join(out, "pupil_session.mat"), P)
    if per_trial:
        plot_overview(per_trial, os.path.join(out, "pupil_overview.png"), folder)
    tot = S["frames"].sum() if "frames" in S else 0
    okt = S["ok"].sum() if "ok" in S else 0
    print(f"Done: {len(per_trial)} trials, ok {okt}/{tot} frames. Results in {out}")
    return S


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
        flags = [f[5:] for f in ("flag_shape", "flag_small", "flag_jump", "flag_glint", "flag_fit",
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
    ap.add_argument("session", help="Movie_N folder with trial_XXX.mp4 (or .avi) and trial_XXX_frames.mat")
    ap.add_argument("--out", default=None, help="output folder (default <session>/pupil)")
    ap.add_argument("--thr", type=float, default=Params.thr,
                    help="threshold between pupil (0) and iris (1) level (default 0.5)")
    ap.add_argument("--sat", type=int, default=Params.sat, help="glint level (default 250)")
    ap.add_argument("--um-per-px", type=float, default=Params.um_per_px,
                    help="used if frames.mat has no session.um_per_px (default 22)")
    ap.add_argument("--overlay", type=int, default=3,
                    help="QC images for the first N trials (default 3, 0 = none)")
    a = ap.parse_args(argv)
    P = Params(thr=a.thr, sat=a.sat, um_per_px=a.um_per_px)
    analyze_session(a.session, a.out, P, overlay=a.overlay)


if __name__ == "__main__":
    main()

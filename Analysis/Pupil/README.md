# Pupil tracking without DeepLabCut

`pupil_track.py` measures the pupil in every frame of the BitPlayer eye
movies (trial_XXX.mp4 or .avi of one Movie_N folder) and aligns the frames to
the times in trial_XXX_frames.mat.

## Run (Ubuntu)

Any Python with numpy, opencv, scipy, pandas and matplotlib (the DLC
environment has them):

```
conda activate dlc3
python pupil_track.py /path/to/20261209Camera/test/Movie_7
python pupil_track.py /path/to/Movie_7 --out ~/results/Movie_7   # results elsewhere
python pupil_track.py /path/to/Movie_7 --thr 0.45 --overlay 5     # options
```

About 1 ms per frame (0.2-0.5 s per 200-frame trial), no GPU.

## Output (default `<Movie_N>/pupil/`)

| file | content |
|---|---|
| `trial_XXX_pupil.csv` | one row per frame: time from trigger / stimulus, pupil centre, ellipse, diameter (px, mm), glint position, quality flags, `ok` |
| `pupil_summary.csv` | one row per trial: ok frames, median diameter, contrast (iris/pupil), threshold, flag counts |
| `pupil_session.mat` | the same as arrays [trial x frame] for MATLAB (`cx`, `cy`, `dia`, `dia_mm`, `ok`, `t_rel`, `t_stim`, ...) |
| `pupil_overview.png` | diameter and position of all trials, ok frames per trial |
| `pupil_qc_trial_XXX.png` | 6 frames with the fitted ellipse (green ok, red flagged) for the first trials |

Use only frames with `ok = True`. The pupil diameter is the major axis of the
ellipse (the camera looks at the eye at an angle). For eye position corrected
for head or camera drift, use `cx - glint_x`, `cy - glint_y`.

## Method

1. Threshold per trial: two Otsu steps on the median image (skin/eye, then
   pupil/iris); threshold half way between the pupil and iris levels (`--thr`).
2. Glint (>= 250) counted as pupil, so that it does not cut a hole.
3. Pupil = largest dark, round blob not touching the border (nearest to the
   previous frame when several).
4. Ellipse fit to the outline without the points next to the glint.

Quality flags (`ok` is False if any is set): `flag_shape` (minor/major < 0.75),
`flag_small` (area < 60% of the trial median), `flag_jump` (> 8 px per frame),
`flag_glint` (> 30% of the outline hidden by the glint), `flag_fit` (outline
> 1 px from the ellipse), `flag_near` (within 3 frames of a blink-like frame).

## Tests (2026-12-10)

- Movie_7 trial_001 (Kowa, 224 x 184 px, awake, no stimulus): 200/200 frames
  ok, diameter 48-53 px (1.1 mm), centre jitter about 0.05 px; mp4 and avi
  give the same result.
- Same movie with a simulated blink (eyelid closing over 10 frames, closed 6,
  opening 10) and a hair across the pupil for 11 frames: every affected frame
  and 3 frames on each side were flagged; the remaining ok frames stayed within
  the normal range.

Not yet tested: recordings with stimuli (small pupils, glint on the pupil
edge), saccades, real blinks, albino mice. Compare with DeepLabCut on the same
movies before relying on it.

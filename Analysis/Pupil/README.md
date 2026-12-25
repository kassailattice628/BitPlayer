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
python pupil_track.py /path/to/Movie_7 --min-area 20               # smallest pupil (px^2)
python pupil_track.py /path/to/Movie_7 --trials 324 --threshold 33  # redo one trial
```

About 1 ms per frame (0.2-0.5 s per 200-frame trial), no GPU.

## Redo trials with a fixed threshold

The threshold is set per trial from the movie itself. When the eye is half
closed for most of a trial, that can go wrong: the trial gets 0 ok frames and
a `threshold` in `pupil_summary.csv` far above the other trials (2026-12-24,
Movie_1 trial_324: 63.5, the others 29-35). Redo such a trial with a fixed
grey level near the other trials' values:

```
python pupil_track.py /path/to/Movie_1 --trials 324 --threshold 33
python pupil_track.py /path/to/Movie_1 --trials 323 324 --threshold 33 --overlay 2
```

Only the listed trials are analysed again. The other trials' results are kept,
and `pupil_summary.csv`, `pupil_session.mat` and `pupil_overview.png` are
rebuilt from all trials. The column `threshold_set` says `manual` for these
trials (`pupil_level`, `iris_level` and `ratio` are then empty). A single
movie (`pupil_track.py .../trial_324.mp4`) is merged in the same way.
`--threshold` without `--trials` applies to every trial.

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

1. Threshold per trial: raised from the darkest pixels of the median image;
   the roundest blob that is darker than its surroundings gives the pupil and
   iris levels; threshold half way between them (`--thr`).
2. Occluders = thin bright structures (glints, whiskers, hairs). Inside the
   pupil they count as pupil, so a whisker across the pupil does not split it.
3. Pupil = largest dark, round blob not touching the border (nearest to the
   previous frame when several), at least `--min-area` px^2 (default 20, about
   5 px across; was 100 before 2026-12-24, which lost pupils under 11 px).
4. Ellipse fit to the outline without the points next to an occluder.

Quality flags (`ok` is False if any is set): `flag_shape` (minor/major < 0.75),
`flag_small` (area < 60% of the trial median), `flag_jump` (> 8 px per frame),
`flag_hidden` (> 50% of the outline hidden by glints, whiskers or hairs), `flag_fit` (outline
> 1 px from the ellipse), `flag_near` (within 3 frames of a blink-like frame).

## Tests (2026-12-10)

- Movie_7 trial_001 (Kowa, 224 x 184 px, awake, no stimulus): 200/200 frames
  ok, diameter 48-53 px (1.1 mm), centre jitter about 0.05 px; mp4 and avi
  give the same result.
- Same movie with a simulated blink (eyelid closing over 10 frames, closed 6,
  opening 10): every affected frame and 3 frames on each side were flagged.
  A simulated hair across the pupil (11 frames) is bridged: those frames stay
  ok with the same centre as their neighbours.
- A frame of an older recording (2026-09-16: low contrast, several glints, a
  whisker across the pupil): pupil found including the part above the whisker.

Not yet tested: recordings with stimuli (small pupils, glint on the pupil
edge), saccades, real blinks, albino mice. Compare with DeepLabCut on the same
movies before relying on it.

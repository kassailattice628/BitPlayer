function E = Get_eye_movement_trials(pupil_file, ParamsSave, SaveTimestamps, thr_px, trials)
% Trials in which the eye moved before or during the stimulus, from the
% pupil results of pupil_track.py (Movie_N/pupil/pupil_session.mat).
%
%   E = Get_eye_movement_trials(pupil_file, ParamsSave, SaveTimestamps, thr_px)
%   E = Get_eye_movement_trials(..., trials)    % only these trial numbers
%
% Window: every camera frame before the stimulus onset (about 0.22 s with
% the present camera settings) and the stimulus (ON to OFF of the photo
% sensor, correct_StimON_timing / correct_StimOFF_timing). If the movie
% ends before OFF, the window ends with the movie (E.cut = true).
%
% A trial is "moved" if, in the window,
%   - a frame is not ok (blink, eyelid, pupil not found), or
%   - the pupil centre (ok frames) is thr_px or more away from its median
%     position before the stimulus. This catches saccades and slow drifts.
% Trials without pupil results, or without a stimulus, are not "moved".
%
% Output (one element per trial, index = trial number n = trial_XXX):
%   E.moved     logical
%   E.reason    '' | 'blink' | 'moved' | 'blink+moved' | 'no pupil data' | 'no stim'
%   E.max_disp  largest distance from the pre-stimulus position (px)
%   E.n_notok   frames in the window that are not ok
%   E.win       [start end] of the window, time from stimulus onset (s)
%   E.cut       the movie ends before the stimulus OFF
%   E.thr_px    the threshold used
%
% 2026-12-25

nTr = size(ParamsSave, 2);
if nargin < 5 || isempty(trials)
    trials = 1:nTr;
end
E.moved = false(1, nTr);
E.reason = repmat({''}, 1, nTr);
E.max_disp = nan(1, nTr);
E.n_notok = zeros(1, nTr);
E.win = nan(nTr, 2);
E.cut = false(1, nTr);
E.thr_px = thr_px;

for n = trials(:)'
    if n < 1 || n > nTr
        continue
    end
    % Stimulus ON / OFF
    ON = [];  OFF = [];
    if isstruct(ParamsSave{1, n}) && isfield(ParamsSave{1, n}, 'stim1')
        s1 = ParamsSave{1, n}.stim1;
        if isfield(s1, 'correct_StimON_timing'),  ON  = s1.correct_StimON_timing;  end
        if isfield(s1, 'correct_StimOFF_timing'), OFF = s1.correct_StimOFF_timing; end
    end
    if isempty(ON) || ~isfinite(ON(1))
        E.reason{n} = 'no stim';
        continue
    end
    ON = ON(1);

    P = [];
    if ~isempty(pupil_file)
        P = Get_pupil_trial(pupil_file, n);
    end
    if isempty(P)
        E.reason{n} = 'no pupil data';
        continue
    end

    % Frame times from the stimulus onset
    ts = P.t_stim;
    if all(isnan(ts)) && all(isfinite(P.t_rel)) && size(SaveTimestamps, 2) >= n
        ts = SaveTimestamps(1, n) + P.t_rel - ON;
    end
    if all(isnan(ts))
        E.reason{n} = 'no pupil data';
        continue
    end
    if ~isempty(OFF) && isfinite(OFF(1)) && OFF(1) > ON
        dur = OFF(1) - ON;
    else
        dur = max(ts);
    end
    E.cut(n) = max(ts) < dur;

    ok = P.ok(:);
    ts = ts(:);
    win = isfinite(ts) & ts <= dur;              % pre-stimulus + stimulus
    E.win(n, :) = [min(ts(win)), min(dur, max(ts(win)))];
    E.n_notok(n) = sum(win & ~ok);

    pre = win & ts < 0 & ok;
    use = win & ok;
    if any(pre) && any(use)
        x0 = median(P.cx(pre));
        y0 = median(P.cy(pre));
        E.max_disp(n) = max(hypot(P.cx(use) - x0, P.cy(use) - y0));
    end

    blink = E.n_notok(n) > 0;
    moved = E.max_disp(n) >= thr_px;             % NaN -> false
    E.moved(n) = blink || moved;
    if blink && moved
        E.reason{n} = 'blink+moved';
    elseif blink
        E.reason{n} = 'blink';
    elseif moved
        E.reason{n} = 'moved';
    end
end
end

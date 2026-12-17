function Plot_camera_eye(app)
% Upper three panels in camera mode.
%
% With pupil results (pupil_track.py -> Movie_N/pupil/pupil_session.mat):
%   UIAxes_1 pupil centre X, UIAxes_2 pupil centre Y, UIAxes_3 diameter.
%   Blue = ok frames, grey dots = flagged frames (blink, eyelid, glint...).
% Without them: raw AI0 (camera strobe), AI1 and AI4. The TTL monitor is
% on AI1 until 2026-12-11 and on AI4 from 2026-12-14 (DAQ_ini.m); the
% other one is shorted (flat).
%
% Frame times: t(1, n) + t_rel (strobe-based, from trial_XXX_frames.mat).

n = app.n_in_loop;
t = app.SaveTimestamps(:, n);
data = app.SaveData(:, :, n);
xl = [min(t), max(t)];

ON = [];  OFF = [];
if numel(app.ParamsSave) >= n && isfield(app.ParamsSave{1,n}, 'stim1')
    s1 = app.ParamsSave{1,n}.stim1;
    if isfield(s1, 'correct_StimON_timing'),  ON  = s1.correct_StimON_timing;  end
    if isfield(s1, 'correct_StimOFF_timing'), OFF = s1.correct_StimOFF_timing; end
end

P = [];
if isfield(app.mainvar, 'pupil_file') && ~isempty(app.mainvar.pupil_file)
    try
        P = Get_pupil_trial(app.mainvar.pupil_file, n);
    catch ME
        warning('Plot_camera_eye:Pupil', 'Pupil results not shown (%s).', ME.message);
        P = [];
    end
end
fixY = app.Fix_YButton.Value == 1;

if ~isempty(P)
  try
    tt = t(1) + P.t_rel;
    if all(isnan(tt))
        % trial_XXX_frames.mat was missing when pupil_track.py ran:
        % take the frame times from the strobe on AI0 here.
        tt = strobe_times(data(:, 1), t, P.n_frames);
    end
    nOK = sum(P.ok);

    plot_trace(app.UIAxes_1, tt, P.cx, P.ok, xl, fixY, P.range.cx);
    title(app.UIAxes_1, sprintf('Pupil centre X  (ok %d/%d frames)', nOK, P.n_frames))
    ylabel(app.UIAxes_1, 'X (px, image)')
    Add_stim_timing(app.UIAxes_1, ON, OFF, 'Horizontal')

    plot_trace(app.UIAxes_2, tt, P.cy, P.ok, xl, fixY, P.range.cy);
    title(app.UIAxes_2, 'Pupil centre Y')
    ylabel(app.UIAxes_2, 'Y (px, down +)')
    Add_stim_timing(app.UIAxes_2, ON, OFF, 'Vertical')

    if any(isfinite(P.dia_mm))
        plot_trace(app.UIAxes_3, tt, P.dia_mm, P.ok, xl, fixY, P.range.dia_mm);
        ylabel(app.UIAxes_3, 'mm')
    else
        plot_trace(app.UIAxes_3, tt, P.dia, P.ok, xl, fixY, P.range.dia);
        ylabel(app.UIAxes_3, 'px')
    end
    title(app.UIAxes_3, 'Pupil diameter (major axis)')
    Add_stim_timing(app.UIAxes_3, ON, OFF, 'Diameter')
  catch ME
    warning('Plot_camera_eye:Pupil', 'Pupil results not shown (%s).', ME.message);
    P = [];
  end
end
if isempty(P)
    raw = {1, 'AI0 -- camera strobe (LOW = exposure)';
           2, 'AI1 -- TTL monitor until 2026-12-11 (shorted after)';
           5, 'AI4 -- TTL monitor from 2026-12-14'};
    ax = {app.UIAxes_1, app.UIAxes_2, app.UIAxes_3};
    for i = 1:3
        ch = raw{i, 1};
        if ch <= size(data, 2)
            y = data(:, ch);
        else
            y = nan(size(t));
        end
        plot_trace(ax{i}, t, y, true(size(y)), xl, false, []);
        title(ax{i}, raw{i, 2})
        ylabel(ax{i}, 'V')
        Add_stim_timing(ax{i}, ON, OFF, 'Raw')
    end
end
end

%% ------------------------------------------------------------------------
function plot_trace(ax, x, y, ok, xl, fixY, yr)
yok = y;
yok(~ok) = NaN;
plot(ax, x, yok, 'Color', [0 0.4470 0.7410])
if any(~ok)
    hold(ax, 'on')
    plot(ax, x(~ok), y(~ok), '.', 'Color', [0.65 0.65 0.65], 'MarkerSize', 6)
    hold(ax, 'off')
end
set(ax, 'XLim', xl, 'YLimMode', 'manual');
if fixY && ~isempty(yr) && all(isfinite(yr)) && yr(2) > yr(1)
    lim = yr;
else
    v = yok(isfinite(yok));
    if isempty(v)
        v = y(isfinite(y));
    end
    if isempty(v)
        return
    end
    lim = [min(v), max(v)];
end
pad = max(0.1 * diff(lim), 1e-3 * max(1, abs(lim(2))));
set(ax, 'YLim', [lim(1) - pad, lim(2) + pad]);
end

function ft = strobe_times(sig, t, nFrames)
% Start of each logged frame's exposure: the last nFrames falling edges of
% the strobe burst (the camera exposes 2 more times than it logs).
ft = nan(nFrames, 1);
lo = sig(:) < 2.5;
e = find(~lo(1:end-1) & lo(2:end)) + 1;
if numel(e) >= nFrames
    ft = t(e(end - nFrames + 1:end));
elseif numel(e) > 2
    k = min(nFrames, numel(e) - 2);
    ft(1:k) = t(e(3:2 + k));
end
end

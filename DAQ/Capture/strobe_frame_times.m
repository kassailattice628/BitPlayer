function [frame_t, info] = strobe_frame_times(sig, t, nFrames, cfg, nSkipExpected)
% Time of each logged movie frame, from the camera strobe on the DAQ.
%
%   [frame_t, info] = strobe_frame_times(sig, t, nFrames, cfg, nSkipExpected)
%
%   sig     : strobe signal (V), one trial of CaptureData(:, cfg.strobe_ch)
%   t       : DAQ timestamps of sig (s), CaptureTimestamps
%   nFrames : number of frames in the movie of this trial
%   cfg     : camera_config()
%   nSkipExpected : exposures before the first logged frame
%                   (2 + TriggerFrameDelay, measured 2026-12-07)
%
%   frame_t : nFrames x 1, DAQ time (s) of the START of each frame's
%             exposure (falling edge of the strobe). NaN if unknown.
%   info    : struct with counts, frame interval and a warning text.
%
% The camera exposes nSkipExpected times more than it logs; the logged
% frames are the LAST nFrames exposures of the burst that starts at the
% trigger. If the burst runs past the end of the DAQ capture, the last
% exposures are not seen, and the frames are aligned from the start
% (skipping nSkipExpected) instead.

sig = sig(:);
t = t(:);
dt = median(diff(t));

lo = sig < cfg.strobe_threshold;            % exposure = LOW
starts = find(~lo(1:end-1) & lo(2:end)) + 1;
partial_first = lo(1);                      % exposure already running at t(1)
if partial_first
    starts = [1; starts];
end

info = struct('n_strobes_burst', 0, 'n_frames', nFrames, ...
    'n_skip', NaN, 'n_skip_expected', nSkipExpected, ...
    'aligned_from', "", 'truncated', false, ...
    'interval_ms', NaN, 'fps', NaN, 'warning', "", ...
    'first_frame_partial', false);

if isempty(starts)
    frame_t = nan(nFrames, 1);
    info.warning = "No strobe pulse found (check ai wiring / threshold).";
    warning('strobe_frame_times:NoStrobe', '%s', info.warning);
    return
end

% Burst = pulses from the first one until the first long gap. The first
% interval after the trigger is longer (7.5-10 ms) and is not tested, so
% that burst_gap_ms can be close to the frame interval (2026-12-16).
gap = diff(t(starts)) * 1000;               % ms
iEnd = find(gap(2:end) > cfg.burst_gap_ms, 1, 'first');
if ~isempty(iEnd)
    iEnd = iEnd + 1;
end
if isempty(iEnd)
    burst = starts;
else
    burst = starts(1:iEnd);
end
nb = numel(burst);
info.n_strobes_burst = nb;

period = median(diff(t(burst)));            % for the checks below
% Mean interval over the burst (sub-sample precision). The first
% interval after the trigger is longer (~7.5 ms), so it is left out.
if nb >= 3
    info.interval_ms = (t(burst(end)) - t(burst(2))) / (nb - 2) * 1000;
else
    info.interval_ms = period * 1000;
end
info.fps = 1000 / info.interval_ms;

% Did the burst reach the end of the capture window?
info.truncated = isempty(iEnd) && (t(end) - t(burst(end)) < 1.5 * period);

if ~info.truncated && nb >= nFrames
    % Normal case: logged frames are the last nFrames exposures
    idx = burst(nb - nFrames + 1:nb);
    info.n_skip = nb - nFrames;
    info.aligned_from = "end";
    if info.n_skip ~= nSkipExpected
        info.warning = sprintf( ...
            "%d exposures before the first frame (expected %d).", ...
            info.n_skip, nSkipExpected);
    end
elseif nb >= nSkipExpected + 1
    % Burst cut by the end of the capture: align from the start
    info.n_skip = nSkipExpected;
    info.aligned_from = "start";
    nKnown = min(nFrames, nb - nSkipExpected);
    idx = burst(nSkipExpected + (1:nKnown));
    if nKnown < nFrames
        idx = [idx; nan(nFrames - nKnown, 1)];
    end
    info.warning = sprintf( ...
        "Burst reaches the end of the capture; %d of %d frames have a strobe time. " + ...
        "Make the DAQ recording at least ~20 ms longer than the movie.", ...
        nKnown, nFrames);
else
    idx = nan(nFrames, 1);
    info.warning = sprintf("Only %d exposures for %d frames.", nb, nFrames);
end

frame_t = nan(nFrames, 1);
ok = ~isnan(idx);
frame_t(ok) = t(idx(ok));
info.first_frame_partial = partial_first && ok(1) && idx(1) == 1;
% If true, the first frame's exposure had already started at t(1)
% (within one DAQ sample before it); frame_t(1) = t(1) then.

if strlength(info.warning) > 0
    warning('strobe_frame_times:Check', '%s', info.warning);
end
info.dt_daq_ms = dt * 1000;
end

function [t_on, t_off, info] = photo_onset(sig, t, cfg)
% Stimulus onset and offset from the photo sensor (ai2).
%
%   [t_on, t_off, info] = photo_onset(sig, t, cfg)
%
%   sig : photo sensor signal (V), one trial of CaptureData(:, cfg.photo_ch)
%   t   : DAQ timestamps (s)
%   t_on, t_off : DAQ time (s) where the signal crosses half of its
%                 amplitude going up (first) and going down (last).
%                 NaN if the trial has no stimulus.
%
% Baseline and plateau are the 5th and 95th percentiles of the trial, so
% no fixed threshold is needed (2026-12-07: baseline -2.9 mV, plateau
% ~47 mV, 10-90% rise ~5 ms). Half amplitude is used because the monitor
% takes a few ms to reach full brightness.

sig = sig(:);
t = t(:);
n = numel(sig);
s = sort(sig);
base = s(max(1, round(0.05 * n)));
peak = s(max(1, round(0.95 * n)));
amp = peak - base;

info = struct('baseline_V', base, 'plateau_V', peak, 'amplitude_V', amp, ...
    'threshold_V', NaN, 'has_stim', false);
t_on = NaN;
t_off = NaN;

if amp < cfg.photo_min_V
    return   % no stimulus in this trial
end

thr = base + 0.5 * amp;
info.threshold_V = thr;
hi = sig > thr;

% Accept only a crossing after which the signal stays above the
% threshold for at least cfg.photo_min_dur_ms (rejects short spikes,
% e.g. crosstalk from a TTL monitor on the channel scanned before).
if ~isfield(cfg, 'photo_min_dur_ms'), cfg.photo_min_dur_ms = 30; end
nMin = max(1, round(cfg.photo_min_dur_ms / 1000 / median(diff(t))));
up = find(~hi(1:end-1) & hi(2:end));
i = [];
for k = 1:numel(up)
    seg = hi(up(k)+1 : min(n, up(k) + nMin));
    if numel(seg) == nMin && all(seg)
        i = up(k);
        break
    end
end
if isempty(i)
    return   % no sustained stimulus (or already on at the start)
end
t_on = t(i) + (thr - sig(i)) / (sig(i+1) - sig(i)) * (t(i+1) - t(i));
info.has_stim = true;

dn = find(hi(1:end-1) & ~hi(2:end));
dn = dn(dn > i);
if ~isempty(dn)
    j = dn(end);
    t_off = t(j) + (sig(j) - thr) / (sig(j) - sig(j+1)) * (t(j+1) - t(j));
end
end

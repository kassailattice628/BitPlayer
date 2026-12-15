function Plot_AI_channels(SaveData, SaveTimestamps, n)
% All analog inputs of one trial in a separate figure (AI channels are
% kept for later use even though the eye now comes from the camera).
%
%   Plot_AI_channels(SaveData, SaveTimestamps, n)
%
% After the Debug button (variables in the base workspace):
%   Plot_AI_channels(SaveData, SaveTimestamps, 3)
%
% Channels (BitPlayer_daq, DAQ_ini.m):
%   1 ai0 camera strobe   (iRec pupil X until 2026-12-06)
%   2 ai1 TTL monitor 2026-12-07..12-11; shorted from 12-14
%                         (iRec pupil Y until 12-06)
%   3 ai2 photo sensor    (mV after Open_daq_mat; +-1 V range from 12-14)
%   4 ai3 trigger monitor
%   5 ai4 TTL monitor from 2026-12-14 (iRec pupil size until 12-06)
%   6 ai5 shorted
%   7 rotary encoder, 8 RTS, 9 lick TTL, 10 valve TTL (from 12-14;
%   not plotted here)

names = {'ai0 strobe', 'ai1 (TTL to 12-11)', 'ai2 photo (mV)', ...
    'ai3 trigger', 'ai4 (TTL from 12-14)', 'ai5'};
t = SaveTimestamps(:, n);
nc = min(6, size(SaveData, 2));
f = figure('Name', sprintf('AI channels, trial %d', n));
tl = tiledlayout(f, nc, 1, 'TileSpacing', 'compact');
for c = 1:nc
    ax = nexttile(tl);
    plot(ax, t, SaveData(:, c, n))
    ylabel(ax, names{c})
    xlim(ax, [min(t), max(t)])
    if c < nc, ax.XTickLabel = {}; end
end
xlabel(ax, 'Time (s)')
title(tl, sprintf('Trial %d', n))
end

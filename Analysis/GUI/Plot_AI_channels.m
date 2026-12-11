function Plot_AI_channels(SaveData, SaveTimestamps, n)
% All analog inputs of one trial in a separate figure (AI channels are
% kept for later use even though the eye now comes from the camera).
%
%   Plot_AI_channels(SaveData, SaveTimestamps, n)
%
% After the Debug button (variables in the base workspace):
%   Plot_AI_channels(SaveData, SaveTimestamps, 3)
%
% Channels (BitPlayer_daq, DAQ_ini.m, since 2026-12-07):
%   1 ai0 camera strobe   (iRec pupil X before)
%   2 ai1 TTL monitor     (iRec pupil Y before)
%   3 ai2 photo sensor    (mV after Open_daq_mat)
%   4 ai3 trigger monitor
%   5 ai4 free            (iRec pupil size before)
%   6 ai5 reserve
%   7 rotary encoder, 8 RTS (not plotted here)

names = {'ai0 camera strobe', 'ai1 TTL monitor', 'ai2 photo sensor', ...
    'ai3 trigger monitor', 'ai4', 'ai5'};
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

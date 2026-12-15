function plot_ini(app)
%
% Generate plot target
%
% Top live plot (axes PupilCenterXY, name kept from the iRec days):
%   TTL monitor (ai4, column 5), lick TTL (column 9), valve TTL (column 10).
%   Lick and valve are 0/1 and drawn as 0/4 V and 0/3 V.
% Bottom plot (axes PlotRecorded): the trial just captured, photo sensor
%   (ai2, left axis) and trigger monitor (ai3, right axis); see CompleteCapture.
% Frame / stimulus checks of each trial are printed in the Command Window
% (save_frame_times, strobe_frame_times).
%
len = app.recobj.recp;

%% plot %%
x = 1: len;
y1 = zeros([len, 1]);
app.plot1 = plot(app.PupilCenterXY, x, y1, x, y1, x, y1, '-');
% access %
% app.plot1(1): TTL monitor, (2): lick, (3): valve
title(app.PupilCenterXY, 'TTL monitor (AI4) / Lick / Valve')
ylabel(app.PupilCenterXY, 'V')
legend(app.PupilCenterXY, {'TTL (AI4)', 'Lick (x4)', 'Valve (x3)'}, ...
    'Location', 'northwest', 'FontSize', 7, 'Box', 'off');

app.plot2 = plot(app.PhotoSensor, x, y1, '-');
app.plot3 = plot(app.RotaryEncoder, x, y1, '-');

app.plot5 = plot(app.TriggerMonitor, x, y1, '-');

%% captured plot %%
ax = app.PlotRecorded;
yyaxis(ax, 'left');
p1 = plot(ax, x, y1, '-');
ylabel(ax, 'Photo sensor (V)')
yyaxis(ax, 'right');
p2 = plot(ax, x, y1, '-');
ylabel(ax, 'Trigger (V)')
app.plot4 = [p1; p2];   % (1): photo sensor (ai2), (2): trigger monitor (ai3)
title(ax, 'PhotoSeisor / Trigger')
end

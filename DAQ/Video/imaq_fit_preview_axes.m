function imaq_fit_preview_axes(app)
% Fit the Preview axes of BitPlayer to the current ROI.
%
% The axes limits were fixed in the app at 192 x 168 px, so a larger ROI
% was cut in the Preview. Called at the end of imaq_ini and
% imaq_Reset_Video. Never stops BitPlayer: problems only give a warning.

try
    roi = double(app.imaq.vid.ROIPosition);
    ax = app.CameraUIAxes;
    ax.XLim = [0.5, roi(3) + 0.5];
    ax.YLim = [0.5, roi(4) + 0.5];
    ax.DataAspectRatio = [1 1 1];
    ax.YDir = 'reverse';   % image orientation, row 1 at the top
    % The Preview button draws image(ax, zeros(...)) before preview().
    % With NextPlot 'replace' that call would reset the limits set here.
    ax.NextPlot = 'add';
catch ME
    warning('imaq_fit_preview_axes:Failed', ...
        'Preview axes not resized to the ROI (%s).', ME.message);
end
end

function imaq_Reset_ROI(app)
% Choose the camera ROI on a full-frame image (Adjust ROI button).
%
% 1. Stops Preview, takes one full-frame image (960 x 600, Mode1).
% 2. Shows it with the current ROI as a white rectangle. Drag or resize
%    the rectangle; the title shows its size (red when it is smaller
%    than cfg.roi_min_size, which will then be enlarged).
% 3. "Apply" (or closing the window) sends the ROI to the camera
%    (imaq_Reset_Video -> imaq_apply_roi), saves the value the camera
%    actually uses with setpref, and does the camera warm-up.
%    "Cancel" keeps the previous ROI.
% 4. Then the Focus aid opens (imaq_focus_aid), for the focus of the
%    pupil; close it with q. cfg.focus_after_roi = false turns this off.
%
% Also callable from the Command Window, after the Debug button has put
% "app" in the base workspace:   imaq_Reset_ROI(app)

imaq = app.imaq;
if ~isfield(imaq, 'cfg')
    imaq.cfg = camera_config();
end
cfg = imaq.cfg;
vid = imaq.vid;

if isfield(imaq, 'roi_position') && ~isempty(imaq.roi_position)
    roi_old = double(imaq.roi_position);
else
    roi_old = double(cfg.roi_default);
end
minSz = double(cfg.roi_min_size);

%% 1. Full-frame image
try
    stoppreview(vid);
catch
end
try
    app.CameraPreviewButton.Value = false;
    app.CameraPreviewButton.BackgroundColor = [0.96, 0.96, 0.96];
catch
end
if isrunning(vid)
    stop(vid);
end

try
    sensor = double(vid.VideoResolution);   % [width height]
catch
    sensor = [960 600];
end
vid.ROIPosition = [0, 0, sensor];
vid.LoggingMode = 'memory';
triggerconfig(vid, 'immediate');
vid.FramesPerTrigger = 1;
vid.TriggerFrameDelay = 0;
vid.TriggerRepeat = 0;

try
    start(vid);
    wait(vid, 3);
    img = getdata(vid, 1);
catch ME
    if isrunning(vid), stop(vid); end
    flushdata(vid);
    app.AdujstROIButton.Value = false;
    imaq_Reset_Video(app);   % back to the trial settings
    error('imaq_Reset_ROI:Snapshot', ...
        'Full-frame image failed (%s). The previous ROI is kept.', ME.message);
end
if isrunning(vid), stop(vid); end
flushdata(vid);

%% 2. Show it and draw the ROI
applyOnClose = true;   % closing the window = Apply
lastPos = roi_old;     % updated while the rectangle is moved
fig = figure('Name', 'Adjust ROI', 'NumberTitle', 'off', ...
    'CloseRequestFcn', @(~, ~) closeFig(true), ...
    'DeleteFcn', @restore);
app.imaq.fig_ROI = fig;   % the Adjust ROI button (OFF) deletes it

ax = axes(fig, 'Position', [0.03 0.12 0.94 0.80]);
imshow(img, 'Parent', ax);
axis(ax, 'image');
roi = drawrectangle(ax, 'Color', 'w', 'LineWidth', 1.5, ...
    'Position', roi_old, 'DrawingArea', [0.5, 0.5, sensor]);
addlistener(roi, 'MovingROI', @(~, ~) showSize());
addlistener(roi, 'ROIMoved', @(~, ~) showSize());

uicontrol(fig, 'Style', 'pushbutton', 'String', 'Apply', ...
    'Units', 'normalized', 'Position', [0.30 0.02 0.18 0.07], ...
    'Callback', @(~, ~) closeFig(true));
uicontrol(fig, 'Style', 'pushbutton', 'String', 'Cancel', ...
    'Units', 'normalized', 'Position', [0.52 0.02 0.18 0.07], ...
    'Callback', @(~, ~) closeFig(false));
showSize();

%% subfunctions
    function showSize()
        p = round(roi.Position);
        lastPos = p;
        msg = sprintf('ROI [%d %d %d %d]  %d x %d px  (minimum %d x %d)', ...
            p, p(3), p(4), minSz(1), minSz(2));
        if any(p(3:4) < minSz)
            title(ax, [msg, '  -> will be enlarged'], 'Color', [0.85 0 0]);
        else
            title(ax, msg, 'Color', [0 0 0]);
        end
    end

    function closeFig(doApply)
        applyOnClose = doApply;
        delete(fig);   % runs restore()
    end

    function restore(~, ~)
        % Runs once, however the window is closed or deleted.
        try
            if applyOnClose
                roi_new = lastPos;
                fprintf('ROI selected: [%d %d %d %d]\n', roi_new);
            else
                roi_new = roi_old;
                fprintf('ROI selection cancelled; keeping [%d %d %d %d]\n', roi_new);
            end
            if isfield(app.imaq, 'fig_ROI')
                app.imaq = rmfield(app.imaq, 'fig_ROI');
            end
            app.imaq.roi_position = roi_new;
            try
                app.AdujstROIButton.Value = false;
            catch
            end
            % Trial settings again: ROI (rounded, enlarged if needed, saved
            % with setpref), frame rate, frames per trigger, hardware
            % trigger, exposure. Then the warm-up, as after imaq_ini.
            imaq_Reset_Video(app);
            app.imaq = imaq_warmup(app.imaq);
        catch ME
            warning('imaq_Reset_ROI:Restore', ...
                ['Camera settings not restored after the ROI window (%s). ', ...
                'Turn the camera OFF and ON again before recording.'], ME.message);
            return
        end
        % Focus of the pupil, with the new ROI (2026-12-17)
        if ~isfield(cfg, 'focus_after_roi') || cfg.focus_after_roi
            try
                imaq_focus_aid(app);
            catch ME
                warning('imaq_Reset_ROI:Focus', 'Focus aid not opened (%s).', ME.message);
            end
        end
    end
end

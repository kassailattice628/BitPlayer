function imaq = imaq_apply_roi(imaq, roi, savePref)
% Send an ROI [x y width height] (Mode1 px) to the camera and keep the
% value the camera actually uses.
%
%   imaq = imaq_apply_roi(imaq, roi)          % also saves it with setpref
%   imaq = imaq_apply_roi(imaq, roi, false)   % do not save
%
% Steps (each prints what it did, so a failing step is easy to find):
%   1. enlarge to cfg.roi_min_size around the ROI centre if smaller
%   2. keep it inside the sensor (vid.VideoResolution, 960 x 600)
%   3. round offsets and sizes to cfg.roi_step (8 px)
%   4. set vid.ROIPosition and read it back (the camera may adjust it)
%   5. imaq.roi_position = value read back; setpref('BitPlayer','roi_position')
%
% Called by imaq_ini, imaq_Reset_Video and imaq_Reset_ROI. The value is
% also saved in every trial_XXX_frames.mat (camera.ROIPosition).

if nargin < 3
    savePref = true;
end
if ~isfield(imaq, 'cfg')
    imaq.cfg = camera_config();
end
cfg = imaq.cfg;
vid = imaq.vid;

req = double(roi(:)');
if numel(req) ~= 4 || any(~isfinite(req))
    warning('imaq_apply_roi:BadROI', ...
        'ROI must be [x y width height]; got [%s]. Using cfg.roi_default.', num2str(req));
    req = double(cfg.roi_default);
end

% Sensor size of this video format
try
    sensor = double(vid.VideoResolution);   % [width height]
catch
    sensor = [960 600];
end

r = req;
% 1. minimum size, around the centre
minSz = [0 0];
if isfield(cfg, 'roi_min_size')
    minSz = double(cfg.roi_min_size);
end
c = r(1:2) + r(3:4) / 2;
sz = max(r(3:4), minSz);
% 3 (sizes). round up to the step, never larger than the sensor
step = 1;
if isfield(cfg, 'roi_step') && cfg.roi_step >= 1
    step = cfg.roi_step;
end
sz = min(ceil(sz / step) * step, floor(sensor / step) * step);
% 2. inside the sensor, 3 (offsets). round to the step
xy = round((c - sz / 2) / step) * step;
xy = min(max(xy, 0), sensor - sz);
r = [xy sz];

if any(r(3:4) > req(3:4))
    fprintf('ROI: [%s] is smaller than %d x %d px, enlarged around its centre.\n', ...
        num2str(req), minSz(1), minSz(2));
end

% 4. set and read back. Only when the ROI really changes: then Preview
% is stopped (the ROI cannot change under it). When it is the same (e.g.
% SAVE CAM ON calls imaq_Reset_Video), nothing is touched, so a running
% Preview keeps going during the recording, as before.
if ~isequal(double(vid.ROIPosition), r)
    try
        stoppreview(vid);
    catch
    end
    if isrunning(vid)
        stop(vid);
    end
    try
        vid.ROIPosition = r;
    catch ME
        warning('imaq_apply_roi:SetFailed', ...
            'Camera rejected ROI [%s] (%s). Using cfg.roi_default [%s].', ...
            num2str(r), ME.message, num2str(cfg.roi_default));
        vid.ROIPosition = cfg.roi_default;
    end
end
used = double(vid.ROIPosition);

% 5. keep and report the value actually used
imaq.vid = vid;
imaq.roi_position = used;
umpx = NaN;
if isfield(cfg, 'session_defaults') && isfield(cfg.session_defaults, 'um_per_px')
    umpx = cfg.session_defaults.um_per_px;
end
fprintf('ROI used: [%d %d %d %d] = %d x %d px (about %.1f x %.1f mm at %g um/px)', ...
    used, used(3), used(4), used(3) * umpx / 1000, used(4) * umpx / 1000, umpx);
if ~isequal(used, r)
    fprintf(', requested [%d %d %d %d]', r);
end
fprintf('\n');

if savePref
    setpref('BitPlayer', 'roi_position', used);
end
end

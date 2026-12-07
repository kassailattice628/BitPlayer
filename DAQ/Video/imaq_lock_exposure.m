function imaq = imaq_lock_exposure(imaq, cfg)
% Fix shutter and gain so that every trial has the same exposure.
%
% Without "Manual" modes, the pointgrey adaptor may keep auto exposure
% and silently ignore the Shutter/Gain values. Each property is set in
% its own try block, so that a name the adaptor does not know only
% gives a warning. Check the result with get(imaq.src).

src = imaq.src;

if cfg.lock_exposure
    set_prop(src, 'ExposureMode', 'Off');     % auto-exposure target off
    set_prop(src, 'ShutterMode', 'Manual');
    set_prop(src, 'GainMode', 'Manual');
end
set_prop(src, 'Shutter', cfg.shutter_ms);
set_prop(src, 'Gain', cfg.gain_dB);

% Report what the camera actually uses
imaq.settings = camera_settings(imaq, cfg);
fprintf('Camera: shutter %.3f ms (%s), gain %.2f dB (%s), %.3f fps\n', ...
    imaq.settings.Shutter, imaq.settings.ShutterMode, ...
    imaq.settings.Gain, imaq.settings.GainMode, imaq.settings.FrameRate);

end

%% subfunctions
function set_prop(src, name, value)
try
    src.(name) = value;
catch ME
    if strcmp(name, 'ExposureMode')
        % Some adaptor versions only accept 'Manual' here
        try
            src.(name) = 'Manual';
            return
        catch
        end
    end
    warning('imaq_lock_exposure:SetFailed', ...
        'Could not set %s (%s).', name, ME.message);
end
end

function s = camera_settings(imaq, cfg)
% Snapshot of the settings that matter for analysis
src = imaq.src;
vid = imaq.vid;
s.VideoFormat = vid.VideoFormat;
s.ROIPosition = vid.ROIPosition;
names = {'FrameRate', 'Shutter', 'ShutterMode', 'Gain', 'GainMode', ...
    'Exposure', 'ExposureMode', 'Strobe1'};
for k = 1:numel(names)
    try
        s.(names{k}) = src.(names{k});
    catch
        s.(names{k}) = NaN;
    end
end
s.profile = cfg.profile;
s.quality = cfg.quality;
s.time = datetime('now');
end

function imaq_Reset_Video(app)
%%
%
% After reset roi, imaq setting shoud be changed.
%
%%
imaq = app.imaq;

if ~isfield(imaq, 'cfg')
    imaq.cfg = camera_config();
end

%% Setup Parameters
%Update selected ROI (prints "ROI used: ..."; the value the camera
%actually uses is kept in imaq.roi_position and saved with setpref)
if ~isfield(imaq, 'roi_position') || isempty(imaq.roi_position)
    imaq.roi_position = imaq.cfg.roi_default;
end
imaq = imaq_apply_roi(imaq, imaq.roi_position);

imaq.src.FrameRate = app.VideoFrameRate.Value;
imaq.frame_rate = imaq.src.FrameRate; %actual FrameRate


%Recording time
video_rec_time = app.VideoCaptureTime.Value/1000; % in sec
imaq.vid.FramesPerTrigger = round(video_rec_time * imaq.src.FrameRate);
imaq.vid.TriggerRepeat = 0;
delay_ms = app.VideoCaptureDelay.Value; %ms
delay_frames = round(delay_ms/1000 * imaq.frame_rate);
imaq.vid.TriggerFrameDelay = delay_frames;


% Save Mode & Trigger Mode
imaq.vid.LoggingMode = 'disk'; % 'disk' or 'memory'
imaq = imaq_set_trigger(imaq);

% Exposure: fixed values from camera_config.m (Manual modes)
imaq = imaq_lock_exposure(imaq, imaq.cfg);



% actual frame rate
imaq.frame_rate = imaq.src.FrameRate;
% Update imaq
app.imaq = imaq;
imaq_fit_preview_axes(app);

end
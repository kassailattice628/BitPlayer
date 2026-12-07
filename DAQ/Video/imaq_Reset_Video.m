function imaq_Reset_Video(app)
%%
%
% After reset roi, imaq setting shoud be changed.
%
%%
imaq = app.imaq;

%% Setup Parameters
%Update selected ROI
imaq.vid.ROIPosition = imaq.roi_position;
disp(imaq.vid.ROIPosition);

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
if ~isfield(imaq, 'cfg')
    imaq.cfg = camera_config();
end
triggerconfig(imaq.vid, 'hardware', imaq.cfg.trigger_condition, imaq.cfg.trigger_source);

% Exposure: fixed values from camera_config.m (Manual modes)
imaq = imaq_lock_exposure(imaq, imaq.cfg);



% actual frame rate
imaq.frame_rate = imaq.src.FrameRate;
% Update imaq
app.imaq = imaq;

end
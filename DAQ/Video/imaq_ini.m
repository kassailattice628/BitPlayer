function imaq_ini(app)
%Setup USB Camera for eye recording
%
% Setting info: Matlab App -> Image Acquisition EXplorer 
% for R2022a
%

CheckDuration_Camera(app);

imaqreset;
imaq = app.imaq;

%% Camera Mode Info
% Mode 0 is the standard imaging mode with full resolution readout.
% Mode 1 is 2x2 binning. Effetive resolution is reduced by half and image
% brightness is increased all cases.
% Mode 5 is 4x4 binning. Effective resollution is reduced by a factor of four.
% Mode 7 optimize highe well depth, SNR, quantum efficiency at the expense of
% frame rate 


%% Image aquisition exploer 20220131 %%
% Settings are kept in camera_config.m
cfg = camera_config();
imaq.cfg = cfg;

imaq.vid = videoinput("pointgrey", 1, cfg.format);

% ROI: use the one saved by imaq_Reset_ROI (survives MATLAB restarts)
if ispref('BitPlayer', 'roi_position')
    imaq.roi_position = getpref('BitPlayer', 'roi_position');
else
    imaq.roi_position = cfg.roi_default;
end
try
    imaq.vid.ROIPosition = imaq.roi_position;
catch ME
    warning('imaq_ini:ROI', 'Saved ROI rejected (%s). Using default.', ME.message);
    imaq.vid.ROIPosition = cfg.roi_default;
end
imaq.roi_position = imaq.vid.ROIPosition;
imaq.vid.LoggingMode = 'disk';

imaq.src = getselectedsource(imaq.vid);
%imaq.src.FrameRate = 500;
imaq.src.FrameRate = app.VideoFrameRate.Value;
imaq.src.Strobe1 = "On";   % GPIO pin 2 -> DAQ ai0 (see camera_config.m)

% Fix shutter and gain (Manual), after FrameRate
imaq = imaq_lock_exposure(imaq, cfg);

%% old setting 
%{
imaq.vid = videoinput('pointgrey', 1, 'F7_Raw8_1920x1200_Mode7');
% videoinput('pointgrey', 1, 'F7_Raw8_960x600_Mode1');

% ROI selection
imaq.vid.ROIPosition = [308, 174, 140, 140];
%imaq.vid.ROIPosition = [308, 174, 192, 168];

% Configure Device-Specific Properties
imaq.src = getselectedsource(imaq.vid);
imaq.src.Exposure = 1.358;
imaq.src.ExposureMode = "Manual";

imaq.src.FrameRate = 500;
%imaq.src.FrameRatePercentage = 100;
imaq.src.Gain = 11.398;
imaq.src.GainMode = "Manual";
imaq.src.Shutter = 1.924;
imaq.src.ShutterMode = "Manual";
%}

%% Recoding setting
%Recording time

%These are set in CheckDuration_Camera.m
%app.imaq.duration_ms = app.VideoCaptureTime.Value;
%app.imaq.delay_ms = app.VideoCaptureDelay.Value;

video_rec_time = app.VideoCaptureTime.Value/1000; % in sec
imaq.vid.FramesPerTrigger = round(video_rec_time * imaq.src.FrameRate);
imaq.vid.TriggerRepeat = 0;
imaq.vid.TriggerFrameDelay = 0; %if needed, add GUI

% Save Mode & Trigger Mode
imaq.vid.LoggingMode = 'disk'; % 'disk' or 'memory'
triggerconfig(imaq.vid, 'hardware', 'risingEdge', 'externalTriggerMode0-Source0');
%triggerconfig(imaq.vid, 'manual');


imaq.frame_rate = imaq.src.FrameRate; %actual FrameRate

%% Warm-up acquisition
% The first acquisition after videoinput/setting changes starts late
% (2026-12-07: 30 ms gap after the trigger, 2 more exposures skipped and
% no end of burst, so the frame times of trial 1 were unknown). Take a
% few frames once here so that trial 1 behaves like the later trials.
imaq = imaq_warmup(imaq);

% Update imaq
app.imaq = imaq;
end
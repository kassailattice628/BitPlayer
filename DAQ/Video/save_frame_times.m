function save_frame_times(app)
% Save the strobe-based time of every movie frame of this trial.
%
% Writes <movie>_frames.mat next to trial_XXX.avi, with
%   frame_t      : DAQ time (s) of the start of each frame's exposure
%   frame_t_rel  : the same, from the start of the DAQ capture (s)
%   info         : counts, measured fps, warnings (strobe_frame_times)
%   camera       : camera settings (imaq_lock_exposure)
%   stim_on_rel, stim_off_rel : stimulus on/off from the trigger (s, photo sensor)
%   frame_t_stim : each frame's time from the stimulus onset (s)
%   photo        : photo sensor baseline/amplitude (photo_onset)
%   session      : mouse ID, strain, illumination, lens, um/px, LED dial,
%                  note (imaq_session_info; empty struct if none)
%   movie_fname, n_in_loop
%
% Called from main_loop after the analog capture and the movie are both
% finished, so it never runs inside the DAQ callback.

imaq = app.imaq;
if ~isfield(imaq, 'cfg')
    imaq.cfg = camera_config();
end
cfg = imaq.cfg;

n_in_loop = app.recobj.n_in_loop;
movie_fname = imaq.movie_fname;
if isfield(imaq, 'n_logged') && ~isempty(imaq.n_logged)
    nFrames = imaq.n_logged;               % written by write_trial_movie
else
    nFrames = imaq.vid.DiskLoggerFrameCount;   % disk logging
end
% Exposures before the first logged frame (measured 2026-12-07):
% mode 0 -> 2 (exposures at 0 and 7.5 ms not logged); mode 15 -> 0 (to be confirmed)
if contains(imaq.vid.TriggerSource, 'Mode15')
    nSkipExpected = imaq.vid.TriggerFrameDelay;
else
    nSkipExpected = 2 + imaq.vid.TriggerFrameDelay;
end

sig = app.CaptureData(:, cfg.strobe_ch);
t = app.CaptureTimestamps(:);

[frame_t, info] = strobe_frame_times(sig, t, nFrames, cfg, nSkipExpected);
frame_t_rel = frame_t - t(1);

% Stimulus onset from the photo sensor, and frame times from the onset
if ~isfield(cfg, 'photo_ch'), cfg.photo_ch = 3; end
if ~isfield(cfg, 'photo_min_V'), cfg.photo_min_V = 0.01; end
[stim_on_t, stim_off_t, photo] = photo_onset(app.CaptureData(:, cfg.photo_ch), t, cfg);
stim_on_rel = stim_on_t - t(1);     % s from the trigger (NaN: no stimulus)
stim_off_rel = stim_off_t - t(1);
frame_t_stim = frame_t - stim_on_t; % s from the stimulus onset

camera = struct();
if isfield(imaq, 'settings')
    camera = imaq.settings;
end
% Trigger and frame settings actually used for this trial
camera.TriggerType = imaq.vid.TriggerType;
camera.TriggerCondition = imaq.vid.TriggerCondition;
camera.TriggerSource = imaq.vid.TriggerSource;
camera.FramesPerTrigger = imaq.vid.FramesPerTrigger;
camera.TriggerFrameDelay = imaq.vid.TriggerFrameDelay;
try
    camera.TriggerParameter = imaq.src.TriggerParameter;
catch
    camera.TriggerParameter = NaN;
end
camera.ROIPosition = double(imaq.vid.ROIPosition);   % ROI actually used

% Session information saved at DAQ START (imaq_session_info)
session = struct();
if isfield(app.recobj, 'session')
    session = app.recobj.session;
end

[p, n] = fileparts(movie_fname);
out = fullfile(p, [n, '_frames.mat']);
save(out, 'frame_t', 'frame_t_rel', 'info', 'camera', ...
    'stim_on_t', 'stim_off_t', 'stim_on_rel', 'stim_off_rel', 'frame_t_stim', 'photo', ...
    'session', 'movie_fname', 'n_in_loop');

fprintf('Frames #%d: %d logged, %d strobes in burst, %.2f fps, stimulus at %.1f ms (%s).\n', ...
    n_in_loop, nFrames, info.n_strobes_burst, info.fps, stim_on_rel * 1000, out);
end

function save_frame_times(app)
% Save the strobe-based time of every movie frame of this trial.
%
% Writes <movie>_frames.mat next to trial_XXX.avi, with
%   frame_t      : DAQ time (s) of the start of each frame's exposure
%   frame_t_rel  : the same, from the start of the DAQ capture (s)
%   info         : counts, measured fps, warnings (strobe_frame_times)
%   camera       : camera settings (imaq_lock_exposure)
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
nFrames = imaq.vid.DiskLoggerFrameCount;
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

[p, n] = fileparts(movie_fname);
out = fullfile(p, [n, '_frames.mat']);
save(out, 'frame_t', 'frame_t_rel', 'info', 'camera', ...
    'movie_fname', 'n_in_loop');

fprintf('Frames #%d: %d logged, %d strobes in burst, %.2f fps (%s).\n', ...
    n_in_loop, nFrames, info.n_strobes_burst, info.fps, out);
end

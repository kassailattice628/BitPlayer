function imaq = imaq_warmup(imaq, nFrames)
% Acquire a few frames into memory and discard them, then restore the
% trial settings (hardware trigger, disk logging).
%
% Called at the end of imaq_ini. Same effect as pressing Preview once
% before the first trial.

if nargin < 2
    nFrames = 20;
end
vid = imaq.vid;

% Keep the trial settings
fpt = vid.FramesPerTrigger;
tfd = vid.TriggerFrameDelay;
trp = vid.TriggerRepeat;

try
    vid.LoggingMode = 'memory';
    triggerconfig(vid, 'immediate');
    vid.FramesPerTrigger = nFrames;
    vid.TriggerFrameDelay = 0;
    vid.TriggerRepeat = 0;

    start(vid);
    wait(vid, 3);          % s; 20 frames take 0.1 s at 200 fps
    fprintf('Camera warm-up: %d frames.\n', vid.FramesAcquired);
catch ME
    warning('imaq_warmup:Failed', 'Camera warm-up failed (%s).', ME.message);
end
if isrunning(vid)
    stop(vid);
end
flushdata(vid);

% Restore the trial settings
vid.FramesPerTrigger = fpt;
vid.TriggerFrameDelay = tfd;
vid.TriggerRepeat = trp;
vid.LoggingMode = 'disk';
triggerconfig(vid, 'hardware', imaq.cfg.trigger_condition, imaq.cfg.trigger_source);

imaq.vid = vid;
end

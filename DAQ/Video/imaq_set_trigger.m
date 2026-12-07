function imaq = imaq_set_trigger(imaq)
% Hardware trigger as set in camera_config.m.
%
% Call after FramesPerTrigger and TriggerFrameDelay are set.
% In multi-shot mode (externalTriggerMode15) the camera takes
% src.TriggerParameter frames per trigger, so it is set to the number of
% frames of one trial. In mode 0 the parameter is not used.

if ~isfield(imaq, 'cfg')
    imaq.cfg = camera_config();
end
cfg = imaq.cfg;
vid = imaq.vid;

triggerconfig(vid, 'hardware', cfg.trigger_condition, cfg.trigger_source);

if contains(cfg.trigger_source, 'Mode15')
    nShots = vid.FramesPerTrigger + vid.TriggerFrameDelay;
    try
        imaq.src.TriggerParameter = nShots;
    catch ME
        warning('imaq_set_trigger:Parameter', ...
            'Could not set TriggerParameter = %d (%s). Check propinfo(src,''TriggerParameter'').', ...
            nShots, ME.message);
    end
    fprintf('Trigger: %s, %d frames per trigger (TriggerParameter = %d)\n', ...
        cfg.trigger_source, vid.FramesPerTrigger, imaq.src.TriggerParameter);
else
    fprintf('Trigger: %s, %d frames per trigger\n', ...
        cfg.trigger_source, vid.FramesPerTrigger);
end
end

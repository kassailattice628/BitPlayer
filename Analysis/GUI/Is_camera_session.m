function [isCam, why] = Is_camera_session(recobj, SaveData)
% Decide whether a daq file was recorded with the eye camera (AI0 = camera
% strobe) or with iRecHS2 (AI0/AI1 = pupil X/Y, used up to 2026-11).
%
%   [isCam, why] = Is_camera_session(recobj, SaveData)
%
% Override (kept between MATLAB sessions):
%   setpref('BitPlayer_Analysis', 'EyeSource', 'irec')    % always iRec
%   setpref('BitPlayer_Analysis', 'EyeSource', 'camera')  % always camera
%   setpref('BitPlayer_Analysis', 'EyeSource', 'auto')    % default
%
% Auto: camera if recobj has the camera settings or the session info
% (saved by BitPlayer_daq since 2026-12-09), or if AI0 of the first trial
% looks like the strobe (pulse train between ~0.8 V and ~5 V).

pref = 'auto';
if ispref('BitPlayer_Analysis', 'EyeSource')
    pref = lower(char(getpref('BitPlayer_Analysis', 'EyeSource')));
end
switch pref
    case 'camera'
        isCam = true;  why = 'setpref EyeSource = camera';  return
    case 'irec'
        isCam = false; why = 'setpref EyeSource = irec';    return
end

if isstruct(recobj) && isfield(recobj, 'camera')
    isCam = true;  why = 'recobj.camera';  return
end
if isstruct(recobj) && isfield(recobj, 'session')
    isCam = true;  why = 'recobj.session'; return
end

isCam = false; why = 'no camera information, AI0 is not a strobe';
if isempty(SaveData) || size(SaveData, 2) < 1
    return
end
for k = 1:size(SaveData, 3)
    x = SaveData(:, 1, k);
    x = x(~isnan(x));
    if numel(x) < 100
        continue
    end
    lo = x < 2.5;
    nFall = sum(~lo(1:end-1) & lo(2:end));
    bimodal = mean(x > 4 | x < 1.5) > 0.9;
    if nFall >= 20 && bimodal
        isCam = true;
        why = sprintf('AI0 is a strobe (%d pulses in trial %d)', nFall, k);
    end
    return   % decide on the first trial with data
end
end

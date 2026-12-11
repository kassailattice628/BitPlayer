function tf = Is_camera_mode(app)
% True when the loaded daq file is an eye-camera session (decided in
% Open_daq_mat by Is_camera_session). In camera mode the iRec channels
% (AI0/AI1 = pupil X/Y) and the saccade analysis are not used.
tf = isstruct(app.mainvar) && isfield(app.mainvar, 'EyeSource') && ...
    strcmp(app.mainvar.EyeSource, 'camera');
end

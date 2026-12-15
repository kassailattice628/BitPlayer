function session = imaq_session_info(app, forceAsk)
% Keep the recording conditions of the session in app.recobj.session.
% save_frame_times writes them into every trial_XXX_frames.mat (variable
% "session"), main_loop saves recobj (with recobj.session) in the daq_XX.mat
% file, and a text copy is written next to the data (session_info.txt).
%
%   imaq_session_info(app)         % called by main_loop at DAQ START
%   imaq_session_info(app, true)   % show the dialog first (edit_session_info)
%
% No dialog at DAQ START (2026-12-15): the values are the ones last set with
% the session-info button (edit_session_info, kept with setpref), or the
% defaults in camera_config.m (cfg.session_defaults). Set
% cfg.ask_session_info = true to show the dialog at every new session.
%
% A session is one movie folder (Movie_N, made by SAVE CAM ON), or one daq
% file when the camera is not saved. DAQ START again for the same folder
% keeps the values already saved.
%
% Fields of session:
%   mouse_id      : from the Mouse ID box of BitPlayer
%   strain, illumination, lens, um_per_px, led_dial (optional), note
%   time, key, folder, roi_position

if nargin < 2
    forceAsk = false;
end
session = struct();
cfg = camera_config();

%% Which session is this?
camSave = false;
try
    camSave = logical(app.CameraSave.Value) && isstruct(app.imaq) && ...
        isfield(app.imaq, 'movie_trial_dir');
catch
end
if camSave
    key = app.imaq.movie_trial_dir;
    folder = key;
    txtFile = fullfile(folder, 'session_info.txt');
elseif app.saveON && isfield(app.recobj, 'FileName')
    key = app.recobj.FileName;
    [folder, base] = fileparts(key);
    txtFile = fullfile(folder, [base, '_session_info.txt']);
else
    return   % nothing is saved in this run
end

if ~forceAsk && isfield(app.recobj, 'session') && ...
        isfield(app.recobj.session, 'key') && strcmp(app.recobj.session.key, key)
    session = app.recobj.session;   % already saved for this session
    return
end

%% Values: dialog only if asked for
if forceAsk || (isfield(cfg, 'ask_session_info') && cfg.ask_session_info)
    edit_session_info(app, false);   % updates the stored values (or nothing on Cancel)
end
vals = session_values(cfg);

%% Build the session record
session.mouse_id = '';
try
    session.mouse_id = char(app.EditFieldMouseID.Value);
catch
end
names = fieldnames(vals);
for k = 1:numel(names)
    session.(names{k}) = vals.(names{k});
end
session.time = char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss'));
session.key = key;
session.folder = folder;
session.roi_position = [];
try
    session.roi_position = double(app.imaq.vid.ROIPosition);
catch
end
app.recobj.session = session;

%% Text copy next to the data (readable without MATLAB)
try
    fid = fopen(txtFile, 'w', 'n', 'UTF-8');
    if fid < 0
        error('cannot open %s', txtFile);
    end
    c = onCleanup(@() fclose(fid));
    names = fieldnames(session);
    for k = 1:numel(names)
        v = session.(names{k});
        if isnumeric(v) || islogical(v)
            v = num2str(double(v));
        end
        fprintf(fid, '%s: %s\r\n', names{k}, v);
    end
    fprintf('Session info saved: %s (mouse %s, %g um/px; change with the session-info button)\n', ...
        txtFile, session.mouse_id, session.um_per_px);
catch ME
    warning('imaq_session_info:Text', ...
        'session_info.txt not written (%s). The values are still saved in the .mat files.', ME.message);
end
end

function session = imaq_session_info(app, forceAsk)
% Ask once per session for the recording conditions, and keep them in
% app.recobj.session. save_frame_times writes them into every
% trial_XXX_frames.mat (variable "session"), and main_loop saves recobj
% (with recobj.session) in the daq_XX.mat file.
%
%   imaq_session_info(app)         % asks only when the session is new
%   imaq_session_info(app, true)   % asks again (to correct a value)
%
% Called by main_loop when DAQ START is pressed. A session is one movie
% folder (Movie_N, made by SAVE CAM ON), or one daq file when the camera
% is not saved. Pressing DAQ START again for the same folder does not ask
% again.
%
% Fields of session:
%   mouse_id      : from the Mouse ID box of BitPlayer (editable here)
%   strain        : e.g. 'C57BL/6J'
%   led_dial      : mark on the LED driver dial, e.g. 'd5'
%   illumination  : e.g. 'f40 (AC254-040-B), L 30.3 mm'
%   lens          : e.g. 'Kowa LM100JC1MS, extension ~53 mm, F2.8 (open), focus ring inf'
%   um_per_px     : number, um per movie pixel (Mode1), e.g. 22
%   stim_note     : stimulus conditions, free text
%   confirmed     : false if the dialog was cancelled (defaults were used)
%   time, key, folder, roi_position
%
% The last values entered are offered next time
% (getpref('BitPlayer','session_info')); the first defaults are in
% camera_config.m (cfg.session_defaults).

if nargin < 2
    forceAsk = false;
end
session = struct();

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
    session = app.recobj.session;   % already entered for this session
    return
end

%% Values offered in the dialog
cfg = camera_config();
s = cfg.session_defaults;
if ispref('BitPlayer', 'session_info')
    last = getpref('BitPlayer', 'session_info');
    names = fieldnames(s);
    for k = 1:numel(names)
        if isfield(last, names{k})
            s.(names{k}) = last.(names{k});
        end
    end
end
try
    if ~isempty(app.EditFieldMouseID.Value)
        s.mouse_id = app.EditFieldMouseID.Value;
    end
catch
end

prompt = { ...
    'Mouse ID', ...
    'Strain', ...
    'LED dial position (e.g. d1, d5)', ...
    'Illumination (lens, L)', ...
    'Camera lens (lens, extension, F, focus ring)', ...
    'um/px (movie pixel)', ...
    'Stimulus conditions (note)'};
def = {char(s.mouse_id), char(s.strain), char(s.led_dial), ...
    char(s.illumination), char(s.lens), num2str(s.um_per_px), char(s.stim_note)};
opts.Resize = 'on';
opts.WindowStyle = 'modal';
answer = inputdlg(prompt, sprintf('Session information: %s', folder), ...
    [1 70], def, opts);

%% Read the answers
if isempty(answer)
    warning('imaq_session_info:Cancelled', ...
        'Session information cancelled: the values shown were saved with confirmed = false.');
    answer = def;
    confirmed = false;
else
    confirmed = true;
end
session.mouse_id = strtrim(answer{1});
session.strain = strtrim(answer{2});
session.led_dial = strtrim(answer{3});
session.illumination = strtrim(answer{4});
session.lens = strtrim(answer{5});
session.um_per_px = str2double(answer{6});
if ~(isfinite(session.um_per_px) && session.um_per_px > 0)
    warning('imaq_session_info:UmPerPx', ...
        'um/px "%s" is not a positive number; saved as NaN.', answer{6});
    session.um_per_px = NaN;
end
session.stim_note = strtrim(answer{7});
session.confirmed = confirmed;
session.time = char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss'));
session.key = key;
session.folder = folder;
session.roi_position = [];
try
    session.roi_position = double(app.imaq.vid.ROIPosition);
catch
end

app.recobj.session = session;

%% Remember for next time (mouse ID comes from the BitPlayer box)
pref = rmfield(session, {'confirmed', 'time', 'key', 'folder', 'roi_position'});
setpref('BitPlayer', 'session_info', pref);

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
    fprintf('Session information saved: %s\n', txtFile);
catch ME
    warning('imaq_session_info:Text', ...
        'session_info.txt not written (%s). The values are still saved in the .mat files.', ME.message);
end
end

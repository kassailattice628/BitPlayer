function changed = edit_session_info(app, apply)
% Dialog to change the recording conditions saved with every session
% (strain, illumination, lens, um/px, LED dial, note). For the session-info
% button of BitPlayer:  edit_session_info(app)
%
%   OK     : the values are kept (setpref) and used for every session from
%            now on. If a session is open (SAVE ON / SAVE CAM ON), its
%            session_info.txt and the trials recorded from now on get the
%            new values; trials already recorded keep the old ones.
%   Cancel : nothing is changed.
%
% The mouse ID is not here: it is taken from the Mouse ID box. The visual
% stimulus is recorded by PTB. First defaults: camera_config.m
% (cfg.session_defaults).

if nargin < 2
    apply = true;
end
changed = false;
cfg = camera_config();
v = session_values(cfg);

prompt = { ...
    'Strain', ...
    'Illumination (lens, L)', ...
    'Camera lens (lens, extension, F, focus ring)', ...
    'um/px (movie pixel)', ...
    'LED dial (optional, approximate)', ...
    'Note (optional, e.g. camera moved)'};
def = {char(v.strain), char(v.illumination), char(v.lens), num2str(v.um_per_px), ...
    char(v.led_dial), char(v.note)};
opts.Resize = 'on';
opts.WindowStyle = 'modal';
answer = inputdlg(prompt, 'Session information (used for the next sessions)', [1 70], def, opts);

if isempty(answer)
    fprintf('Session info: cancelled, nothing changed.\n');
    return
end

v.strain = strtrim(answer{1});
v.illumination = strtrim(answer{2});
v.lens = strtrim(answer{3});
um = str2double(answer{4});
if isfinite(um) && um > 0
    v.um_per_px = um;
else
    warning('edit_session_info:UmPerPx', ...
        'um/px "%s" is not a positive number; kept %g.', answer{4}, v.um_per_px);
end
v.led_dial = strtrim(answer{5});
v.note = strtrim(answer{6});
setpref('BitPlayer', 'session_info', v);
changed = true;
fprintf('Session info: saved (used from the next session on).\n');

% Apply to the session that is open now
if apply && isfield(app.recobj, 'session')
    app.recobj = rmfield(app.recobj, 'session');
    s = imaq_session_info(app);
    if ~isempty(fieldnames(s))
        fprintf('Session info: also applied to the open session (trials from now on).\n');
    end
end
end

function h = Plot_eye_excluded_area(app, ax)
% Stimulus boxes of the trials left out of the last "Averaged by Stim"
% because of the eye ("Remove saccade/blink trials"), drawn over the grey
% boxes of Plot_stim_area:
%   red    = blink or pupil not found (also when the eye moved too)
%   orange = eye movement only
% From imgobj.eye_excluded and imgobj.eye_movement.reason
% (Get_eye_movement_trials).
%
% 2026-12-25

h = [];
im = app.imgobj;
s = app.sobj;
if ~isfield(im, 'eye_excluded') || isempty(im.eye_excluded)
    return
end
if ~isfield(s, 'stim_area_X') || ~isfield(s, 'stim_area_trial')
    return
end
[blink, moved] = Get_eye_excluded_kind(im);
has = any(s.stim_area_X ~= 0, 1);
groups = {moved, [1, 0.72, 0.4];     % orange: eye movement
          blink, [1, 0.55, 0.55]};   % red: blink / no pupil
hold(ax, 'on');
for g = 1:2
    k = ismember(s.stim_area_trial, groups{g, 1}) & has;
    if any(k)
        h = [h; fill(ax, s.stim_area_X(:, k), s.stim_area_Y(:, k), ...
            groups{g, 2}, 'EdgeColor', 'none')]; %#ok<AGROW>
    end
end
hold(ax, 'off');
end

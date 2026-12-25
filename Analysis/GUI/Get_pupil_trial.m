function P = Get_pupil_trial(pupil_file, n)
% Pupil results of one trial from pupil_session.mat (pupil_track.py).
%
%   P = Get_pupil_trial(pupil_file, n)
%
%   P.t_rel   frame time from the start of the DAQ capture (s)
%   P.t_stim  frame time from the stimulus onset (s)
%   P.cx, P.cy, P.dia, P.dia_mm, P.minor, P.angle, P.glint_x, P.glint_y
%   P.ok      logical, frames to use
%   P.detected logical, pupil found (ok or flagged); false = blink, eyelid...
%   P.range   session-wide [min max] of cx, cy, dia, dia_mm (ok frames),
%             for Fix_Y
% Returns [] if trial n is not in the file.
%
% The file is read once and kept (reloaded when the file changes).

persistent S file stamp bad
P = [];
if isempty(pupil_file) || ~isfile(pupil_file)
    return
end
info = dir(pupil_file);
if isequal(bad, {pupil_file, info.datenum})
    return      % already failed; warned once
end
if isempty(S) || ~strcmp(file, pupil_file) || ~isequal(stamp, info.datenum)
  try
    S = load(pupil_file);
    file = pupil_file;
    stamp = info.datenum;
    % Trial numbers from the names (trial_001 -> 1)
    names = S.trial;
    if ischar(names), names = cellstr(names); end
    if isstring(names), names = cellstr(names); end
    names = cellfun(@(x) strtrim(char(x)), names(:), 'UniformOutput', false);
    S.trial_num = str2double(regexp(names, '\d+', 'match', 'once'));
    % Session-wide ranges of ok frames
    ok = S.ok > 0;
    keys = {'cx', 'cy', 'dia', 'dia_mm'};
    for i = 1:numel(keys)
        k = keys{i};
        if isfield(S, k)
            v = S.(k)(ok);
            v = v(isfinite(v));
            if isempty(v), S.range.(k) = [NaN NaN];
            else,           S.range.(k) = [min(v), max(v)];
            end
        end
    end
  catch ME
    warning('Get_pupil_trial:Read', ...
        'Cannot use %s (%s). Showing raw AI channels.', pupil_file, ME.message);
    S = []; file = ''; stamp = [];
    bad = {pupil_file, info.datenum};
    return
  end
end

row = find(S.trial_num == n, 1);
if isempty(row)
    return
end
nf = find(~isnan(S.detected(row, :)), 1, 'last');   % NaN = padding
if isempty(nf)
    return
end
keys = {'t_rel', 't_stim', 'cx', 'cy', 'dia', 'dia_mm', 'minor', 'angle', ...
    'glint_x', 'glint_y'};
for i = 1:numel(keys)
    k = keys{i};
    if isfield(S, k)
        P.(k) = S.(k)(row, 1:nf)';
    else
        P.(k) = nan(nf, 1);
    end
end
P.ok = S.ok(row, 1:nf)' > 0;
P.detected = S.detected(row, 1:nf)' > 0;   % pupil found (ok or flagged)
P.range = S.range;
P.n_frames = nf;
end

function [pupil_file, movie_dir, msg] = Find_pupil_session(mainvar, recobj, fname, ask)
% Find the pupil results (pupil_track.py) of the movie folder that goes
% with a daq file.
%
%   [pupil_file, movie_dir, msg] = Find_pupil_session(mainvar, recobj, fname, ask)
%
%   daq   : <root>/<yyyymmdd>daq/<mouse>/daq_N.mat
%   movie : <root>/<yyyymmdd>Camera/<mouse>/Movie_N        (same N)
%   pupil : <movie>/pupil/pupil_session.mat
%
% If it is not there and ask is true, a dialog lets you pick
% pupil_session.mat (e.g. results written with --out elsewhere).
% Open_daq_mat asks only with setpref('BitPlayer_Analysis','AskPupilFile',true);
% by default nothing is asked and the data open without pupil results.
% pupil_file is '' when there are no results (raw AI0, AI1, AI4 are shown).

if nargin < 4
    ask = false;
end
pupil_file = '';
movie_dir = '';

% Session number N
N = [];
tok = regexp(fname, 'daq_(\d+)', 'tokens', 'once');
if ~isempty(tok)
    N = str2double(tok{1});
elseif isstruct(recobj) && isfield(recobj, 'savecount')
    N = recobj.savecount;
end

cands = {};
if ~isempty(N) && isfield(mainvar, 'dirname_daq')
    d = regexprep(mainvar.dirname_daq, '[\\/]+$', '');   % no trailing separator
    [up1, mouse] = fileparts(d);           % <mouse>
    [root, daydir] = fileparts(up1);       % e.g. 20261209daq
    if ~isempty(mouse) && ~isempty(daydir)
        day = regexprep(daydir, '(?i)daq$', '');
        cams = {'Camera', 'camera', 'video', 'Video'};
        for i = 1:numel(cams)
            cands{end+1} = fullfile(root, [day, cams{i}], mouse, ...
                ['Movie_', num2str(N)]); %#ok<AGROW>
        end
    end
end
% Path written by the recording PC (works when analysing on that PC)
if ~isempty(N) && isstruct(recobj) && isfield(recobj, 'SaveMovieDirMouse')
    cands{end+1} = fullfile(recobj.SaveMovieDirMouse, ['Movie_', num2str(N)]);
end

for i = 1:numel(cands)
    f = fullfile(cands{i}, 'pupil', 'pupil_session.mat');
    if isfolder(cands{i}) && isempty(movie_dir)
        movie_dir = cands{i};
    end
    if isfile(f) && Is_pupil_file(f)
        pupil_file = f;
        movie_dir = cands{i};
        msg = sprintf('Pupil results: %s', f);
        return
    end
end

if ~isempty(movie_dir)
    msg = sprintf(['No pupil results in %s. Run:\n  python pupil_track.py %s\n' ...
        'Showing raw AI0 (strobe), AI1 and AI4 for now.'], movie_dir, movie_dir);
else
    msg = 'Movie folder not found; showing raw AI0 (strobe), AI1 and AI4.';
end

if ask
    start = movie_dir;
    if isempty(start) && isfield(mainvar, 'dirname_daq')
        start = mainvar.dirname_daq;
    end
    [f, p] = uigetfile(fullfile(start, '*.mat'), ...
        'pupil_session.mat for this daq file (Cancel: show raw AI0, AI1, AI4)');
    if ~isequal(f, 0)
        if Is_pupil_file(fullfile(p, f))
            pupil_file = fullfile(p, f);
            msg = sprintf('Pupil results: %s', pupil_file);
        else
            msg = sprintf('%s is not a pupil_session.mat; showing raw AI channels.', f);
        end
    end
end
end

%% ------------------------------------------------------------------------
function tf = Is_pupil_file(f)
% pupil_session.mat from pupil_track.py has these variables.
tf = false;
try
    v = who('-file', f);
    tf = all(ismember({'trial', 'detected', 'ok', 'cx', 'cy'}, v));
catch
end
end

function info = Check_ptb_trial_settings(sobj, ParamsSave, fname)
% Check, when a ptb file is opened, that the settings that place the
% stimulus did not change between the trials of the file (2026-12-23).
%
%   info = Check_ptb_trial_settings(sobj, ParamsSave, fname)
%
% The PTB GUI is not locked while trials run, so Pattern, Monitor
% Division (DivNum), Fixed Position (FixPos), the area (Distance), Divide
% (Div_grid) and the monitor distance can change in the middle of a file;
% sobj in the file holds only the values of the last trial. Since
% 2026-12-23 PTB saves these values with every trial (p.stim1.Pattern,
% DivNum, FixPos, Area_deg, Area_div, MonitorDist_mm).
%
% If they changed, the Command Window lists from which trial and a
% warning dialog says that maps based on sobj (grid size, centre) are not
% valid for the whole file. Files made before 2026-12-23 have no such
% values: nothing can be checked (info.checked = false).
%
% Also tells about stimuli whose meaning changed on 2026-12-16 (files
% without sobj.RandSeed were made before): Moving Spot and Random Dot
% Motion 90 deg = downward; Random Dot Motion at 1/3 of the set speed;
% Looming up to half of the set size. The values are NOT changed.
%
% info.checked  true when the file has per-trial settings
% info.constant true when they are the same in all stimulus trials
% info.changes  text lines, one per change
% info.old_ptb  true for a file made before 2026-12-16

if nargin < 3
    fname = '';
end
info = struct('checked', false, 'constant', true, 'changes', {{}}, ...
    'old_ptb', ~isfield(sobj, 'RandSeed'));

%% Per-trial settings
names = {'Pattern', 'DivNum', 'FixPos', 'Area_deg', 'Area_div', 'MonitorDist_mm'};
prev = [];
nPrev = 0;
for n = 1:numel(ParamsSave)
    if isempty(ParamsSave{n}) || ~isfield(ParamsSave{n}, 'stim1')
        continue
    end
    s1 = ParamsSave{n}.stim1;
    if s1.Blank || ~isfield(s1, 'DivNum')
        continue
    end
    info.checked = true;
    cur = struct();
    for k = 1:numel(names)
        cur.(names{k}) = s1.(names{k});
    end
    if ~isempty(prev)
        for k = 1:numel(names)
            a = prev.(names{k});
            b = cur.(names{k});
            if ~isequal(a, b)
                info.constant = false;
                info.changes{end + 1} = sprintf('trial %d: %s %s -> %s (from trial %d)', ...
                    n, names{k}, val2str(a), val2str(b), nPrev);
            end
        end
    end
    prev = cur;
    nPrev = n;
end

if info.checked && ~info.constant
    fprintf('Settings changed within %s:\n', fname);
    fprintf('  %s\n', info.changes{:});
    warndlg({sprintf('The stimulus settings changed within %s', fname), ...
        info.changes{1:min(5, end)}, ...
        'Maps based on sobj (grid size, centre) are valid only for the last part.', ...
        'See the Command Window for all changes.'}, 'PTB settings changed');
elseif info.checked
    p = prev;
    fprintf('PTB settings (same in all trials): %s, %dx%d #%d, area %g deg / %d, %g mm\n', ...
        p.Pattern, p.DivNum, p.DivNum, p.FixPos, p.Area_deg, p.Area_div, p.MonitorDist_mm);
else
    disp('PTB settings per trial: not in this file (before 2026-12-23); sobj (last trial) is used.');
end

%% Stimuli whose meaning changed on 2026-12-16
if info.old_ptb && isfield(sobj, 'Pattern')
    switch sobj.Pattern
        case 'Moving Spot'
            disp('Note: file made before 2026-12-16: Moving Spot 90 deg = DOWNWARD (Moving Bar: upward). Angles not changed.');
        case 'Random Dot Motion'
            disp(['Note: file made before 2026-12-16: Random Dot Motion 90 deg = DOWNWARD ', ...
                '(Moving Bar: upward), and the dots moved at 1/3 of MoveSpd. Values not changed.']);
        case 'Looming'
            disp('Note: file made before 2026-12-16: the Looming spot grew only to half of LoomingMaxSize.');
    end
end

end

function t = val2str(v)
if ischar(v) || isstring(v)
    t = char(v);
else
    t = num2str(v);
end
end

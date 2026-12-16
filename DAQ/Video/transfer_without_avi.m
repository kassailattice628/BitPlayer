function T = transfer_without_avi(src, dst, opts)
% Copy the dated folders of a data folder (e.g. 20261208Camera,
% 20261209daq) to another place without the .avi movies (Windows,
% robocopy), each folder ONCE.
%
%   transfer_without_avi(src, dst)
%   transfer_without_avi(src, dst, Name=Value, ...)
%   T = transfer_without_avi(...)          % what was done, as a table
%
%   src : e.g. 'C:\Users\<user>\Research\BitPlayerData'
%   dst : e.g. '\\<server>\<share>' (Samba: open it once in
%         Explorer so that Windows has the password) or 'E:\BitPlayerData'
%
% Every folder directly under src is copied to a folder of the same name
% under dst (src\20261208Camera -> dst\20261208Camera), with everything
% in it except *.avi and *.tmp.mp4 (unfinished conversions).
%
% Each folder is sent only once: after a folder has been copied and
% checked, its name is written to <src>\transfer_history.csv, and later
% runs skip it, even if its files were moved or renamed on dst after the
% analysis. (Without this, robocopy would copy the moved files again.)
% Exceptions: a folder with no files is not sent; a folder dated today is
% sent but not written to the history (recording may still go on), so the
% next run sends what was added later; a folder in the history that no
% longer exists on dst at all (deleted there) is sent again
% (MissingOnDst='skip' turns this off, e.g. if whole folders are moved
% away on dst after the analysis).
%
% Options (Name=Value):
%   Since  : 'yyyyMMdd'. Only folders whose name starts with a date on or
%            after this one (folders without a date at the start are
%            skipped). Use it the first time, so that folders sent before
%            this function existed are not sent again:
%              transfer_without_avi(src, dst, Since='20261208')
%   Folders: names of folders to send (others are skipped), e.g.
%            {'20261209Camera','20261209daq'}
%   DryRun : true lists what would be sent and copies nothing (default false)
%   Force  : true also sends folders already in the history (default false)
%   MissingOnDst : 'resend' (default) sends a folder of the history again
%            when dst has no folder of that name; 'skip' never does
%
% Inside a folder robocopy compares file by file (name, size, time +-2 s
% with /FFT): files already in dst are skipped, files newer in dst are
% never overwritten (/XO), nothing in src or dst is deleted. After the
% copy, a list-only robocopy (/L) checks that nothing is left; only then
% is the folder written to the history.
%
% Progress (2026-12-16): before copying, the files still to copy are
% counted (as robocopy decides: missing on dst, other size, or newer in
% src). They are then copied in groups of up to 50 files, and after each
% group the Command Window shows the files and MB done, the speed and the
% time left, e.g.
%   [1/2] 20261216Camera: 412 files, 286.4 MB to copy
%      35% 100/412 files, 101.2/286.4 MB, 4.1 MB/s, about 45 s left
%
% Log: <src>\transfer_log.txt (robocopy output, appended).
%
% The .avi files can be deleted afterwards (only those whose .mp4 passed
% the frame check):
%   convert_session_movies(src, Recursive=true, DeleteOriginal=true)

arguments
    src
    dst
    opts.Since = ''
    opts.Folders = {}
    opts.DryRun (1,1) logical = false
    opts.Force (1,1) logical = false
    opts.MissingOnDst {mustBeMember(opts.MissingOnDst, {'resend', 'skip'})} = 'resend'
end

if ~ispc
    error('transfer_without_avi:Windows', 'robocopy is a Windows command.');
end
src = trim_sep(char(src));
dst = trim_sep(char(dst));
if ~isfolder(src)
    error('transfer_without_avi:NoSource', 'Folder not found: %s', src);
end
if ~opts.DryRun && ~isfolder(dst)
    error('transfer_without_avi:NoDest', ...
        'Destination not found: %s (open it in Explorer first).', dst);
end
logFile = fullfile(src, 'transfer_log.txt');
histFile = fullfile(src, 'transfer_history.csv');
copyOpts = '/E /XF *.avi *.tmp.mp4 /XX /XO /R:1 /W:1 /NP /FFT';

%% Folders to send
d = dir(src);
names = {d([d.isdir]).name};
names = names(~ismember(names, {'.', '..'}));
done = read_history(histFile);

T = table('Size', [0 4], 'VariableTypes', {'string', 'string', 'logical', 'string'}, ...
    'VariableNames', {'folder', 'status', 'ok', 'message'});
send = {};
for k = 1:numel(names)
    n = names{k};
    if ~isempty(opts.Folders) && ~ismember(n, cellstr(opts.Folders))
        continue
    end
    if ~isempty(opts.Since)
        dt = regexp(n, '^(\d{8})', 'tokens', 'once');
        if isempty(dt) || string(dt{1}) < string(opts.Since)
            continue
        end
    end
    if ~opts.Force && ismember(n, done)
        if strcmp(opts.MissingOnDst, 'resend') && ~isfolder(fullfile(dst, n))
            fprintf('  %s: in the history but not on %s -> sent again\n', n, dst);
        else
            T = [T; {string(n), "already sent", true, ""}]; %#ok<AGROW>
            continue
        end
    end
    if ~has_files(fullfile(src, n))
        T = [T; {string(n), "empty, skipped", true, ""}]; %#ok<AGROW>
        continue
    end
    send{end + 1} = n; %#ok<AGROW>
end

nDone = sum(T.status == "already sent");
nEmpty = sum(T.status == "empty, skipped");
fprintf('%s -> %s: %d folder(s) to send, %d already sent (in transfer_history.csv), %d empty.\n', ...
    src, dst, numel(send), nDone, nEmpty);
today = char(datetime('now', 'Format', 'yyyyMMdd'));
if isempty(send)
    return
end
fprintf('  %s\n', send{:});

%% Dry run: list the files that would be copied
if opts.DryRun
    fprintf('DRY RUN: nothing is copied.\n');
    for k = 1:numel(send)
        fprintf('\n=== %s ===\n', send{k});
        cmd = sprintf('robocopy "%s" "%s" %s /L /NJH /NDL', ...
            fullfile(src, send{k}), fullfile(dst, send{k}), copyOpts);
        system(cmd);
        T = [T; {string(send{k}), "dry run", true, ""}]; %#ok<AGROW>
    end
    return
end

%% Copy each folder, check it, write it to the history
for k = 1:numel(send)
    n = send{k};
    s = fullfile(src, n);
    t = fullfile(dst, n);
    t0 = tic;
    st = copy_with_progress(s, t, sprintf('[%d/%d] %s', k, numel(send), n), logFile);
    % check: nothing left to copy (bit 1 = files would be copied, >= 8 = errors)
    [st2, out] = system(sprintf('robocopy "%s" "%s" %s /L /NJH /NJS /NDL', s, t, copyOpts));
    ok = st < 8 && st2 < 8 && bitand(st2, 1) == 0;
    if ok && startsWith(n, today)
        fprintf('    OK (%.0f s); dated today, so not written to the history (sent again next time)\n', toc(t0));
        T = [T; {string(n), "sent (today, not recorded)", true, ""}]; %#ok<AGROW>
    elseif ok
        append_history(histFile, n, dst);
        fprintf('    OK (%.0f s)\n', toc(t0));
        T = [T; {string(n), "sent", true, ""}]; %#ok<AGROW>
    else
        msg = sprintf('robocopy exit %d, check exit %d: %s', st, st2, strtrim(out));
        warning('transfer_without_avi:Failed', '%s not complete (%s). See %s', n, msg, logFile);
        T = [T; {string(n), "FAILED", false, string(msg)}]; %#ok<AGROW>
    end
end
fprintf('Done: %d sent, %d failed. History: %s\n', ...
    sum(startsWith(T.status, "sent")), sum(T.status == "FAILED"), histFile);
end

%% ------------------------------------------------------------------
function st = copy_with_progress(s, t, label, logFile)
% Copy the files of folder s (and its subfolders) to t, without *.avi
% and *.tmp.mp4, in groups of up to 50 files, printing the progress.
% Returns the highest robocopy exit code (>= 8: error).
groupSize = 50;
fileOpts = '/XO /R:1 /W:1 /NP /FFT /NJH /NJS /NDL /NFL';

F = files_to_copy(s, t);
totalMB = sum([F.bytes]) / 1e6;
nTotal = numel(F);
if nTotal == 0
    fprintf('%s: nothing new to copy\n', label);
    st = 0;
    return
end
fprintf('%s: %d files, %.1f MB to copy\n', label, nTotal, totalMB);

st = 0;
t0 = tic;
nDone = 0;
mbDone = 0;
tLast = -inf;
dirs = unique({F.rel});
for i = 1:numel(dirs)
    G = F(strcmp({F.rel}, dirs{i}));
    sd = fullfile(s, dirs{i});
    td = fullfile(t, dirs{i});
    for j = 1:groupSize:numel(G)
        g = G(j:min(j + groupSize - 1, numel(G)));
        names = sprintf(' "%s"', g.name);
        stj = system(sprintf('robocopy "%s" "%s"%s %s /LOG+:"%s"', ...
            trim_sep(sd), trim_sep(td), names, fileOpts, logFile));
        st = max(st, stj);
        nDone = nDone + numel(g);
        mbDone = mbDone + sum([g.bytes]) / 1e6;
        el = toc(t0);
        % one line at most every 2 s (and always the last one)
        if el - tLast >= 2 || nDone == nTotal
            tLast = el;
            speed = mbDone / max(el, eps);
            if nDone < nTotal && speed > 0
                left = sprintf(', about %.0f s left', (totalMB - mbDone) / speed);
            else
                left = '';
            end
            fprintf('   %3.0f%% %d/%d files, %.1f/%.1f MB, %.1f MB/s%s\n', ...
                100 * mbDone / max(totalMB, eps), nDone, nTotal, ...
                mbDone, totalMB, speed, left);
        end
    end
end
end

function F = files_to_copy(s, t)
% Files under s that robocopy would copy (no *.avi, *.tmp.mp4): missing
% on t, another size, or newer in s by more than 2 s (/FFT, /XO).
% t is listed once (one network listing, not one per file).
L = list_files(s);
D = list_files(t);
dstKey = strcat({D.rel}, '|', {D.name});
F = struct('rel', {}, 'name', {}, 'bytes', {});
for i = 1:numel(L)
    nm = L(i).name;
    if endsWith(lower(nm), '.avi') || endsWith(lower(nm), '.tmp.mp4')
        continue
    end
    j = find(strcmpi(dstKey, [L(i).rel, '|', nm]), 1);
    if ~isempty(j)
        same = D(j).bytes == L(i).bytes && L(i).datenum <= D(j).datenum + 2 / 86400;
        newerOnDst = L(i).datenum < D(j).datenum - 2 / 86400;
        if same || newerOnDst
            continue   % already there, or newer there (/XO never overwrites)
        end
    end
    F(end + 1) = struct('rel', L(i).rel, 'name', nm, 'bytes', L(i).bytes); %#ok<AGROW>
end
end

function L = list_files(root)
% all files under root, with the folder relative to root (rel)
L = struct('rel', {}, 'name', {}, 'bytes', {}, 'datenum', {});
if ~isfolder(root)
    return
end
d = dir(fullfile(root, '**', '*'));
d = d(~[d.isdir]);
for i = 1:numel(d)
    rel = regexprep(d(i).folder(numel(root) + 1:end), '^[\\/]', '');
    L(end + 1) = struct('rel', rel, 'name', d(i).name, ...
        'bytes', d(i).bytes, 'datenum', d(i).datenum); %#ok<AGROW>
end
end

function names = read_history(f)
names = {};
if isfile(f)
    try
        H = readtable(f, 'TextType', 'string', 'Delimiter', ',');
        names = cellstr(H.folder);
    catch ME
        warning('transfer_without_avi:History', 'Cannot read %s (%s).', f, ME.message);
    end
end
end

function append_history(f, name, dst)
newFile = ~isfile(f);
fid = fopen(f, 'a', 'n', 'UTF-8');
if fid < 0
    warning('transfer_without_avi:History', 'Cannot write %s.', f);
    return
end
if newFile
    fprintf(fid, 'folder,time,dst\r\n');
end
fprintf(fid, '%s,%s,%s\r\n', name, char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss')), dst);
fclose(fid);
end

function tf = has_files(folder)
% true if the folder or a subfolder holds at least one file
f = dir(fullfile(folder, '**', '*'));
tf = any(~[f.isdir]);
end

function p = trim_sep(p)
% robocopy reads a trailing backslash before a closing quote as an escape
if numel(p) > 3 && (p(end) == '\' || p(end) == '/')
    p = p(1:end - 1);
end
end

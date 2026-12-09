function ok = transfer_without_avi(src, dst)
% Copy a data folder to another place without the .avi movies (Windows,
% robocopy). The mp4 movies, frames.mat, daq files, session_info.txt and
% convert_log.csv are copied with the folder structure.
%
%   ok = transfer_without_avi(src, dst)
%
%   src : e.g. 'C:\Users\lattice\Research\BitPlayerData'
%   dst : e.g. 'E:\BitPlayerData' (external disk) or '\\ubuntu-pc\share\BitPlayerData'
%         (Samba: use the \\server\share path; open it once in Explorer so
%         that Windows has the password)
%
% - Files already in dst (same size and time) are skipped, so it can be run
%   again at any time and continues an interrupted copy.
% - Nothing in src is changed or deleted.
% - Excluded: *.avi and *.tmp.mp4 (unfinished conversions).
% - After the copy, robocopy is run again in list-only mode (/L): when it
%   finds nothing left to copy, every file is in dst -> ok = true.
% - Log: <dst>\copy_log.txt (appended).
%
% The .avi files can be deleted afterwards (only those whose .mp4 passed
% the frame check):
%   convert_session_movies(src, Recursive=true, DeleteOriginal=true)

if ~ispc
    error('transfer_without_avi:Windows', 'robocopy is a Windows command.');
end
src = char(src);
dst = char(dst);
if ~isfolder(src)
    error('transfer_without_avi:NoSource', 'Folder not found: %s', src);
end
if ~isfolder(dst)
    [okDir, msg] = mkdir(dst);
    if ~okDir
        error('transfer_without_avi:NoDest', 'Cannot create %s (%s).', dst, msg);
    end
end
logFile = fullfile(dst, 'copy_log.txt');
% /FFT: compare file times with 2 s tolerance. Needed for Samba (Ubuntu)
% and NAS destinations, where times are stored differently; without it
% robocopy may copy every file again on each run.
opts = '/E /XF *.avi *.tmp.mp4 /R:1 /W:1 /NP /FFT';

%% 1. Copy
fprintf('Copying %s -> %s (without .avi) ...\n', src, dst);
t0 = tic;
cmd = sprintf('robocopy "%s" "%s" %s /LOG+:"%s"', trim_sep(src), trim_sep(dst), opts, logFile);
st = system(cmd);
% robocopy: 0 = nothing to copy, 1 = copied, 2-7 = other differences
% (extra files in dst etc.), 8 or more = some files failed
if st >= 8
    warning('transfer_without_avi:Failed', ...
        'robocopy reported failures (exit code %d). See %s', st, logFile);
end
fprintf('Copy finished in %.0f s (robocopy exit code %d).\n', toc(t0), st);

%% 2. Check: nothing left to copy?
cmd = sprintf('robocopy "%s" "%s" %s /L /NJH /NJS /NDL /NFL', trim_sep(src), trim_sep(dst), opts);
[st2, out] = system(cmd);
left = bitand(st2, 1) == 1 || st2 >= 8;   % bit 1: files would be copied
ok = ~left;
if ok
    fprintf('Check OK: every file (except .avi) is in %s\n', dst);
else
    warning('transfer_without_avi:Incomplete', ...
        'Some files are still missing in %s (check exit code %d):\n%s', dst, st2, strtrim(out));
end
end

function p = trim_sep(p)
% robocopy reads a trailing backslash before a closing quote as an escape
if numel(p) > 3 && (p(end) == '\' || p(end) == '/')
    p = p(1:end - 1);
end
end

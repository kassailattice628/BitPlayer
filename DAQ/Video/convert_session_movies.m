function T = convert_session_movies(sessionDir, opts)
% Convert the trial movies of one session (trial_XXX.avi, MJPEG) to
% H.264 mp4 (gray) with ffmpeg, check them, and log the result.
%
%   convert_session_movies(sessionDir)
%   convert_session_movies(sessionDir, Name=Value, ...)
%   T = convert_session_movies(...)        % the log as a table
%
% sessionDir : folder with trial_XXX.avi (e.g. ...\Movie_3). Empty or
%              omitted: choose it in a dialog.
%
% Options (Name=Value):
%   CRF            : default 16 (camera_config: cfg.convert_crf). Must be
%                    0-19: CRF 20 or more removed small eye movements in
%                    the 2026-12-09 test, so it is refused.
%   Preset         : x264 preset, default 'veryfast'
%   PixFmt         : default cfg.convert_pix_fmt ('yuvj420p': opens in
%                    QuickTime and Fiji; 'gray' does not)
%   Overwrite      : true converts again even when a checked .mp4 exists
%                    (e.g. to replace the old 'gray' mp4 files; needs the
%                    .avi). Default false.
%   FFmpeg         : ffmpeg executable, default cfg.ffmpeg ('ffmpeg' on
%                    the PATH), e.g. 'C:\ffmpeg\bin\ffmpeg.exe'
%   FFprobe        : ffprobe executable, default: next to FFmpeg
%   DeleteOriginal : false (default) keeps every .avi. true deletes an
%                    .avi only after its .mp4 passed the frame check.
%   Recursive      : false (default). true also converts trial_*.avi in
%                    subfolders (e.g. all Movie_N folders of one mouse).
%   LogFile        : default <sessionDir>\convert_log.csv (appended)
%   ProgressFcn    : function handle, called before each movie as
%                    keepGoing = f(k, n, name) (k movies done of n) and once
%                    at the end as f(n, n, ''). Returning false stops after
%                    the current movie (used by convert_after_session for
%                    its progress bar and Cancel button).
%
% Command per movie (written to trial_XXX.tmp.mp4, renamed when checked):
%   ffmpeg -i trial_XXX.avi -c:v libx264 -preset veryfast -tune grain
%          -crf 16 -x264-params b-pyramid=none -pix_fmt yuvj420p
%          -movflags +faststart trial_XXX.mp4
% (cfg.convert_x264_params; cfg.convert_bframes = 0 adds -bf 0: no
% B-frames, for players such as Fiji's FFMPEG plugin)
% -tune grain is always used: without it small movements were removed.
%
% Check: number of video frames of .avi and .mp4 (ffprobe -count_packets)
% must be equal and > 0. The number of frame times in trial_XXX_frames.mat
% is logged too (frames_mat) but not used for the check.
%
% Restart: an .mp4 that already passes the check is skipped (and its
% .avi deleted only if DeleteOriginal=true). An .mp4 that fails the check
% is converted again. An .mp4 whose .avi is gone is not touched.
%
% Log (one row per movie, appended): time, avi, mp4, avi_MB, mp4_MB,
% ratio, frames_avi, frames_mp4, frames_mat, status, ok,
% original_deleted, crf, message.
%   status: converted / already_converted / failed
%
% Note: with PixFmt 'gray' (High 4:0:0, before 2026-12-10) QuickTime and
% Fiji could not open the mp4; 'yuvj420p' (default) opens there too.
%
% Example:
%   convert_session_movies('C:\Users\lattice\Research\BitPlayerData\Camera\...\Movie_3')
%   convert_session_movies(d, FFmpeg='C:\ffmpeg\bin\ffmpeg.exe')
%   convert_session_movies(d, DeleteOriginal=true)

arguments
    sessionDir = ''
    opts.CRF (1,1) double = NaN
    opts.Preset = ''
    opts.PixFmt = ''
    opts.Overwrite (1,1) logical = false
    opts.FFmpeg = ''
    opts.FFprobe = ''
    opts.DeleteOriginal (1,1) logical = false
    opts.Recursive (1,1) logical = false
    opts.LogFile = ''
    opts.ProgressFcn = []
end

cfg = camera_config();

%% Folder
sessionDir = char(sessionDir);
if isempty(sessionDir)
    sessionDir = uigetdir(pwd, 'Session folder with trial_XXX.avi');
    if isequal(sessionDir, 0)
        T = table();
        return
    end
end
if ~isfolder(sessionDir)
    error('convert_session_movies:NoFolder', 'Folder not found: %s', sessionDir);
end

%% Options
crf = opts.CRF;
if isnan(crf)
    crf = cfg.convert_crf;
end
if crf ~= round(crf) || crf < 0
    error('convert_session_movies:CRF', 'CRF must be an integer 0-19 (got %g).', crf);
end
if crf >= 20
    error('convert_session_movies:CRF', ...
        ['CRF %d refused: CRF 20 or more removed small eye movements ', ...
        '(2026-12-09 test). Use 19 or less (default 16).'], crf);
end
preset = char(opts.Preset);
if isempty(preset)
    preset = cfg.convert_preset;
end
pixFmt = char(opts.PixFmt);
if isempty(pixFmt)
    pixFmt = 'yuvj420p';
    if isfield(cfg, 'convert_pix_fmt')
        pixFmt = cfg.convert_pix_fmt;
    end
end
extra = '';
if isfield(cfg, 'convert_bframes') && ~isempty(cfg.convert_bframes)
    extra = sprintf('%s-bf %d ', extra, cfg.convert_bframes);
end
if isfield(cfg, 'convert_x264_params') && ~isempty(cfg.convert_x264_params)
    extra = sprintf('%s-x264-params %s ', extra, cfg.convert_x264_params);
end
ffmpeg = char(opts.FFmpeg);
if isempty(ffmpeg)
    ffmpeg = cfg.ffmpeg;
end
ffprobe = char(opts.FFprobe);
if isempty(ffprobe)
    [d, ~, e] = fileparts(ffmpeg);
    if isempty(d)
        ffprobe = 'ffprobe';
    else
        ffprobe = fullfile(d, ['ffprobe', e]);
    end
end
logFile = char(opts.LogFile);
if isempty(logFile)
    logFile = fullfile(sessionDir, 'convert_log.csv');
end

%% ffmpeg and ffprobe must run
check_tool(ffmpeg, 'FFmpeg');
check_tool(ffprobe, 'FFprobe');

%% Movies
if opts.Recursive
    files = dir(fullfile(sessionDir, '**', 'trial_*.avi'));
else
    files = dir(fullfile(sessionDir, 'trial_*.avi'));
end
files = files(~[files.isdir]);
nFiles = numel(files);
fprintf('convert_session_movies: %d movies in %s (CRF %d, %s, -tune grain, %s%s)\n', ...
    nFiles, sessionDir, crf, preset, extra, pixFmt);
if opts.DeleteOriginal
    fprintf('  DeleteOriginal = true: each .avi is deleted after its .mp4 passes the check.\n');
end

T = table();
t0 = tic;
for k = 1:nFiles
    if ~isempty(opts.ProgressFcn) && ~opts.ProgressFcn(k - 1, nFiles, files(k).name)
        fprintf('Cancelled before %s; %d of %d movies not processed (run again to continue).\n', ...
            files(k).name, nFiles - k + 1, nFiles);
        break
    end
    avi = fullfile(files(k).folder, files(k).name);
    [p, n] = fileparts(avi);
    mp4 = fullfile(p, [n, '.mp4']);
    tmp = fullfile(p, [n, '.tmp.mp4']);

    row = struct('time', string(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss')), ...
        'avi', string(avi), 'mp4', string(mp4), ...
        'avi_MB', files(k).bytes / 1e6, 'mp4_MB', NaN, 'ratio', NaN, ...
        'frames_avi', NaN, 'frames_mp4', NaN, 'frames_mat', NaN, ...
        'status', "failed", 'ok', false, 'original_deleted', false, ...
        'crf', crf, 'message', "");

    try
        row.frames_avi = count_frames(ffprobe, avi);
        row.frames_mat = frames_in_mat(fullfile(p, [n, '_frames.mat']));
        if ~(row.frames_avi > 0)
            error('no video frames could be counted in the .avi');
        end

        done = false;
        if isfile(mp4)
            nmp4 = count_frames(ffprobe, mp4);
            if opts.Overwrite
                % the old mp4 is replaced only after the new one passed the check
                row.message = "overwritten. ";
            elseif nmp4 == row.frames_avi
                row.frames_mp4 = nmp4;
                row.status = "already_converted";
                row.ok = true;
                done = true;
            else
                row.message = sprintf('existing mp4 had %g frames; converted again. ', nmp4);
                delete(mp4);
            end
        end

        if ~done
            if isfile(tmp)
                delete(tmp);
            end
            cmd = sprintf(['%s -hide_banner -nostdin -loglevel error -y -i %s ', ...
                '-map 0:v:0 -c:v libx264 -preset %s -tune grain -crf %d %s', ...
                '-pix_fmt %s -movflags +faststart -f mp4 %s'], ...
                qx(ffmpeg), q(avi), preset, crf, extra, pixFmt, q(tmp));
            [st, out] = run_cmd(cmd);
            if st ~= 0 || ~isfile(tmp)
                error('ffmpeg failed (exit %d): %s', st, last_line(out));
            end
            row.frames_mp4 = count_frames(ffprobe, tmp);
            if row.frames_mp4 ~= row.frames_avi
                delete(tmp);
                error('frame count differs: avi %g, mp4 %g (mp4 deleted)', ...
                    row.frames_avi, row.frames_mp4);
            end
            [okMove, msg] = movefile(tmp, mp4, 'f');
            if ~okMove
                error('could not rename %s to .mp4 (%s)', tmp, msg);
            end
            row.status = "converted";
            row.ok = true;
        end

        d = dir(mp4);
        row.mp4_MB = d.bytes / 1e6;
        row.ratio = row.mp4_MB / row.avi_MB;

        if row.ok && opts.DeleteOriginal
            delete(avi);
            row.original_deleted = ~isfile(avi);
            if ~row.original_deleted
                row.message = row.message + "avi could not be deleted. ";
            end
        end
    catch ME
        row.ok = false;
        row.status = "failed";
        row.message = string(row.message) + string(ME.message);
        if isfile(tmp)
            try, delete(tmp); catch, end
        end
    end

    fprintf('[%d/%d] %s  %.2f MB -> %.2f MB (%.0f%%), frames %g/%g, %s %s\n', ...
        k, nFiles, files(k).name, row.avi_MB, row.mp4_MB, 100 * row.ratio, ...
        row.frames_mp4, row.frames_avi, row.status, row.message);

    % Log this movie now, so the log is complete even if MATLAB stops
    row.message = string(row.message);   % same column type in every row
    row.status = string(row.status);
    R = struct2table(row, 'AsArray', true);
    try
        writetable(R, logFile, 'WriteMode', 'append');
    catch ME
        warning('convert_session_movies:Log', 'Log not written (%s): %s', logFile, ME.message);
    end
    T = [T; R]; %#ok<AGROW>
end

if ~isempty(opts.ProgressFcn)
    opts.ProgressFcn(nFiles, nFiles, '');
end

%% Summary
if ~isempty(T)
    okRows = T.ok;
    fprintf(['Done in %.0f s: %d converted, %d already converted, %d FAILED. ', ...
        'Size %.1f MB -> %.1f MB (ok movies). Log: %s\n'], toc(t0), ...
        sum(T.status == "converted"), sum(T.status == "already_converted"), ...
        sum(~okRows), sum(T.avi_MB(okRows)), sum(T.mp4_MB(okRows), 'omitnan'), logFile);
    if any(~okRows)
        warning('convert_session_movies:Failed', ...
            '%d movie(s) failed; their .avi files were kept. See the log.', sum(~okRows));
    end
end
end

%% ------------------------------------------------------------------
function check_tool(exe, name)
[st, out] = run_cmd(sprintf('%s -version', qx(exe)));
if st ~= 0
    error('convert_session_movies:NoTool', ...
        ['%s not found or not working: %s\n%s\n', ...
        'Give the full path, e.g. %s=''C:\\ffmpeg\\bin\\%s.exe''.'], ...
        name, exe, last_line(out), name, lower(name));
end
end

function n = count_frames(ffprobe, file)
% Number of video packets (= frames for these files) without decoding
cmd = sprintf(['%s -v error -select_streams v:0 -count_packets ', ...
    '-show_entries stream=nb_read_packets -of csv=p=0 %s'], qx(ffprobe), q(file));
[st, out] = run_cmd(cmd);
n = NaN;
if st == 0
    % The count is the only line that is just a number. Other lines (e.g.
    % "Exiting with exit code 0" printed by ffmpeg 9 builds) are ignored.
    tok = regexp(out, '^\s*(\d+)\s*$', 'tokens', 'lineanchors');
    if ~isempty(tok)
        n = str2double(tok{1}{1});
    end
end
end

function n = frames_in_mat(f)
n = NaN;
if isfile(f)
    try
        s = load(f, 'frame_t');
        n = numel(s.frame_t);
    catch
    end
end
end

function s = q(p)
% File names: always quoted (spaces, Japanese characters)
s = ['"', char(p), '"'];
end

function s = qx(p)
% Executables: quoted only when the path has a space, so that a plain
% 'ffmpeg' runs exactly as system('ffmpeg -version') does (2026-12-09:
% the quoted form was not found on Windows).
p = char(p);
if contains(p, ' ')
    s = ['"', p, '"'];
else
    s = p;
end
end

function [st, out] = run_cmd(cmd)
% On Windows, cmd.exe removes the first and last quote of a line that
% starts with a quote; the extra pair keeps them. Only needed when the
% executable itself is quoted (path with a space).
if ispc && startsWith(cmd, '"')
    cmd = ['"', cmd, '"'];
end
[st, out] = system(cmd);
end

function s = last_line(out)
lines = strtrim(splitlines(string(out)));
lines = lines(lines ~= "");
if isempty(lines)
    s = "";
else
    s = lines(end);
end
s = char(s);
end

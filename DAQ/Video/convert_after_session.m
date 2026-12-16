function T = convert_after_session(app, movieDir)
% Convert the movies of the session that just ended (called at the end of
% main_loop, after DAQ STOP and the last save).
%
%   T = convert_after_session(app, movieDir)
%
% - Does nothing when camera_config.m has convert_after_session = false.
% - Waits (at most 5 s) until the camera has written the last frames.
% - Disables DAQ START while it runs, so that no recording overlaps the
%   conversion (that could drop frames); restores the button afterwards,
%   also after an error.
% - Shows a progress bar with a Cancel button. Cancel stops after the
%   current movie; the rest is converted by the next run (already
%   converted movies are skipped), e.g. convert_session_movies(movieDir).
% - Deletes the .avi files only if convert_delete_original = true (and
%   only those whose .mp4 passed the frame check).
%
% The work itself is convert_session_movies (log: convert_log.csv in the
% folder).

T = table();
cfg = camera_config();
if ~isfield(cfg, 'convert_after_session') || ~cfg.convert_after_session
    return
end
if isempty(movieDir) || ~isfolder(movieDir)
    warning('convert_after_session:NoFolder', 'Movie folder not found: %s', movieDir);
    return
end
if isempty(dir(fullfile(movieDir, 'trial_*.avi')))
    return   % nothing recorded (e.g. stopped before the first trial)
end

%% 1. Let the camera finish writing the last movie
try
    vid = app.imaq.vid;
    t0 = tic;
    % only for disk logging; in memory mode (cfg.write_after_trial) the
    % movie was written by main_loop before this point
    diskMode = isvalid(vid) && strcmp(vid.LoggingMode, 'disk');
    while diskMode && isvalid(vid) && vid.DiskLoggerFrameCount < vid.FramesAcquired && toc(t0) < 5
        pause(0.1);
    end
    if diskMode && isvalid(vid) && vid.DiskLoggerFrameCount < vid.FramesAcquired
        warning('convert_after_session:Logging', ...
            'The last movie may be incomplete (%d of %d frames written).', ...
            vid.DiskLoggerFrameCount, vid.FramesAcquired);
    end
catch
end
pause(0.5);   % the movie file is closed after the last frame

%% 2. No recording while converting
startState = 'on';
try
    startState = app.DAQSTARTButton.Enable;
    app.DAQSTARTButton.Enable = 'off';
catch
end
restoreStart = onCleanup(@() restore_start(app, startState));

%% 3. Progress bar with Cancel
nAvi = numel(dir(fullfile(movieDir, 'trial_*.avi')));
[~, folderName] = fileparts(movieDir);
folderName = strrep(folderName, '_', '\_');   % waitbar text is TeX
h = waitbar(0, sprintf('%s: %d movies', folderName, nAvi), ...
    'Name', 'Converting movies to mp4', ...
    'CreateCancelBtn', @(src, ~) setappdata(ancestor(src, 'figure'), 'cancel', true));
setappdata(h, 'cancel', false);
closeBar = onCleanup(@() delete_if_valid(h));

    function keepGoing = progress(k, n, name)
        keepGoing = isvalid(h) && ~getappdata(h, 'cancel');
        if isvalid(h)
            if isempty(name)
                msg = sprintf('%s: done (%d movies)', folderName, n);
            else
                msg = sprintf('%s: %d / %d  %s', folderName, k + 1, n, strrep(name, '_', '\_'));
            end
            waitbar(k / max(n, 1), h, msg);
        end
        drawnow;
    end

%% 4. Convert
fprintf('Converting %s (%d movies) ...\n', movieDir, nAvi);
T = convert_session_movies(movieDir, ...
    'DeleteOriginal', logical(cfg.convert_delete_original), ...
    'ProgressFcn', @progress);
end

function restore_start(app, state)
try
    app.DAQSTARTButton.Enable = state;
catch
end
end

function delete_if_valid(h)
if isvalid(h)
    delete(h);
end
end

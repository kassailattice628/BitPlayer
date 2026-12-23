function imaq = write_trial_movie(imaq)
% Write the frames of this trial, kept in memory, to the movie file.
%
% Used when cfg.write_after_trial is true (camera_config.m): during the
% trial the frames are only collected in memory (LoggingMode 'memory',
% set by LoggingVideoSetting), and the compression (Motion JPEG) and
% writing run here, after the trial, so the Preview is not slowed down
% while the trial is recorded. Called from main_loop after the capture,
% outside the DAQ callback.
%
% Sets imaq.n_logged (frames written; used by save_frame_times) and
% clears imaq.logvid. 2026-12-16.

vid = imaq.vid;
logvid = imaq.logvid;
imaq.logvid = [];
imaq.n_logged = 0;

if isrunning(vid)
    stop(vid);   % e.g. the trial was stopped before all frames came
end

n = vid.FramesAvailable;
if n == 0
    warning('write_trial_movie:NoFrames', 'No frames for %s.', imaq.movie_fname);
    return
end

t0 = tic;
frames = getdata(vid, n);   % H x W x bands x n
open(logvid);
try
    writeVideo(logvid, frames);
catch ME
    close(logvid);
    rethrow(ME);
end
close(logvid);

imaq.n_logged = n;
if n < vid.FramesPerTrigger
    warning('write_trial_movie:Short', '%s: %d of %d frames.', ...
        imaq.movie_fname, n, vid.FramesPerTrigger);
end
fprintf('Movie is saved as: %s (%d frames, written in %.2f s)\n', ...
    imaq.movie_fname, n, toc(t0));

end

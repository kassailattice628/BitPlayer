function imaq = LoggingVideoSetting(imaq, n_in_loop)
% Whne CameraSave is ON
% Generate experiment fodler and movie file name with trial number.
% Movie format is set in camera_config.m (profile, quality).

if ~isfield(imaq, 'cfg')
    imaq.cfg = camera_config();
end
cfg = imaq.cfg;

% Save moive as AVI
movie_fname = fullfile(imaq.movie_trial_dir, ['trial_', num2str(n_in_loop, '%03u'), '.avi']);
imaq.movie_fname = movie_fname;

logvid = VideoWriter(movie_fname, cfg.profile);
%logvid = VideoWriter(movie_fname, 'MPEG-4');
%logvid = VideoWriter(movie_fname, 'Uncompressed AVI');

logvid.FrameRate = imaq.src.FrameRate; % nominal; true frame times come from the strobe
if strcmp(cfg.profile, "Motion JPEG AVI")
    logvid.Quality = cfg.quality;
end

if isfield(cfg, 'write_after_trial') && cfg.write_after_trial
    % keep the frames in memory; write_trial_movie (main_loop) writes them
    % after the trial, so the compression does not run during the trial
    imaq.vid.LoggingMode = 'memory';
    flushdata(imaq.vid);      % no frames left from earlier
    imaq.logvid = logvid;
else
    imaq.vid.LoggingMode = 'disk';
    imaq.vid.DiskLogger = logvid;
    imaq.logvid = [];
end
imaq.n_logged = [];  % frames written (set by write_trial_movie)
imaq.save_t0 = [];   % timer used by Saving.Movie (scanAvailableCallback_BP)

end

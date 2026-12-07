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

imaq.vid.DiskLogger = logvid;
imaq.save_t0 = [];   % timer used by Saving.Movie (scanAvailableCallback_BP)

end

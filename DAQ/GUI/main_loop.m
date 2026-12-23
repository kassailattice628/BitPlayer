function main_loop(app)
%
% Loop fucntion of BitPlayer_DAQ
% 
% Structure update 20230321
% previous version is main_loop_20230320
%

%% Initialize condition

app.recobj.n_in_loop = 1;

% Session information (mouse ID, strain, LED dial, lens, um/px, stimulus
% note): asked once per session (movie folder), saved in every
% trial_XXX_frames.mat and in recobj. Done before the DAQ starts so that
% the dialog does not hold up the DAQ callback.
try
    imaq_session_info(app);
catch ME
    warning('main_loop:SessionInfo', ...
        'Session information not recorded (%s). Recording continues.', ME.message);
end

% Movie folder of this session, converted to mp4 after DAQ STOP
% (convert_after_session). DAQ STOP turns SAVE CAM off, so it is noted here.
movieDirThisSession = '';
if app.CameraSave.Value && isfield(app.imaq, 'movie_trial_dir')
    movieDirThisSession = app.imaq.movie_trial_dir;
end

% Reset TTL
write(app.d_out, [0, 0, 0, 0])
app.d_in.ScansAvailableFcn = @(src, evt) scanAvailableCallback_BP(app, src, evt);
% Start Background recording >> See scanAvailableCallback_BP.m
% To detect RTS
start(app.d_in, 'continuous');
app.CurrentState = 'Aqcuisition.Buffering';
stateMonitor(app)

app.recobj.DAQt = [];

mfile = []; %matfile handle for per-trial (incremental) save

%% Loop start %%%%%%%%
while app.loopON

    % GUI Button check
    if ~app.loopON
        % Loop stop
        write(app.d_out, [0, 0, 0, 0])
        break
    end

    %%%----- Video setting
    if app.CameraSave.Value % When CameraSave is ON
        app.imaq = LoggingVideoSetting(app.imaq, app.recobj.n_in_loop);
    end

    %%%----- AO for TTL
    if app.TTLSwitch.Value % TTL is ON
        %flush(app.d_out_ao);
        preload(app.d_out_ao, 5*app.recobj.TTL.outputSignal) % 5V ouput
        start(app.d_out_ao);
    end


    %% Start Recording
    %Start DAQ, trigger PTB and other devices
    %(1) DAQ trigger, (2) FV trigger, (3) PTB triggers(CTS)a, (4) nothing

    if app.CameraSave.Value && ~isrunning(app.imaq.vid)
        start(app.imaq.vid) %Video rec ready
        fprintf("Start Loop & Video: #%d\n", app.recobj.n_in_loop);
    else
        fprintf("Start Loop: #%d\n", app.recobj.n_in_loop);
    end

    % Wait until PTB is ready (RTS high now), so that the trigger is
    % never sent while PTB is stopped or still presenting a stimulus.
    if ~app.StandAloneModeButton.Value
        t_wait = tic; n_msg = 0;
        while app.loopON && ~(isfield(app.c, 'RTS_now') && app.c.RTS_now)
            pause(0.05)
            if toc(t_wait) > 10 * (n_msg + 1)
                n_msg = n_msg + 1;
                fprintf('Waiting for PTB (RTS)... %d s\n', 10 * n_msg);
            end
        end
        if ~app.loopON
            % Stopped while waiting: disarm and leave the loop
            write(app.d_out, [0, 0, 0, 0])
            try
                if app.CameraSave.Value && isrunning(app.imaq.vid)
                    stop(app.imaq.vid)
                end
                if app.TTLSwitch.Value
                    stop(app.d_out_ao)
                end
            catch
            end
            break
        end
    end

    if app.recobj.n_in_loop == 1
        t = tic;
        %write(app.d_out, [1, 1, 1, 0]);
        FVtrig = 1;
    else
        % TTL for FV is not ON after the 1st loop.
        FVtrig = 0;
        %write(app.d_out, [1, 0, 1, 0]);
    end
    
    %Trigger
    write(app.d_out, [1, FVtrig, 1, 0]);
    fprintf('Trig #%d >>>> ', app.recobj.n_in_loop)
    app.recobj.DAQt = [app.recobj.DAQt; toc(t)];
    app.capturing = 1;


    % Wait for complete capture
    while app.capturing

        if strcmp(app.CurrentState, 'Loop.End') || ~app.loopON

            break

        end
        pause(0.1)
    end

    %% Movie kept in memory during the trial: write it now %%%%%
    % (cfg.write_after_trial; also the frames of a trial stopped midway)
    if app.CameraSave.Value && isfield(app.imaq, 'logvid') && ~isempty(app.imaq.logvid)
        try
            app.imaq = write_trial_movie(app.imaq);
        catch ME
            warning('main_loop:Movie', ...
                'Trial #%d: movie not written (%s).', ...
                app.recobj.n_in_loop, ME.message);
        end
    end

    %% Frame times of the movie, from the camera strobe (ai0) %%%%%
    if app.CameraSave.Value && strcmp(app.CurrentState, 'Loop.End')
        try
            save_frame_times(app);
        catch ME
            warning('main_loop:FrameTimes', ...
                'Trial #%d: frame times not saved (%s).', ...
                app.recobj.n_in_loop, ME.message);
        end
        if isfield(app.imaq, 'settings')
            app.recobj.camera = app.imaq.settings; % saved with recobj below
        end
    end

    %% Save this trial to disk immediately (per-trial save) %%%%%
    %  Runs only after analog capture AND (if CameraSave is ON) the
    %  per-trial video file are both finished, i.e. after 'Loop.End' is
    %  reached -- so this write never runs concurrently with, or delays,
    %  the ScansAvailableFcn callback or the IMAQ disk logger.
    %  Even if the DAQ/serial link or main_loop is aborted before the
    %  session finishes normally, trials saved up to this point are not
    %  lost.
    if app.saveON && strcmp(app.CurrentState, 'Loop.End')
        try
            is_new_file = isempty(mfile) || ...
                ~strcmp(mfile.Properties.Source, app.recobj.FileName);

            if is_new_file
                mfile = matfile(app.recobj.FileName, 'Writable', true);
            end

            [M, N] = size(app.CaptureData);
            T = numel(app.CaptureTimestamps);
            n = app.recobj.n_in_loop;

            if is_new_file
                % 新規ファイル作成時：trial#1の実データ + ダミー2枚目を同時書き込み
                % (末尾次元が1にならないようにして3次元を確定させる)
                mfile.SaveData(1:M, 1:N, 1:2) = cat(3, app.CaptureData, nan(M, N));
                mfile.SaveTimestamps(1:T, 1:2) = cat(2, app.CaptureTimestamps(:), nan(T, 1));
            else
                % 2回目以降：通常の添字代入（ダミーページがあれば上書きされる）
                mfile.SaveData(:, :, n) = app.CaptureData;
                mfile.SaveTimestamps(:, n) = app.CaptureTimestamps(:);
            end

            mfile.recobj = app.recobj;
            fprintf('Saved trial #%d to disk.\n', n);
        catch ME
            warning('main_loop:SaveFailed', ...
                'Trial #%d could not be saved to disk (%s). Will retry next trial.', ...
                n, ME.message);
        end
    end

    %% Finishing loop
    if app.StandAloneModeButton.Value
        disp('Wait for ITI')

        t_ITI = tic;
        t0 = toc(t_ITI);
        n_check = 1;
        while toc(t_ITI) < app.recobj.interval
            if ~app.loopON
                break
            else
                pause(0.1);
            end

          
            if toc(t_ITI) - t0 > 10
                disp(strcat(...
                    'Waiting ITI...', num2str(10*n_check), 's'));
                t0 = toc(t_ITI);
                n_check = n_check + 1;
            end
        end
    else
        % Wait for finishing visual stimuli: PTB sets RTS low during the
        % stimulus and high again after its ISI. Use the current level
        % (app.c.RTS_now), not app.RTS, which still sees the RTS of this
        % trial's start inside the live window.
        pause(0.2)
        while ~(isfield(app.c, 'RTS_now') && app.c.RTS_now)
            if ~app.loopON
                break
            end
            pause(0.05)
        end
    end

    
    app.CurrentState = 'Aqcuisition.Buffering';
    app.recobj.n_in_loop = app.recobj.n_in_loop + 1;

end %% Loop end %%%%%%%%



if app.saveON
    % SaveData/SaveTimestamps were already written to disk trial-by-trial
    % above; here we just finalize recobj (with the corrected n_in_loop)
    % in the same file.
    app.recobj.n_in_loop = app.recobj.n_in_loop - 1;
    recobj = app.recobj;

    disp('Saving MAT >>>')
    try
        if isempty(mfile) || ~strcmp(mfile.Properties.Source, app.recobj.FileName)
            mfile = matfile(app.recobj.FileName, 'Writable', true);
        end
        mfile.recobj = recobj;
        fprintf('Saved: %s\n', app.recobj.FileName);
    catch ME
        warning('main_loop:SaveFailed', ...
            'Final save failed (%s). Trials already written per-trial should still be on disk at: %s', ...
            ME.message, app.recobj.FileName);
    end

    app.SaveData = [];
    app.SaveTimestamps = [];

    %SAVE Button change
    app.DAQSTOPButton.Enable = "off";
    app.DAQSTARTButton.Enable = "on";
    app.SAVEONButton.Enable = "on";
    app.SAVEOFFButton.Enable = "off";

    

    %flush memory
    stop(app.d_in);
    flush(app.d_in);
    
    %Rest state
    app.CurrentState = 'DAQstop';
    app.CaptureData = [];
    app.CaptureTimestamps = [];
    stateMonitor(app)
end

clear mfile %release the file handle

% Convert this session's movies to mp4 (camera_config: convert_after_session).
% Runs after the last save; DAQ START is disabled while it runs.
if ~isempty(movieDirThisSession)
    try
        convert_after_session(app, movieDirThisSession);
    catch ME
        warning('main_loop:Convert', ...
            'Movie conversion not done (%s). Run convert_session_movies(''%s'') later.', ...
            ME.message, movieDirThisSession);
    end
end

end
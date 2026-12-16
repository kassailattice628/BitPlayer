function MainLoop(app)
%
% Main loop function, start after pushing Start PTB button.
% Wait TTL from DAQ when StartPTB button is on.
%
% CTS monitor TTL signal from DAQ. Whne the TTL is 0 (from 1) ,
% "trig" becaome "true", then visual stimulus sequence starts.
%
% RTS should be "true <- false", before the first loop starts.
% to start the DAQ loop.
% During visual stimuli, RTS is "true" (ON).
% While the RTS is false, DAQ wait to start the next loop.
%
% For PTB test
% Use "StandAlonMode" button.
% Whne it turns ON, TTL from DAQ does not need to start PTB loop.
%
%%%%%%%%%%

gui = app.PTBSTARTButton;

%Save data
ParamsSave = {};
sobj_last = [];         % sobj of the last trial (what the file must hold)
save_pending = false;   % true when the last per-trial save failed
saved_any = false;      % at least one per-trial save succeeded

n_blankloop = 1;%%% need to change %%%
n_in_loop = 1;

n_off = 1;

%%%%%%%%%% %%%%%%%%%% %%%%%%%%%% %%%%%%%%%%
while 1

    %% Read state of the trigger from DAQ
    if app.StandAloneModeButton.Value
        %stand alone mode (test)
        CTSstate = 1;
    else
        %CTSstate is trigger info from DAQ
        %High => 1
        %Low => 0
        CTSstate = getpinstatus(app.SerPort).ClearToSend;
    end

    %% Check state of the start button
    if ~app.loopON
        disp('Loop Stop')
        break;
    end

    %% Evaluate CTS state
    if CTSstate
        disp('Trigger ON')
        ChangeGUI_StartPTB(gui, 'start');
        app.TTLfromDAQLamp.Color = [1,1,0];
        disp(['Trial# : ', num2str(n_in_loop)]);


        %false: "Presenting a stimulus"
        setRTS(app.SerPort, false);
        pause(0.01) %for GUI update

        %%%%% Visual Stim ON %%%%%
        VisStimON(app, n_in_loop, n_blankloop);

        %get stim parameters
        if n_blankloop > app.Blankloop.Value
            blank = false;
        else
            blank = true;
        end
        ParamsSave{1, n_in_loop} = Get_ParamsSave(app.sobj, blank); %#ok<AGROW>

        t_end = tic;   % ISI is counted from here (the save is part of it)

        %%%%% Save this trial to disk immediately (per-trial save) %%%%%
        %  Even if the DAQ/serial link or MainLoop is aborted before the
        %  session finishes normally, trials saved up to this point are
        %  not lost.
        sobj_last = app.sobj;
        if app.SAVEONButton.Value
            try
                save_ptb_file(sobj_last.FileName, sobj_last, ParamsSave);
                save_pending = false;
                saved_any = true;
            catch ME
                save_pending = true;
                warning('MainLoop:SaveFailed', ...
                    'Trial #%d could not be saved to disk (%s). Will retry next trial.', ...
                    n_in_loop, ME.message);
            end
        end

        %%%%% ISI (minus the time the save took)
        pause(max(0, app.ISI.Value - toc(t_end)))
        % Ready to start DAQ -- but only if STOP was not pressed during
        % this trial (PTBSTOPButton sets RTS false; setting it true here
        % again would let the DAQ keep running without stimuli).
        if app.loopON
            setRTS(app.SerPort, true)
        end
        %%%%%%%%%%%%%%%%%%%%%%%%%%

        n_in_loop = n_in_loop + 1;
        n_blankloop = n_blankloop + 1;
        n_off = 1;
    else
        %% RTS monitor (~1k Hz)
        if n_off == 1
            disp ('PTB: Loop start >>>>>')
            % Wating trigger
            app.TTLfromDAQLamp.Color = [0,0,0];
            %disp('Wating Trigger');
            ChangeGUI_StartPTB(gui, 'wait');
        elseif n_off == 2
            disp('Waiting for Trigger (CTS)')
        elseif n_off == 1000
            n_off = 1;
        end
        n_off = n_off + 1;
        pause(0.001)


    end

end

%%%%%%%%%% Out of Loop %%%%%%%%%%
% Not ready: the DAQ waits until the PTB loop is started again
if ~app.StandAloneModeButton.Value
    try
        setRTS(app.SerPort, false);
    catch
    end
end

%% When SAVE is ON
% Every trial is already on disk (per-trial save above), with the sobj of
% that trial. Write again only if the last per-trial save failed, and with
% the sobj of the last trial: app.sobj may have been changed in the GUI
% after the last trial, and a session without trials writes no file
% (2026-12-16; before, the file was always written again here with
% app.sobj).
if app.SAVEONButton.Value
    if save_pending && ~isempty(sobj_last)
        disp('Saving again (the last per-trial save had failed) ...')
        try
            save_ptb_file(sobj_last.FileName, sobj_last, ParamsSave);
            fprintf('Done. \n Save as: %s\n', sobj_last.FileName)
        catch ME
            warning('MainLoop:SaveFailed', ...
                'Final save failed (%s). Trials written before the failure are in: %s', ...
                ME.message, sobj_last.FileName);
        end
    elseif saved_any
        fprintf('Saved: %s (%d trials)\n', sobj_last.FileName, n_in_loop - 1);
    elseif isempty(sobj_last)
        disp('No trial was run: nothing saved.')
    end

    %SAVE Button
    app.SAVEONButton.Enable = "on";
    app.SAVEONButton.Value = false;

    app.SAVEOFFButton.Enable = "off";
end

end

%%%%%%%%%%
function save_ptb_file(fname, sobj, ParamsSave) %#ok<INUSD>
% Write sobj and ParamsSave to fname (a normal -v7 .mat, read with load).
%
% 2026-12-16: was matfile (-v7.3) with the whole ParamsSave assigned again
% after every trial; an HDF5 file need not reuse the space of a replaced
% variable, so the file and the write time can grow with the trial count.
% Now the whole file is written each trial (small: a few numbers and names
% per trial), first to a temporary file that is then renamed, so the
% .mat on disk is always a complete file, also if MATLAB stops during the
% write. The temporary name does not end in .mat, so UpdateSaveFileName
% does not count it.
tmp = [fname, '.saving'];
save(tmp, 'sobj', 'ParamsSave', '-v7', '-mat');
movefile(tmp, fname, 'f');
end

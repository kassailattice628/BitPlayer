function OpenPTBWindow(app)

% Close PTB (BitPlayer_ptb.mlapp) deletes the serial port as well
% (app.SerPort = []), so after Close -> Open PTB the next PTB START
% stopped at setRTS. Open it again here in that case (2026-12-16). At
% start-up sobj has no wPtr yet and the app makes the port itself.
reopenPort = isfield(app.sobj, 'wPtr') && isempty(app.SerPort);

sobj = app.sobj;

[sobj.wPtr, sobj.RECT] = PsychImaging('OpenWindow', 1, sobj.bgcol);

Screen('BlendFunction', sobj.wPtr, GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA);

[sobj.ScrCenterX, sobj.ScrCenterY] = RectCenter(sobj.RECT);

sobj.MonitorInterval = Screen('GetFlipInterval', sobj.wPtr);


%% Load GammaTable 260618
gammaTableFile = 'my_monitor_gamma_table.mat';
if exist(gammaTableFile, 'file')
    load(gammaTableFile, 'gammaTable');
    Screen('LoadNormalizedGammaTable', sobj.wPtr, gammaTable);
    disp('---Applying corrected Gamma table 20260618---');
else
    sca;
    error('Gamma Table File (%s) NOT FOUND!!!', gammaTableFile);
end


app.sobj = sobj;

if reopenPort
    % same port and settings as startupFcn of BitPlayer_ptb.mlapp
    app.SerPort = serialport('/dev/ttyUSB0', 9600);
    setRTS(app.SerPort, false)   % false: not ready (DAQ waits)
    disp('Serial port opened again (/dev/ttyUSB0).')
end

end

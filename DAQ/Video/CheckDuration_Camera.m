function CheckDuration_Camera(app)

rect = app.recobj.rect;

if app.VideoCaptureTime.Value + app.VideoCaptureDelay.Value > rect
    errordlg('Camera capture duration is longer than the DAQ recording time!')
    
    %Reset capture time
    app.VideoCaptureTime.Value = 1000;
    app.VideoCaptureDelay.Value = 0;
end

% The camera burst runs ~2 frames (~10 ms) longer than the movie
% (2 extra exposures after the trigger, see camera_config.m). Keep the
% DAQ recording a little longer so every frame has a strobe time.
if app.VideoCaptureTime.Value + app.VideoCaptureDelay.Value > rect - 20
    warning('BitPlayer:StrobeMargin', ...
        ['Movie (%d ms) ends within 20 ms of the DAQ recording (%d ms): ', ...
        'the last frame(s) may have no strobe time.'], ...
        round(app.VideoCaptureTime.Value + app.VideoCaptureDelay.Value), round(rect));
end

app.imaq.duration_ms = app.VideoCaptureTime.Value;
app.imaq.delay_ms = app.VideoCaptureDelay.Value;

end
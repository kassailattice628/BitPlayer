function Set_eye_mode_GUI(app, isCam)
% Turn the iRec / saccade controls off in camera mode, on otherwise.
% Nothing is deleted: loading an iRec file turns them on again.

st = 'on';
if isCam
    st = 'off';
end
h = {app.Threshold_saccade_low, app.SaccadethresholdlowpixsecLabel, ...
     app.Threshold_saccade_high, app.SaccadethresholdhighpixsecLabel, ...
     app.Get_this_event, app.Clear_this_event, app.Clear_all_saccade, ...
     app.Plot_all_saccade, app.Detected_saccade};
for i = 1:numel(h)
    h{i}.Enable = st;
end
% Plot_saccade has no function yet; it stays off.

if isCam
    app.Detected_saccade.Value = '';
    app.Update_all_saccade.Text = 'Update all trials';
else
    app.Update_all_saccade.Text = 'Update all event';
    % Original titles of the iRec layout
    title(app.UIAxes_1, 'Eye Center -- Horizontal')
    ylabel(app.UIAxes_1, 'Temp <---> Nasal')
    title(app.UIAxes_2, 'Eye Center -- Vertical')
    ylabel(app.UIAxes_2, 'Up <---> Down')
    title(app.UIAxes_3, 'Eye -- Velocity')
    ylabel(app.UIAxes_3, 'Pixel / sec')
end
end

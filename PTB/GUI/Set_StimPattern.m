function Set_StimPattern(app)

ResetAll(app);

value = app.PatternDropDown.Value;
app.sobj.Stim_valiation_type = 'Fixed';
switch value
    case {'Uni','Black & White'}
        
        if strcmp(app.PositionOrderDropDown.Value, 'Concentric')
            app.Distance.Enable = 'on';
            app.Divide.Enable = 'on';
            app.ConcentricDirection.Enable = 'on';
            app.ConcentricDirection_Label.Enable = 'on';
        end
        
    case 'Fine Mapping'
        app.GetFinePos.Enable = 'on';
        app.Distance.Enable = 'on';
        app.Divide.Enable = 'on';

    case 'Fine Mapping Free'
        app.GetFinePos.Enable= 'off';
        app.Distance.Enable = 'on';
        app.Divide.Enable = 'off';
        app.sobj.Stim_valiation_type = 'Free';
        % k=1・層別+距離制約つき配置(generate_singledot_free_trials.m)を
        % 既定で有効にする(MultiDot(同時多点提示)はRFの形の精度が出ない
        % ことが判明したため、2026-09-14にこちらを既定へ変更)。従来の
        % 単純一様ランダム配置に戻したい場合はPTB START前に
        % disable_singledot_free()を呼ぶ。MultiDotを使いたい場合は
        % enable_multidot()を呼べば、そちらが優先される(VisStimON.m参照)。
        app.sobj.UseSingleDotFree = true;
        app.sobj.UseMultiDot = false;

    case 'Size Random'
        app.Size.Enable = 'off';
        
    case 'Moving Bar'
        app.ShapeDropDown.Enable = 'off';
        app.PositionOrderDropDown.Enable = 'off';
        app.Direction.Enable = 'on';
        app.Direction_Label.Enable = 'on';
        app.MoveSpd.Enable = 'on';
        app.MoveSpd_Label.Enable = 'on';
        app.DurationMoveStim_Label.Enable = 'on';

        app.sobj.MoveSpd = str2double(app.MoveSpd.Value);
        app.sobj.MoveSpd_i = find(strcmp(app.MoveSpd.Items, app.MoveSpd.Value));
        Check_Stim_Duration(app);
        
    case 'Moving Spot'
        app.Direction.Enable = 'on';
        app.Direction_Label.Enable = 'on';
        app.MoveSpd.Enable = 'on';
        app.MoveSpd_Label.Enable = 'on';

        app.Distance.Enable = 'on';
        app.DurationMoveStim_Label.Enable = 'on';

    case 'Static Bar'
        app.ShapeDropDown.Enable = 'off';
        app.BarOrientation.Enable = 'on';
        app.BarOrientation_Label.Enable = 'on';

    case 'Mosaic'
        app.DotDensity.Enable = 'on';
        app.DotDensity_Label.Enable = 'on';
%{
    case 'Decode SC_v1'
        app.Size.Enable = 'off';
        app.Distance.Enable = 'on';
        app.Distance.Value = 60;%60 deg as default
        app.sobj.Distance = app.Distance.Value;
        app.Divide.Enable = 'on';
        app.Divide.Value = 32; %or 16?
        app.sobj.Div_grid = app.Divide.Value;

        Check_StimeArea_Distance(app);
        Set_RandChecker(app);

    case 'Decode test_v1'
        app.Size.Enable = 'off';
        app.Distance.Enable = 'on';
        app.Distance.Value = 60;%60 deg as default
        app.sobj.Distance = app.Distance.Value;
        app.Divide.Enable = 'on';
        app.Divide.Value = 32; %or 16?
        app.sobj.Div_grid = app.Divide.Value;
        
        Check_StimeArea_Distance(app);
        %Set_RandChecker(app);
        Load_test_images(app);

    case 'Decode SC_v2'
        app.Size.Enable = 'on';
        app.Distance.Enable = 'on';
        app.Distance.Value = 40;
        app.sobj.Distance = app.Distance.Value;
        app.Divide.Enable = 'on';
        app.Divide.Value = 32; %or 16?
        app.sobj.Div_grid = app.Divide.Value;

        app.DurationMoveStim_Label.Enable = 'on';
        app.sobj.MoveSpd = str2double(app.MoveSpd.Value);
        app.sobj.MoveSpd_i = find(strcmp(app.MoveSpd.Items, app.MoveSpd.Value));
        Check_Stim_Duration(app);


        app.Direction.Value = app.Direction.Items(9);

        app.Direction.Enable = 'on';
        app.Direction_Label.Enable = 'on';
        app.MoveSpd.Enable = 'on';
        app.MoveSpd_Label.Enable = 'on';
        app.DurationMoveStim_Label.Enable = 'on';

        app.CheckerboardButton.Enable = 'on';

        Check_StimeArea_Distance(app);
        Set_RandChecker(app); %update 20240313

    case 'Decode test_v2'
        app.Size.Enable = 'on';
        app.Distance.Enable = 'on';
        app.Distance.Value = 40;
        app.sobj.Distance = app.Distance.Value;
        app.Divide.Enable = 'on';
        app.Divide.Value = 32; %or 16?
        app.sobj.Div_grid = app.Divide.Value;

        app.DurationMoveStim_Label.Enable = 'on';
        app.sobj.MoveSpd = str2double(app.MoveSpd.Value);
        app.sobj.MoveSpd_i = find(strcmp(app.MoveSpd.Items, app.MoveSpd.Value));
        Check_Stim_Duration(app);

        app.Direction.Value = app.Direction.Items(9);
        app.Direction.Enable = 'on';
        app.Direction_Label.Enable = 'on';
        app.MoveSpd.Enable = 'on';
        app.MoveSpd_Label.Enable = 'on';
        app.DurationMoveStim_Label.Enable = 'on';


        Check_StimeArea_Distance(app);
        Load_test_images(app);
        %}
    case 'Decode SC' %20240918
        SetChecker(app);
        
        app.CheckerboardButton.Enable = 'on';

        Check_StimeArea_Distance(app);
        Set_RandChecker(app); %update 20240313

    case 'Decode test' %20240918
        SetChecker(app);
        
        Check_StimeArea_Distance(app);
        Load_test_images(app);

    case {'ImageNet train', 'ImageNet test'}
        app.Size.Enable = 'on'; %width of moving bar
        app.Distance.Enable = 'on'; %image size
        app.Distance.Value = 50;
        app.sobj.Distance = app.Distance.Value;

        app.DurationMoveStim_Label.Enable = 'on';
        app.sobj.MoveSpd = str2double(app.MoveSpd.Value);
        app.sobj.MoveSpd_i = find(strcmp(app.MoveSpd.Items, app.MoveSpd.Value));
        Check_Stim_Duration(app);

        app.Direction.Value = app.Direction.Items(9);
        app.Direction.Enable = 'on';
        app.Direction_Label.Enable = 'on';
        app.MoveSpd.Enable = 'on';
        app.MoveSpd_Label.Enable = 'on';
        app.DurationMoveStim_Label.Enable = 'on';


        app.FlashButton.Visible = 'on';
        app.FlashButton.Enable = 'on';


        Check_StimeArea_Distance(app);
        %Select Image containing folder
        app.sobj = Load_ImageNet(app.sobj, value);

    case 'ImageNet NoiseCorr'
        app.Size.Enable = 'off';
        app.Distance.Enable = 'on';
        app.Distance.Value = 50;
        app.sobj.Distance = app.Distance.Value;

        app.DurationMoveStim_Label.Enable = 'off';
        app.sobj.MoveSpd = str2double(app.MoveSpd.Value);
        app.sobj.MoveSpd_i = find(strcmp(app.MoveSpd.Items, app.MoveSpd.Value));
        Check_Stim_Duration(app);

        app.Direction.Value = app.Direction.Items(9);
        app.Direction.Enable = 'off';
        app.Direction_Label.Enable = 'off';
        app.MoveSpd.Enable = 'off';
        app.MoveSpd_Label.Enable = 'off';
        app.DurationMoveStim_Label.Enable = 'on';


        app.FlashButton.Visible = 'on';
        app.FlashButton.Enable = 'on';


        Check_StimeArea_Distance(app);
        %Select Image containing folder
        app.sobj = Load_ImageNet(app.sobj, value);

    case {'Sinusoidal', 'Shifting Grating', 'Gabor'}
        app.SpatialFreq.Enable = 'on';
        app.SpatialFreq_Label.Enable = 'on';
        app.TemporalFreq.Enable = 'on';
        app.TemporalFreq_Label.Enable = 'on';
        app.Direction.Enable = 'on';
        app.Direction_Label.Enable = 'on';
        
    case {'Looming'}
        app.LoomingMax.Enable = 'on';
        app.LoomingMax_Label.Enable = 'on';
        app.LoomingSpd.Enable = 'on';
        app.LoomingSpd_Label.Enable = 'on';
        app.PositionOrderDropDown.Value = 'Fix Repeat';
        
    case 'Mouse Cursor'
        app.Size.Enable = 'off';
        app.MonitorDiv.Enable = 'off';
        app.FixedPos.Enable = 'off';

    case 'Random Dot Motion'
        app.Direction.Enable = 'on';
        app.Direction_Label.Enable = 'on';
        app.MoveSpd.Enable = 'on';
        app.MoveSpd_Label.Enable = 'on';
        app.Coherence.Enable = 'on';
        app.Coherence_Mode.Enable = 'on';
        app.Distance.Enable = 'on';
        app.Size.Enable = 'off';
        app.Size_Label.Enable = 'off';

        app.Direction.Items =...
            {'0 vs 180', '90 vs 270',...
            '0', '45', '90', '135', '180', '225', '270', '315',...
            'Rand12'};
        app.Direction.Value = app.Direction.Items(1);

        app.MoveSpd.Items = {'1', '3', '5', '10'};
        app.MoveSpd.Value = app.MoveSpd.Items(3);
        app.sobj.MoveSpd = str2double(app.MoveSpd.Value);
        app.sobj.MoveSpd_i = find(strcmp(app.MoveSpd.Items, app.MoveSpd.Value));

    case 'Search V1_Coarse'
        % Yoshida & Ohki 2019 NatCommun
        app.Direction.Enable = 'on';
        app.Direction_Label.Enable = 'on';
        app.SpatialFreq.Enable = 'on';
        app.SpatialFreq_Label.Enable = 'on';
        app.SpatialFreq.Value = app.SpatialFreq.Items(3); %0.04 cpd
        app.TemporalFreq.Enable = 'on';
        app.TemporalFreq_Label.Enable = 'on';
        app.TemporalFreq.Value = app.TemporalFreq.Items(3); %2Hz
        Sync_freq_to_sobj(app);
        app.Direction.Enable = 'on';
        app.Direction_Label.Enable = 'on';
        SizeChange(app, 40); %40deg (also sets sobj)


        app.MonitorDiv.Value = 4;
        app.sobj.DivNum = app.MonitorDiv.Value;
        app.MonitorDiv_Label.Text =...
            [num2str(app.MonitorDiv.Value), 'x',...
            num2str(app.MonitorDiv.Value), ' Matrix'];
        app.FixedPos_Label.Text = ['in ', num2str(app.MonitorDiv.Value),...
            'x', num2str(app.MonitorDiv.Value), ' Matrix'];

        app.Direction.Items = {'Rand12'};
        app.Direction.Value = app.Direction.Items(1);

        app.FixedPos.Value = 1;
        app.sobj.FixPos = app.FixedPos.Value;
        app.FixedPos_Label.Text = ['in ', num2str(app.sobj.DivNum),...
            'x', num2str(app.sobj.DivNum), ' Matrix'];

        app.ShapeDropDown.Value = 'Square';
        app.sobj.Shape = 'FillRect';


    case 'Search V1_Fine'
        % Yoshida & Ohki 2019 NatCommun
        app.Direction.Enable = 'on';
        app.Direction_Label.Enable = 'on';
        app.SpatialFreq.Enable = 'on';
        app.SpatialFreq_Label.Enable = 'on';
        app.SpatialFreq.Value = app.SpatialFreq.Items(3); %0.04 cpd
        app.TemporalFreq.Enable = 'on';
        app.TemporalFreq_Label.Enable = 'on';
        app.TemporalFreq.Value = app.TemporalFreq.Items(3); %2Hz
        Sync_freq_to_sobj(app);
        app.Direction.Enable = 'on';
        app.Direction_Label.Enable = 'on';
        
        app.Direction.Items = {'Rand12'};
        app.Direction.Value = app.Direction.Items(1);

        app.GetFinePos.Enable = 'on';
        app.Distance.Enable = 'on';
        
        app.MonitorDiv.Value = 4;
        app.sobj.DivNum = app.MonitorDiv.Value;
        app.MonitorDiv_Label.Text =...
            [num2str(app.MonitorDiv.Value), 'x',...
            num2str(app.MonitorDiv.Value), ' Matrix'];
        app.FixedPos_Label.Text = ['in ', num2str(app.MonitorDiv.Value),...
            'x', num2str(app.MonitorDiv.Value), ' Matrix'];

        app.Distance.Value = 40;
        app.sobj.Distance = app.Distance.Value;

        app.Divide.Enable = 'on';
        app.Divide.Value = 4;
        app.sobj.Div_grid = app.Divide.Value;

        SizeChange(app, 20); %20deg (also sets sobj)

        app.ShapeDropDown.Value = 'Square';
        app.sobj.Shape = 'FillRect';

    case 'Image Presentation'
        % reffered from Yoshida & Ohki 2019 NatCommun
        app.NumImages.Enable = 'off';

        app.Delay.Enable = 'off';
        
        app.ISI.Value = 4;
        app.sobj.ISI_sec = app.ISI.Value;

        SizeChange(app, 20); %20deg (also sets sobj)

        app.ShapeDropDown.Value = 'Square';
        app.sobj.Shape = 'FillRect';

end
end

%% %%%%
function ResetAll(app)
%
% All off other than Size, MonitorDiv, Fixed Pos
%
app.NumImages.Enable = 'on';
app.Duration.Enable = 'on';
app.Delay.Enable = 'on';
app.ISI.Enable = 'on';

app.DurationMoveStim_Label.Enable = 'off';

app.PositionOrderDropDown.Enable = 'on';
% Fine Mapping Free等、一部パターンはItemsを{'Random'}等に絞り込むが、
% 元に戻す処理が無かったため、そこから別パターン(ImageNet train等、
% Value='Fix Repeat'をセットする)に切り替えると「'Value' must be an
% element defined in the 'Items' property」でクラッシュしていた
% (2026-09-10発見。パターン固有の絞り込みより前に、常にフルリストへ
% 戻しておく)。
% 'Concentric' removed (not implemented, see gui_ini.m), 2026-12-16.
app.PositionOrderDropDown.Items = {'Random Matrix', 'Ordered Matrix', 'Fix Repeat'};
app.ShapeDropDown.Enable = 'on';

app.Size.Enable = 'on';
app.Size_Label.Enable = 'on';
app.MonitorDiv.Enable = 'on';
app.FixedPos.Enable = 'on';

app.Distance.Enable = 'off';
app.Divide.Enable = 'off';
app.Divide.Visible = 'on';
app.DivideLabel.Visible = 'on';
app.CheckerDivLabel.Visible ='off';
app.CheckerDivDropDown.Enable = 'off';
app.CheckerDivDropDown.Visible = 'off';
%app.FlashButton.Visible = 'off';
app.FlashButton.Enable = 'off';

app.DotDensity.Enable = 'off';
app.DotDensity_Label.Enable = 'off';

app.NumImages.Enable = 'off';

app.LoomingMax.Enable = 'off';
app.LoomingMax_Label.Enable = 'off';
app.LoomingSpd.Enable = 'off';
app.LoomingSpd_Label.Enable = 'off';

app.SpatialFreq.Enable = 'off';
app.SpatialFreq_Label.Enable = 'off';
app.TemporalFreq.Enable = 'off';
app.TemporalFreq_Label.Enable = 'off';

app.BarOrientation.Enable = 'off';
app.BarOrientation_Label.Enable = 'off';

app.Direction.Enable = 'off';
app.Direction_Label.Enable = 'off';
app.MoveSpd.Enable = 'off';
app.MoveSpd_Label.Enable = 'off';

app.ConcentricDirection.Enable = 'off';
app.ConcentricDirection_Label.Enable = 'off';

app.GetFinePos.Enable = 'off';

app.Coherence.Enable = 'off';
app.Coherence_Mode.Enable = 'off';

app.Direction.Items =...
    {'0', '45', '90', '135', '180', '225', '270', '315',...
    'Rand8', 'Ord12', 'Rand12', 'Rand16',...
    'Free', 'Ord12+jump', 'Ord16+jump', '0 vs 90'};

app.Direction.Value = app.Direction.Items(11);

app.MoveSpd.Items = {'5', '10', '20', '40'};
app.MoveSpd.Value = app.MoveSpd.Items(2);
% keep sobj equal to the GUI (setting .Value from code runs no callback;
% 2026-12-16: e.g. Moving Spot showed 10 deg/s but used the old speed)
app.sobj.MoveSpd = str2double(app.MoveSpd.Value);
app.sobj.MoveSpd_i = find(strcmp(app.MoveSpd.Items, app.MoveSpd.Value));

app.ShapeDropDown.Value = 'Circle';
app.sobj.Shape = 'FillOval';

app.CheckerboardButton.Enable = 'off';
end

%%
function Sync_freq_to_sobj(app)
% GUI values set from code -> sobj (no callback runs), 2026-12-16
app.sobj.SpatialFreq = str2double(app.SpatialFreq.Value);
app.sobj.SpatialFreq_i = find(strcmp(app.SpatialFreq.Items, app.SpatialFreq.Value));
app.sobj.TemporalFreq = str2double(app.TemporalFreq.Value);
app.sobj.TemporalFreq_i = find(strcmp(app.TemporalFreq.Items, app.TemporalFreq.Value));
end

%%
function SetChecker(app)

app.Size.Enable = 'on';
app.Size.Value = 3; %for moving bar
SizeChange(app, app.Size.Value);

app.Size.Enable = 'on';
app.Distance.Enable = 'on';
app.Distance.Value = 40;
app.sobj.Distance = app.Distance.Value;

app.Divide.Enable = 'off';
app.Divide.Visible = 'off';
app.DivideLabel.Visible = 'off';

app.CheckerDivLabel.Visible ='on';
app.CheckerDivDropDown.Visible = 'on';
app.CheckerDivDropDown.Enable = 'on';
app.CheckerDivDropDown.Items = {'5', '8', '16', '32'};
app.CheckerDivDropDown.Value =  app.CheckerDivDropDown.Items(1);
app.sobj.Div_grid = str2double(app.CheckerDivDropDown.Value);
%app.FlashButton.Visible = 'on';
app.FlashButton.Enable = 'on';


app.DurationMoveStim_Label.Enable = 'on';
app.sobj.MoveSpd = str2double(app.MoveSpd.Value);
app.sobj.MoveSpd_i = find(strcmp(app.MoveSpd.Items, app.MoveSpd.Value));
Check_Stim_Duration(app);

app.Direction.Value = app.Direction.Items(9);
app.Direction.Enable = 'on';
app.Direction_Label.Enable = 'on';
app.MoveSpd.Enable = 'on';
app.MoveSpd_Label.Enable = 'on';
app.DurationMoveStim_Label.Enable = 'on';
end

function gui_ini(app)
%
%
% initialize GUI info using sobj_ini
%
%

%%
% ------------------
% Set DropDown list
% ------------------
app.PatternDropDown.Items =...
    {'Uni', 'Fine Mapping', 'Fine Mapping Free',...
    'Size Random', 'Looming',...
    'Sinusoidal', 'Shifting Grating', 'Gabor',...
    'Random Dot Motion',...
    'Moving Bar', 'Static Bar',...
    'Moving Spot',... %'Moving Spot Bezier'
    'Image Presentation',...
    'Decode SC', 'Decode test',...
    'ImageNet train', 'ImageNet test',...
    'ImageNet NoiseCorr',...
%   'Decode SC_v', 'Decode test_v2',...
%   'Search V1_Coarse', 'Search V1_Fine'};
%   '2 points', 'Black & White', 'Mouse Cursor'
    };

% 'Concentric' is not offered: it was never implemented in
% Set_StimPos_Spot (no stimulus position -> error), 2026-12-16.
app.PositionOrderDropDown.Items =...
    {'Random Matrix', 'Ordered Matrix', 'Fix Repeat'};

app.ShapeDropDown.Items =...
    {'Circle', 'Square'};

app.CheckerDivDropDown.Items = {'5', '8', '16', '32'};

app.Direction.Items =...
    {'0', '45', '90', '135', '180', '225', '270', '315',...
    'Ord12', 'Rand12', 'Rand16', 'Free', 'Ord12+jump', 'Ord16+jump'};

app.BarOrientation.Items =...
    {'0','30','60','90', '-30', '-60',...
    'Ord6', 'Rand6', 'Rand12'};

app.MoveSpd.Items = {'5', '10', '20', '40'};

app.TemporalFreq.Items = {'0.5', '1', '2', '4', '8'};

app.SpatialFreq.Items = {'0.01', '0.02','0.04','0.08','0.16','0.32'};

app.LoomingSpd.Items = {'5','10','20','40','80'};

app.ConcentricDirection.Items =...
    {'0', '45', '90', '135', '180', '225', '270', '315',...
    'Ord8', 'Rand8', 'Ord12', 'Rand12', 'Rand16'};

app.Coherence.Items = ...
    {'Random', '10%', '20%', '30%', '60%', '80%', '98%'};
    %{'Random', '1%', '3%', '5%', '10%', '30%', '50%', '70%'};


%%
% --------------------
% Set values
% --------------------
app.PatternDropDown.Value = 'Uni';
app.PositionOrderDropDown.Value = 'Random Matrix';
app.ShapeDropDown.Value = 'Circle';

%
app.Duration.Value = round(app.sobj.Duration_sec);
app.Duration_Label.Text =...
    ['sec = ', num2str(round(app.Duration.Value / app.sobj.MonitorInterval)), ' flips'];

app.Delay.Value = app.sobj.Delay_sec;
app.Delay_Label.Text =...
    ['sec = ', num2str(round(app.Delay.Value / app.sobj.MonitorInterval)), ' flips'];

app.ISI.Value = app.sobj.ISI_sec;

app.Blankloop.Value = app.sobj.Blankloop_times;
app.BlankloopLabel.Text = ...
    ['loops, ', num2str((app.Duration.Value + app.ISI.Value)*app.Blankloop.Value), ' sec'];

% Size, Position
app.Size.Value = 1;
app.MonitorDiv.Value = app.sobj.DivNum;
app.MonitorDiv_Label.Text = [num2str(app.sobj.DivNum), ' x ', num2str(app.sobj.DivNum), ' Matrix'];

app.FixedPos.Value = app.sobj.FixPos;
app.FixedPos_Label.Text = ['in ', num2str(app.sobj.DivNum), ' x ', num2str(app.sobj.DivNum), ' Matrix'];

% Direction, Orientation, Speed
app.Direction.Value = app.Direction.Items(1);

app.MoveSpd.Value = app.MoveSpd.Items(2);

app.TemporalFreq.Value = app.TemporalFreq.Items(3);
app.SpatialFreq.Value = app.SpatialFreq.Items{app.sobj.SpatialFreq_i}; % 0.08 cpd
% (2026-12-16: was Items(1) = 0.01 while the stimulus used 0.08)

app.BarOrientation.Value = app.BarOrientation.Items(1);

app.LoomingSpd.Value = app.LoomingSpd.Items(1);
app.LoomingMax.Value = app.sobj.LoomingMaxSize;
%app.NumImages.Value = app.sobj.ImageNum;
app.DotDensity.Value = app.sobj.DotDensity * 100;

app.Coherence.Value = app.Coherence.Items(1);

app.ConcentricDirection.Value = app.ConcentricDirection.Items(1);

% Setting .Value from code does not run the ValueChanged callbacks, so
% copy the values shown in the GUI into sobj here (2026-12-16), so that
% the stimulus always uses what the GUI shows.
Sync_dropdowns_to_sobj(app);
end

function Sync_dropdowns_to_sobj(app)
app.sobj.MoveSpd = str2double(app.MoveSpd.Value);
app.sobj.MoveSpd_i = find(strcmp(app.MoveSpd.Items, app.MoveSpd.Value));
app.sobj.TemporalFreq = str2double(app.TemporalFreq.Value);
app.sobj.TemporalFreq_i = find(strcmp(app.TemporalFreq.Items, app.TemporalFreq.Value));
app.sobj.SpatialFreq = str2double(app.SpatialFreq.Value);
app.sobj.SpatialFreq_i = find(strcmp(app.SpatialFreq.Items, app.SpatialFreq.Value));
app.sobj.LoomingSpd = str2double(app.LoomingSpd.Value);
app.sobj.LoomingSpd_i = find(strcmp(app.LoomingSpd.Items, app.LoomingSpd.Value));
end
function Show_Stimspecific_params(s, p, gui1, gui2)
%
% Show stimulus specific parameters in GUI
% s:    app.sobj
% p:    app.ParamsSave{n}
% gui1: app.Params1(.text)
% gui2: app.Params2(.text)

if ~p.stim1.Blank

    % Settings of THIS trial when the file has them (PTB from 2026-12-23);
    % otherwise those of sobj (last trial of the file)
    s = trial_settings(s, p.stim1);
    % Before 2026-12-16 (no sobj.RandSeed): Moving Spot / Random Dot
    % Motion 90 deg = downward (Moving Bar: upward)
    if ~isfield(s, 'RandSeed')
        dirNote = ' (old: 90=down)';
    else
        dirNote = '';
    end

    switch s.Pattern
        case 'Uni'
            div = num2str(s.DivNum);
            pos = num2str(p.stim1.Center_position);
            t1 = ['Position: ', div, 'x', div, '=', pos];
            t2 = ['Size: ' , num2str(s.StimSize_deg), 'deg'];
        case 'Fine Mapping'
            div = num2str(s.Div_grid);
            pos = num2str(p.stim1.Center_position);
            fpos = p.stim1.Center_position_in_FineMapArea;
            gdiv = num2str(s.DivNum);
            t1 = ['Center: ', gdiv, 'x', gdiv, '=', pos, ' FineMapPosition: ',...
                div, 'x', div, '=', num2str(fpos)];
            t2 = ['Size: ' , num2str(s.StimSize_deg), 'deg'];

        case 'Fine Mapping Free'
            % 複数点同時提示(MultiDot)のときはCenterX_pix/Yがベクトルに
            % なるので、個数と1点目の値のみ簡潔に表示する。
            xpix = p.stim1.CenterX_pix;
            ypix = p.stim1.CenterY_pix;
            if numel(xpix) > 1
                t1 = ['Center: ', num2str(s.FixPos), ' k=', num2str(numel(xpix)), ...
                    ' pos(pix): (', num2str(xpix(1)), ',', num2str(ypix(1)), ')+'];
            else
                t1 = ['Center: ', num2str(s.FixPos), ' pos(pix): (',...
                    num2str(xpix), ',', num2str(ypix), ')'];
            end
            t2 = ['Size: ' , num2str(s.StimSize_deg), 'deg'];

        case 'Size Random'
            div = num2str(s.DivNum);
            pos = num2str(p.stim1.Center_position);
            t1 = ['Position: ', div, 'x', div, '=', pos];
            sz = p.stim1.Size_deg;
            t2 = ['Size: ' , num2str(sz), 'deg'];

        case 'Moving Bar'
            t1 = ['Direction: ',...
                num2str(p.stim1.Movebar_Direction_angle_deg), 'deg'];
            t2 = ['Width: ', num2str(s.StimSize_deg), 'deg, ',...
                'Speed: ', num2str(s.MoveSpd), 'deg/s'];
        case 'Moving Spot'
            t1 = ['Direction: ',...
                num2str(p.stim1.Movespot_Direction_angle_deg), 'deg', dirNote];
            t2 = ['Size: ', num2str(s.StimSize_deg), 'deg, ',...
                'Speed: ', num2str(s.MoveSpd), 'deg/s'];

        case 'Looming'
            div = num2str(s.DivNum);
            pos = num2str(p.stim1.Center_position);
            t1 = ['Position: ', div, 'x', div, '=', pos];
            if isfield(p.stim1, 'Looming_MaxSize_deg')
                t2 = ['Max size: ', num2str(p.stim1.Looming_MaxSize_deg), 'deg'];
            elseif isfield(s, 'LoomingMaxSize')
                t2 = ['Max size: ', num2str(s.LoomingMaxSize / 2), 'deg (set ', ...
                    num2str(s.LoomingMaxSize), ', old: half)'];
            else
                t2 = '';
            end

        case 'Random Dot Motion'
            t1 = ['Direction: ',...
                num2str(p.stim1.MoveDirection_deg), 'deg', dirNote];
            t2 = ['Coherence: ', num2str(p.stim1.Coherence*100), '%'];

        case 'Shifting Grating'
            t1 = ['Direction: ',...
                num2str(p.stim1.Grating_Angle_deg), 'deg'];
            div = num2str(s.DivNum);
            pos = num2str(p.stim1.Center_position);
            sz = num2str(p.stim1.Size_deg);
            t2 = ['Position: ', div 'x', div, '=', pos,...
                '; Size: ', sz, 'deg'];

        case 'Image Presentation'
            div = num2str(s.DivNum);
            pos = num2str(p.stim1.Center_position);
            t1 = ['Position: ', div 'x', div, '=', pos];
            t2 = ['Image: #', num2str(p.stim1.Image_i)];

        case 'Decode test_v1'
            t1 = ['Image file:', p.stim1.Image_fname];
            t2 = '';

        case 'Decode SC_v1'
            t1 = 'Random Checker';
            t2 = '';

        case {'Decode SC','Decode SC_v2'}
            if strcmp(p.stim1.subPattern, 'MovingBar')
                t1 = ['Direction: ',...
                    num2str(p.stim1.Movebar_Direction_angle_deg), 'deg'];
                t2 = ['Width: ', num2str(s.StimSize_deg), 'deg, ',...
                    'Speed: ', num2str(s.MoveSpd), 'deg/s'];

            elseif strcmp(p.stim1.subPattern, 'Checker')
                t1 = 'Random Checker';
                t2 = '';
            end

        case {'Decode test', 'Decode test_v2'}
            if strcmp(p.stim1.subPattern, 'MovingBar')
                t1 = ['Direction: ',...
                    num2str(p.stim1.Movebar_Direction_angle_deg), 'deg'];
                t2 = ['Width: ', num2str(s.StimSize_deg), 'deg, ',...
                    'Speed: ', num2str(s.MoveSpd), 'deg/s'];
            elseif strcmp(p.stim1.subPattern, 'Checker')

                t1 = ['Image file:', p.stim1.Image_fname];
                t2 = '';
            end

        case {'ImageNet test', 'ImageNet train'}
            if strcmp(p.stim1.subPattern, 'MovingBar')
                t1 = ['Direction: ',...
                    num2str(p.stim1.Movebar_Direction_angle_deg), 'deg'];
                t2 = ['Width: ', num2str(s.StimSize_deg), 'deg, ',...
                    'Speed: ', num2str(s.MoveSpd), 'deg/s'];
            elseif strcmp(p.stim1.subPattern, 'Image')

                t1 = ['Image file:', p.stim1.ImageNet_name];
                t2 = ['Size: ', num2str(p.stim1.Size_deg), 'deg'];
            end
        case 'ImageNet NoiseCorr'
            t1 = ['Image file:', p.stim1.ImageNet_name];
            t2 = ['Size: ', num2str(p.stim1.Size_deg), 'deg'];

        otherwise
            t1 = s.Pattern;
            t2 = '';
    end

else
    t1 = 'Blank';
    t2 = '';
end

gui1.Text = t1;
gui2.Text = t2;

end

%%
function s = trial_settings(s, st)
% copy the per-trial settings (PTB from 2026-12-23) into s
f = {'Pattern', 'DivNum', 'FixPos', 'Area_deg', 'Area_div', 'MonitorDist_mm'};
g = {'Pattern', 'DivNum', 'FixPos', 'Distance', 'Div_grid', 'MonitorDist'};
for k = 1:numel(f)
    if isfield(st, f{k})
        s.(g{k}) = st.(f{k});
    end
end
end

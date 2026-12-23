function p = Get_ParamsSave(sobj, Blank)

% p for ParamsSave
p.stim1.Blank = Blank;

if ~Blank

    %Stim ON timing
    p.stim1.On_time = sobj.vbl_2 - sobj.vbl_1;
    p.stim1.BeamposON = sobj.BeamposON;

    %Stim OFF timing
    p.stim1.Off_time = sobj.vbl_3 - sobj.vbl_1;
    p.stim1.BeamposOFF = sobj.BeamposOFF;

    %%% Settings that place the stimulus, for THIS trial (2026-12-23) %%%
    % The GUI is not locked during a session, so these can change between
    % trials of one file; the sobj in the file holds only the last values.
    % With these, every trial can be placed again by entering the same
    % values (Center_position is an index into the DivNum x DivNum grid).
    p.stim1.Pattern = sobj.Pattern;
    p.stim1.DivNum = sobj.DivNum;              % Monitor Division
    p.stim1.FixPos = sobj.FixPos;              % Fixed Position
    p.stim1.Area_deg = sobj.Distance;          % Fine Map Size / image or checker area
    p.stim1.Area_div = sobj.Div_grid;          % Divide
    p.stim1.MonitorDist_mm = sobj.MonitorDist;

    %%% Center Position %%%
    switch sobj.Pattern
        case {'Moving Bar'}
            % always through the screen centre

        case {'Decode SC', 'Decode test'}
            if isfield(sobj, 'subPattern') && strcmp(sobj.subPattern, 'Checker')
                % centre of the checker area (2026-12-23)
                p.stim1.CenterX_pix = sobj.Checker_Center(1);
                p.stim1.CenterY_pix = sobj.Checker_Center(2);
            end

        case {'ImageNet train', 'ImageNet test'}
            if isfield(sobj, 'subPattern') && strcmp(sobj.subPattern, 'Image')
                % the image is centred here (2026-12-23; was not saved)
                p.stim1.Center_position = sobj.index_center_in_mat;
                p.stim1.CenterX_pix = sobj.StimCenterPos(:, 1);
                p.stim1.CenterY_pix = sobj.StimCenterPos(:, 2);
            end

        case 'Fine Mapping Free'
            % モニター上の絶対ピクセル座標をそのまま保存する(deg換算は
            % 解析側でPix2Deg.mと同じ式を使って行う想定)。StimCenterPos
            % は通常[1x2]だが、複数点同時提示(UseMultiDot)のときは
            % [k x 2]になるので、(:,1)/(:,2)で列ごとに取り出す(線形
            % インデックス(1)/(2)だとk>1のとき別の点の値を拾ってしまう
            % ため使わない)。
            p.stim1.CenterX_pix = sobj.StimCenterPos(:, 1);
            p.stim1.CenterY_pix = sobj.StimCenterPos(:, 2);

        otherwise
            % index_center_in_mat/StimCenterPosは通常スカラー/[1x2]だが、
            % 複数点同時提示(sobj.UseMultiDot)のときはそれぞれベクトル/
            % [k x 2]になる。(:,1)/(:,2)にしておけばk=1のときも従来と
            % 同じ値になり後方互換。
            p.stim1.Center_position = sobj.index_center_in_mat;
            p.stim1.CenterX_pix = sobj.StimCenterPos(:, 1);
            p.stim1.CenterY_pix = sobj.StimCenterPos(:, 2);
    end

    %%% Size %%%
    p.stim1.Size_deg = sobj.StimSize_deg;
    p.stim1.SizeX_pix = sobj.StimSize_pix(1);
    p.stim1.SizeY_pix = sobj.StimSize_pix(2);

    %%% Pattern Specific, & trial specific Parameters %%%
    switch sobj.Pattern
        case {'Uni', 'Size Random'}
            % Luminance & Color?

        case 'Fine Mapping'
            % Center of fine map area
            p.stim1.Center_position = sobj.FixPos;
            % Fine mapping index
            p.stim1.Center_position_in_FineMapArea = sobj.index_center_in_mat;

            % Luminance & Color?

        case {'Moving Bar'}
            % Mogving direction (and speed).
            %p.stim1.Movebar_Spd_deg_per_s = sobj.MoveSpd;
            p.stim1.Movebar_Direction_angle_deg = sobj.MoveDirection;

        case 'Moving Spot'
            % Moving direction (and speed).
            %p.stim1.Movespot_Spd_deg_per_sec = sobj.MoveSpd;
            p.stim1.Movespot_Direction_angle_deg = sobj.MoveDirection;

        case 'Looming'
            % Size and speed of this trial (2026-12-16). Before this date
            % the spot ended at half of LoomingMaxSize (Make_LoomingSpot.m).
            p.stim1.Looming_MaxSize_deg = sobj.LoomingMaxSize;
            p.stim1.Looming_Spd_deg_per_sec = sobj.LoomingSpd;
            p.stim1.Looming_max_diameter_pix = sobj.Looming_max_diameter_pix;

        case 'Static Bar'
            % Orientation (and length of the bar)
            p.stim1.Bar_Orientation_angle_deg = sobj.BarOrientation;
            % Bar legnth => sobj.stim_length

        case {'Sinusoidal', 'Shifting Grating', 'Gabor', 'V1 search_Coarse'}
            % Stim angle
            p.stim1.Grating_Angle_deg = sobj.MoveDirection;

        case 'Image Presentation'
            % Selected image
            p.stim1.Image_i = sobj.img_i;
            p.stim1.Image_fname = sobj.img_fname;
            % List of images: sobj.list_iomages

        case {'V1 search_Fine'}
            % Stim angle
            p.stim1.Grating_Angle_deg = sobj.MoveDirection;
            
            % Fine position
            % Center of fine map area
            p.stim1.Center_position = sobj.FixPos;
            % Fine mapping index
            p.stim1.Center_position_in_FineMapArea = sobj.index_center_in_mat;

        case {'Mosaic'}
            % Mosaic Dot pattern
            p.stim1.RandPosition_seed = sobj.def_seed1; % for position
            p.stim1.RandSize_seed = sobj.def_seed2; % for size

            % tentative
            % if the two seeds were enough to reproduce mosaic
            % dots, following prams dose'nt need to be saved.
            p.stim1.Position_deg_mat = sobj.dot_position_deg;
            p.stim1.Size_deg_mat = sobj.dot_sizes_deg;

        case 'Random Dot Motion'
            % Dot motion
            p.stim1.MoveSpd = sobj.MoveSpd;
            p.stim1.MoveDirection_deg = sobj.MoveDirection;
            p.stim1.Coherence = sobj.CoherenceRDM;
            p.stim1.PatchSize_deg = sobj.Distance;
            p.stim1.DotSize_deg = sobj.dot_RDM_deg;
            % coherent step each time a dot set is shown (3 flips), px;
            % 2026-12-16 on (speed = MoveSpd; before: MoveSpd/3)
            p.stim1.DotStep_pix = sobj.dot_RDM_step_pix;

        %{
        case 'Decode SC_v1'
            % Random Checkker pattern for "Decoding"
            p.stim1.Size_deg = sobj.Distance; % Fixed size
            p.stim1.Checker_pattern = sobj.checker_pattern;

        case 'Decode test_v1'

            % 5 figure, and 5 characters
            p.stim1.Size_deg = sobj.Distance; % Fixed size
            p.stim1.Image_i = sobj.img_i;
            p.stim1.Image_fname = sobj.img_shape;
        %}

        case {'Decode SC'}
            p.stim1.subPattern = sobj.subPattern;
            p.stim1.FlashON = sobj.FlashButton;

            switch sobj.subPattern
                case 'Checker'
                    % Random Checker pattern for "Decoding"
                    p.stim1.Size_deg = sobj.Distance; % Fixed size
                    p.stim1.Checker_pattern = sobj.checker_pattern;

                case 'MovingBar'
                    p.stim1.Movebar_Direction_angle_deg = sobj.MoveDirection;
            end


        case {'Decode test'}
            p.stim1.subPattern = sobj.subPattern;
            p.stim1.FlashON = sobj.FlashButton;
            
            switch sobj.subPattern
                case 'Checker'
                    % 5 figures, and 5 characters
                    p.stim1.Size_deg = sobj.Distance; % Fixed size
                    p.stim1.Image_i = sobj.img_i;
                    p.stim1.Image_fname = sobj.img_shape;

                case 'MovingBar'
                    p.stim1.Movebar_Direction_angle_deg = sobj.MoveDirection;
            end

        case {'ImageNet train'}
            p.stim1.subPattern = sobj.subPattern;
            switch sobj.subPattern
                case 'MovingBar'
                    p.stim1.Movebar_Direction_angle_deg = sobj.MoveDirection;
                case 'Image'
                    p.stim1.Size_deg = sobj.Distance;
                    p.stim1.ImageNet_name = sobj.ImageNet_f;
                    p.stim1.Image_i = sobj.RandOrderImages(sobj.i_presented - 1);
            end
        case {'ImageNet test', 'ImageNet NoiseCorr'}
            p.stim1.subPattern = sobj.subPattern;
            switch sobj.subPattern
                case 'MovingBar'
                    p.stim1.Movebar_Direction_angle_deg = sobj.MoveDirection;
                case 'Image'
                    p.stim1.Size_deg = sobj.Distance;
                    p.stim1.ImageNet_name = sobj.ImageNet_f;
                    p.stim1.Image_i = sobj.img_i;
            end
    end
end
end
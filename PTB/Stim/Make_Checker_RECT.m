function sobj = Make_Checker_RECT(sobj)
% Checker patches and their rectangles (Decode SC / Decode test) from the
% CURRENT settings: centre = Fixed Position in the Monitor Division grid,
% area = Distance (deg), Divide x Divide panels. Also sets
% sobj.Checker_Center ([x y] px, saved per trial by Get_ParamsSave).
%
% Taken out of Set_RandChecker (2026-12-23) so that VisStimON can make it
% on every trial: before, it was made only when the pattern, Distance or
% Divide changed, so after a change of Monitor Division / Fixed Position
% the checker stayed at the old place while the GUI showed the new one.

% Prepare patch (128x128)
patch_white = uint8(ones(32,32));
patch_black = uint8(zeros(32,32));
p1 = [patch_white, patch_black, patch_white, patch_black];
p2 = [patch_black, patch_white, patch_black, patch_white];
patch_checker = [p1;p2;p1;p2];

sobj.patch_white = repmat(patch_white, 4, 4);
sobj.patch_checker = patch_checker;


Area_deg = [0, 0, sobj.Distance, sobj.Distance];
Area_pix = Deg2Pix(Area_deg, sobj.MonitorDist, sobj.Pixelpitch);
Pos_list = Get_StimCenter_in_matrix(sobj.RECT, sobj.DivNum);
C = Pos_list(sobj.FixPos, :);
Area = CenterRectOnPointd(Area_pix, C(1), C(2));


%% Generate Checker RECTs
[x, y] = meshgrid(1:sobj.Div_grid, 1:sobj.Div_grid);
x = reshape(x, [], 1);
y = reshape(y, [], 1);

X_panel = linspace(Area(1), Area(3), sobj.Div_grid + 1);
X_panel = reshape(X_panel, [], 1);
Y_panel = linspace(Area(2), Area(4), sobj.Div_grid + 1);
Y_panel = reshape(Y_panel, [], 1);

Checker_left = X_panel(1:end-1);
Checker_right = X_panel(2:end);
Checker_top = Y_panel(1:end-1);
Checker_bottom = Y_panel(2:end);

Checker_RECT = zeros(4, sobj.Div_grid^2); %Left, Top, Right, Bottom
Checker_RECT(1,:) = Checker_left(x);
Checker_RECT(2,:) = Checker_top(y);
Checker_RECT(3,:) = Checker_right(x);
Checker_RECT(4,:) = Checker_bottom(y);
sobj.Checker_RECT = Checker_RECT;

sobj.Checker_Center = C;

end

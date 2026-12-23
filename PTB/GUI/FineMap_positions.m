function [list, info] = FineMap_positions(sobj)
% Positions (pixels) of the Fine Mapping sub-grid of the CURRENT settings,
% for Get Fine Position (TransformFinePosition.mlapp). 2026-12-22.
%
%   [list, info] = FineMap_positions(app.sobj)
%   list : [Div_grid^2 x 2] stimulus centres, in the order of the
%          Fine Mapping position numbers
%   info : one line with the settings used (to note or enter again)
%
% The sub-grid depends only on the values in the GUI: Monitor Division
% and Fixed Position (its centre), Fine Map Size (Distance), Divide, and
% the monitor distance. It is made exactly as in the 'Fine Mapping' case
% of VisStimON, so the same values always give the same positions, and
% entering the values again brings them back.
%
% Before 2026-12-22 Get Fine Position took sobj.CenterPos_list when it
% existed. Every pattern rewrites it on each trial, so after another
% pattern had run the Fine Mapping number pointed to another place.

FineMapArea = Deg2Pix([0, 0, sobj.Distance, sobj.Distance], ...
    sobj.MonitorDist, sobj.Pixelpitch);
Pos_list = Get_StimCenter_in_matrix(sobj.RECT, sobj.DivNum);
C = Pos_list(sobj.FixPos, :);
AREA = CenterRectOnPointd(FineMapArea, C(1), C(2));
list = Get_StimCenter_in_matrix(AREA, sobj.Div_grid);

info = sprintf(['Fine Mapping sub-grid of the current settings: %dx%d grid ', ...
    'of %g deg around %dx%d #%d (monitor distance %g mm)'], ...
    sobj.Div_grid, sobj.Div_grid, sobj.Distance, sobj.DivNum, sobj.DivNum, ...
    sobj.FixPos, sobj.MonitorDist);

end

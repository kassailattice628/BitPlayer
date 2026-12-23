function [list, info] = FineMap_positions(sobj)
% Positions (pixels) of the Fine Mapping sub-grid, for Get Fine Position
% (TransformFinePosition.mlapp). 2026-12-22.
%
%   [list, info] = FineMap_positions(app.sobj)
%   list : [Div_grid^2 x 2] stimulus centres, in the order of the
%          Fine Mapping position numbers
%   info : one line that says which sub-grid it is (shown to the user)
%
% 1. sobj.FineMap, if Fine Mapping trials ran in this session: the
%    sub-grid of the last Fine Mapping trial (set by VisStimON; only that
%    pattern writes it, so it stays when another pattern runs or the
%    Monitor Division / Fixed Position are changed afterwards).
% 2. Otherwise the sub-grid of the current settings (Monitor Division,
%    Fixed Position, Distance, Divide), made the same way as in VisStimON.
%
% Before 2026-12-22 Get Fine Position used sobj.CenterPos_list, which
% every pattern rewrites on each trial, so after another pattern had run
% the Fine Mapping number pointed to another place on the screen.

if isfield(sobj, 'FineMap') && ~isempty(sobj.FineMap)
    fm = sobj.FineMap;
    src = 'last Fine Mapping trials';
else
    % same as the 'Fine Mapping' case of VisStimON
    FineMapArea = Deg2Pix([0, 0, sobj.Distance, sobj.Distance], ...
        sobj.MonitorDist, sobj.Pixelpitch);
    Pos_list = Get_StimCenter_in_matrix(sobj.RECT, sobj.DivNum);
    C = Pos_list(sobj.FixPos, :);
    AREA = CenterRectOnPointd(FineMapArea, C(1), C(2));
    fm = struct('DivNum', sobj.DivNum, 'FixPos', sobj.FixPos, ...
        'Distance', sobj.Distance, 'Div_grid', sobj.Div_grid, ...
        'MonitorDist', sobj.MonitorDist, 'Center', C, ...
        'CenterPos_list', Get_StimCenter_in_matrix(AREA, sobj.Div_grid));
    src = 'current settings (no Fine Mapping trial in this session)';
end

list = fm.CenterPos_list;
info = sprintf('Fine Mapping sub-grid from the %s: %dx%d grid of %g deg around %dx%d #%d', ...
    src, fm.Div_grid, fm.Div_grid, fm.Distance, fm.DivNum, fm.DivNum, fm.FixPos);
if sobj.MonitorDist ~= fm.MonitorDist
    info = sprintf('%s (monitor distance then %g mm, now %g mm)', ...
        info, fm.MonitorDist, sobj.MonitorDist);
end

end

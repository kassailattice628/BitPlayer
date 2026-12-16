function spot_pos = Make_MoveSpot(dist, flipnum, sobj)
%%----------
%
% dist: Traveling distance in pixe;
% flipnum: The number opf flip for moving dot
% sobj
%
%%-----------


%Object Transfer Factor (Distance / flip)
tf = dist/flipnum;

%% Prepare position
%Stim position in each frame
spot_pos = zeros(flipnum, 4);
ang_deg = deg2rad(sobj.MoveDirection);

% sz = sobj.StimSize_pix(1);
% PosCenterX = sobj.StimCenterPos(1) - sz/2 * cos(-ang_deg);
% PosCenterY = sobj.StimCenterPos(2) - sz/2 * sin(-ang_deg);

% 0 deg = rightward, 90 deg = upward, as Moving Bar (screen y points
% down). 2026-12-16: y used +sin, so 90 deg moved downward (and 45 deg
% down-right); data before this date have the vertical part reversed.
PosCenterX = sobj.StimCenterPos(1) - dist/2 * cos(ang_deg);
PosCenterY = sobj.StimCenterPos(2) + dist/2 * sin(ang_deg);

%Stim cneter in each frame
for i = 1:flipnum
    xmove = round((i-1) * tf * cos(ang_deg));
    ymove = round(-(i-1) * tf * sin(ang_deg));
    spot_pos(i,:) = CenterRectOnPointd([0, 0, sobj.StimSize_pix],...
        round(PosCenterX +xmove), round(PosCenterY + ymove));
end

end
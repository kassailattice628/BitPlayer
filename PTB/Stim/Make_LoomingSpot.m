function spot_i = Make_LoomingSpot(flipnum, sobj)
% Rect of the looming spot in each flip: the diameter grows linearly from
% 0 to sobj.LoomingMaxSize (deg, GUI "Looming Max").
%
% The duration (sobj.MovingDuration, Set_MovingDuration.m) is
% radius / LoomingSpd, i.e. the edge moves at LoomingSpd deg/s.
%
% 2026-12-16: the diameter used to grow only to sobj.MovingDistance,
% which is the RADIUS in pixels, so the spot ended at half the set size
% (40 deg set -> about 20 deg) and the edge moved at half LoomingSpd.
% Data recorded before this date have that half size.

max_diameter = Deg2Pix(sobj.LoomingMaxSize, sobj.MonitorDist, sobj.Pixelpitch);

%Stim size in each frame
sz = linspace(0, max_diameter, flipnum);
spot_i = zeros(flipnum, 4);

for i = 1:flipnum
    spot_i(i,:) = CenterRectOnPointd([0, 0, sz(i), sz(i)],...
        sobj.StimCenterPos(1), sobj.StimCenterPos(2));
end

end

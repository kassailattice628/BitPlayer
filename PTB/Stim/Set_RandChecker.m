function Set_RandChecker(app)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%
% Generate Checker Matrix
% original Set_RandChecker specified patch area and set each pixes to w/b.
% Each patch is prepared as 4x4 checkerboard, white or black matrix.
% Center pixes of each panels are calculated and put panels on each
% position.
% 
% Decode SC/test v2
% 20240313
%
% Remove version name
% 20240924
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% The work is in Make_Checker_RECT (2026-12-23), which VisStimON also
% calls on every trial.
app.sobj = Make_Checker_RECT(app.sobj);

end

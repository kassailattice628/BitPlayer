function [excl, E] = Get_eye_excluded_trials(app)
% Trials to leave out of the dFF averages because the eye moved
% (BitPlayer_2P: "Remove saccade/blink trials" button + "Eye move (px)").
%
%   [excl, E] = Get_eye_excluded_trials(app)
%
%   excl  logical [1 x number of trials], true = leave out
%   E     result of Get_eye_movement_trials ([] when not used)
%
% Uses the camera pupil results (pupil_session.mat) found when the daq
% file was opened in BitPlayer_Analysys. The threshold is also passed to
% BitPlayer_Analysys, so that its pupil X / Y plots show the same judgement.
%
% 2026-12-25

nTr = size(app.ParamsSave, 2);
excl = false(1, nTr);
E = [];

if ~isprop(app, 'RemoveSacTrials') || ~app.RemoveSacTrials.Value
    return
end

% Threshold (px)
thr = 2;
if isprop(app, 'EyeMovePx')
    thr = app.EyeMovePx.Value;
end

% Pupil results of this daq file
pupil_file = '';
if isfield(app.mainvar, 'pupil_file')
    pupil_file = app.mainvar.pupil_file;
end
main = [];
if isprop(app, 'BitPlayer_Analysys') && isvalid(app.BitPlayer_Analysys)
    main = app.BitPlayer_Analysys;
    if isempty(pupil_file) && isfield(main.mainvar, 'pupil_file')
        pupil_file = main.mainvar.pupil_file;
    end
    main.mainvar.eye_move_px = thr;
end
if isempty(pupil_file) || ~isfile(pupil_file)
    fprintf(['Remove saccade/blink trials: no camera pupil results for this file ', ...
        '(Movie_N/pupil/pupil_session.mat); no trials removed by eye movement.\n']);
    return
end

E = Get_eye_movement_trials(pupil_file, app.ParamsSave, app.SaveTimestamps, thr);
excl = E.moved;

% Report
idx = find(excl);
nData = sum(~strcmp(E.reason, 'no pupil data') & ~strcmp(E.reason, 'no stim'));
fprintf('Eye movement (pre-stimulus + stimulus, %.1f px): %d of %d trials removed.\n', ...
    thr, numel(idx), nData);
for k = {'blink', 'moved', 'blink+moved'}
    t = find(strcmp(E.reason, k{1}));
    if ~isempty(t)
        fprintf('  %-12s %s\n', [k{1}, ':'], num2str(t));
    end
end
if any(E.cut & ~strcmp(E.reason, 'no pupil data'))
    fprintf(['  Note: in %d trials the movie ends before the stimulus OFF; ', ...
        'only the filmed part was checked.\n'], sum(E.cut));
end
nNo = sum(strcmp(E.reason, 'no pupil data'));
if nNo > 0
    fprintf('  %d trials have no pupil data (kept).\n', nNo);
end
end

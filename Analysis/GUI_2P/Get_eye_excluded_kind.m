function [blink, moved] = Get_eye_excluded_kind(im)
% Trials removed for the eye in the last average, by kind.
%   blink : blink or pupil not found ('blink', 'blink+moved')
%   moved : eye movement only ('moved')
% Without the reasons (imgobj.eye_movement) all count as moved.
%
% 2026-12-25
blink = [];
moved = [];
if ~isfield(im, 'eye_excluded') || isempty(im.eye_excluded)
    return
end
ex = im.eye_excluded(:)';
if isfield(im, 'eye_movement') && isstruct(im.eye_movement) && ...
        isfield(im.eye_movement, 'reason')
    r = im.eye_movement.reason;
    isBlink = false(size(ex));
    for i = 1:numel(ex)
        isBlink(i) = ex(i) <= numel(r) && startsWith(r{ex(i)}, 'blink');
    end
    blink = ex(isBlink);
    moved = ex(~isBlink);
else
    moved = ex;
end
end

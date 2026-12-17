function v = Pupil_pref(name)
% Options for the pupil results in BitPlayer_Analysis (kept between
% MATLAB sessions with setpref).
%
%   UsePupil     (default true)  look for Movie_N/pupil/pupil_session.mat
%                                when a camera daq file is opened.
%                false: never look (quick check, imaging only).
%   AskPupilFile (default false) when it is not found, ask for the file.
%
%   setpref('BitPlayer_Analysis', 'UsePupil', false)
%   setpref('BitPlayer_Analysis', 'AskPupilFile', true)

defaults = struct('UsePupil', true, 'AskPupilFile', false);
v = defaults.(name);
if ispref('BitPlayer_Analysis', name)
    try
        v = logical(getpref('BitPlayer_Analysis', name));
    catch
    end
end
end

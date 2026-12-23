function cfg = camera_config()
% Camera / movie settings for BitPlayer eye recording (one place to edit).
%
% Used by imaq_ini, imaq_Reset_Video, imaq_Reset_ROI, imaq_apply_roi,
% LoggingVideoSetting, save_frame_times, imaq_session_info and
% convert_session_movies.  Change the values here, not in those files.
%
% Rig: FLIR Grasshopper3 GS3-U3-23S6M-C, Mode1 (2x2 binning), 200 fps.
%
% Strobe wiring (2026-12-07):
%   GS3 GPIO pin 2 (white, O1 opto out) -> USB-6341 ai0 (BNC centre),
%   1 kOhm pull-up from the same node to DAQ +5V,
%   GS3 pin 6 (blue, OPTO_GND) -> ai0 BNC shield / DAQ GND.
%   Exposure = LOW (~0.8 V), idle = HIGH (~5 V).
%
% Verified with an LED flash on 2026-12-07: after a hardware trigger the
% camera exposes 202 times for a 200-frame movie, and the movie holds
% the LAST 200 of them (the exposures at 0 ms and ~7.5 ms after the
% trigger are not logged). save_frame_times therefore assigns the last
% N strobes of the burst to the N logged frames.

%% Video format
cfg.format = "F7_Mono8_960x600_Mode1";   % Mode1 = 2x2 binning

%% ROI [x y width height] in Mode1 pixels (sensor 960 x 600)
% The ROI used is the one saved with setpref('BitPlayer','roi_position')
% (Adjust ROI button, imaq_Reset_ROI). roi_default is used only when no
% ROI has been saved. A saved ROI smaller than roi_min_size is enlarged
% around its centre (2026-12-09: 160 x 152 px cut the eye corners; the
% open eye is about 175 x 150 px at ~22 um/px).
cfg.roi_default  = [204 216 224 184];   % centred on the old [236 232 160 152]
cfg.roi_min_size = [220 180];           % [width height], px
cfg.focus_after_roi = true;             % Adjust ROI opens the Focus aid
                                        % (imaq_focus_aid) afterwards
cfg.roi_step     = 8;                   % px; offsets and sizes are rounded
                                        % to this before they are sent to
                                        % the camera (the camera may still
                                        % adjust; the value read back is
                                        % the one saved and used)

%% Hardware trigger (camera GPIO pin 1 = Source0)
% Valid choices: triggerinfo(vid). Modes listed by the GS3 adaptor:
%   externalTriggerMode0  : standard (current; first 2 exposures not logged)
%   externalTriggerMode1  : bulb (exposure = trigger pulse width)
%   externalTriggerMode14 : overlapped exposure/readout
%   externalTriggerMode15 : multi-shot (one trigger -> TriggerParameter
%                           frames; set to FramesPerTrigger by
%                           imaq_set_trigger). Logs the exposure at 0 ms.
cfg.trigger_condition = 'risingEdge';
cfg.trigger_source = 'externalTriggerMode0-Source0';

%% Exposure (fixed, Manual)
cfg.shutter_ms = 1.924;   % must stay well below 1000/fps (5 ms at 200 fps)
cfg.gain_dB    = 11.398;
cfg.lock_exposure = true; % set Shutter/Gain/Exposure modes to Manual/Off

%% Movie file
% "Motion JPEG AVI" : lossy, small. Quality 90 recommended (Q75 shows 8x8
%                     JPEG blocks in the low-contrast pupil/iris region).
% "Grayscale AVI"   : uncompressed 8 bit, ~3.5x larger than MJPEG Q90.
cfg.profile = "Motion JPEG AVI";
cfg.quality = 90;          % only for Motion JPEG AVI
% When the movie is compressed and written (2026-12-16):
%   true : frames are kept in memory during the trial and written right
%          after it (write_trial_movie), so the Preview stays smooth while
%          the trial is recorded (about 8 MB per trial in memory).
%   false: written while recording (disk logging, as before 2026-12-16).
cfg.write_after_trial = true;

%% Strobe input (DAQ)
cfg.strobe_ch = 1;          % column of CaptureData (ai0)
cfg.strobe_threshold = 2.9; % V; exposure when the signal is BELOW this
cfg.burst_gap_ms = 12;      % a gap longer than this ends the burst.
                            % Frame interval 5 ms; the first interval after
                            % the trigger (7.5-10 ms) is not tested.
                            % 2026-12-16: was 20; with the movie written
                            % after the trial the gap after the burst can
                            % be 19 ms (measured 19-79 ms, Preview ON).

%% Photo sensor (stimulus onset)
cfg.photo_ch = 3;           % column of CaptureData (ai2)
cfg.photo_min_V = 0.01;     % V; smaller amplitude = no stimulus in the trial
cfg.photo_min_dur_ms = 30;  % stimulus must stay on this long (rejects spikes)

%% Session information (saved in every trial_XXX_frames.mat as "session",
%% in recobj.session of the daq file and as session_info.txt; see
%% imaq_session_info.m). Not asked at DAQ START: the last values are used.
% Change them with the session-info button of BitPlayer (edit_session_info):
% the new values are kept (setpref) and used from then on. These are only
% the first defaults. The mouse ID comes from the Mouse ID box; the visual
% stimulus is recorded by PTB.
cfg.session_defaults = struct( ...
    'strain',       'C57BL/6J', ...
    'illumination', 'f40 (AC254-040-B), L 30.3 mm', ...
    'lens',         'Kowa LM100JC1MS, extension ~53 mm, F2.8 (open), focus ring inf', ...
    'um_per_px',    22, ...                       % 2026-12-09, +-5%
    'led_dial',     '', ...                       % optional, approximate (analog dial)
    'note',         '');                          % free text (e.g. camera moved)
cfg.ask_session_info = false;   % true: show the dialog at every new session

%% Movie conversion after the session (convert_session_movies.m)
% H.264, gray, -tune grain. 2026-12-09: CRF 16 keeps the small eye
% movements (pupil centre within ~0.3 px of the MJPEG Q90 original, 1/4
% of the size). CRF 20 or more, or no -tune grain, removed small
% movements, so convert_session_movies refuses CRF >= 20.
cfg.convert_crf    = 16;
cfg.convert_preset = 'veryfast';
% Pixel format of the mp4. 'yuvj420p' (= the MJPEG original: full range
% 0-255, chroma constant) opens in QuickTime, Fiji (FFMPEG plugin), VLC,
% OpenCV, DeepLabCut; same size and same pupil results as 'gray'
% (2026-12-10). 'gray' (High 4:0:0) does not open in QuickTime or Fiji.
cfg.convert_pix_fmt = 'yuvj420p';
% x264 options. 'b-pyramid=none' (2026-12-10) gave the smallest files
% (trial_001: 0.81 MB; x264 default 0.84 MB; no B-frames 1.09 MB; MJPEG
% original 3.6 MB). OpenCV (and so DeepLabCut) reads all 200 frames, also
% by random access. Fiji's FFMPEG plugin reads only part of the frames of
% files with B-frames: for Fiji, figures or talks convert single movies
% separately. For files that every player reads, set convert_bframes = 0.
cfg.convert_x264_params = 'b-pyramid=none';
cfg.convert_bframes = [];          % [] = x264 default; 0 = no B-frames
cfg.convert_after_session   = true;    % convert the Movie_N folder when the
                                         % session ends (DAQ STOP; main_loop ->
                                         % convert_after_session)
cfg.convert_delete_original = true;    % true: delete each .avi once its .mp4
                                         % passed the frame check (same frame
                                         % count). MATLAB's delete removes the
                                         % file permanently (not to the Recycle
                                         % Bin). 2026-12-16: true (was false).
                                         % false keeps every .avi.
cfg.ffmpeg         = 'ffmpeg';   % full path if ffmpeg is not on the PATH,
                                 % e.g. 'C:\ffmpeg\bin\ffmpeg.exe'

end

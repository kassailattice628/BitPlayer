function cfg = camera_config()
% Camera / movie settings for BitPlayer eye recording (one place to edit).
%
% Used by imaq_ini, imaq_Reset_Video, LoggingVideoSetting and
% save_frame_times.  Change the values here, not in those files.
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
cfg.roi_default = [420 204 160 152];      % used only if no ROI was saved
                                          % (see imaq_Reset_ROI / setpref)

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

%% Strobe input (DAQ)
cfg.strobe_ch = 1;          % column of CaptureData (ai0)
cfg.strobe_threshold = 2.9; % V; exposure when the signal is BELOW this
cfg.burst_gap_ms = 20;      % a gap longer than this ends the burst

%% Photo sensor (stimulus onset)
cfg.photo_ch = 3;           % column of CaptureData (ai2)
cfg.photo_min_V = 0.01;     % V; smaller amplitude = no stimulus in the trial
cfg.photo_min_dur_ms = 30;  % stimulus must stay on this long (rejects spikes)

end

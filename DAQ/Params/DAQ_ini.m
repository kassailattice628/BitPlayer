function DAQ_ini(app)
%
% Initialize DAQ interface for BitPlayer
%

%Create a DAQ interface
daqreset;
d_in = daq('ni');
d_in.Rate = app.recobj.sampf;

d_out_ao = daq('ni');
d_out_ao.Rate = app.recobj.sampf;

d_out = daq('ni');
%d_in.ScansAvailableFcnCount = app.recobj.recp_live;
%d_in.ScansAvailableFcnCount is 10 times/sec in default.

%% Input Channel Setting

% Dev1: USB-6341(BNC), as triggerd recording
% Column order of the recorded data = order of addinput below.
% Add channels only at the END, so that existing columns keep their numbers
% (column 7 encoder and 8 RTS are used in scanAvailableCallback_BP and the
% analysis). Unused AI inputs: short the BNC (floating inputs pick up noise).
% Add analog input channels (columns 1-6 of the data)
% Earlier use: ai0-ai1 pupil X/Y and ai4 pupil size from iRec (until 2026-12-06);
% ai1 TTL monitor (2026-12-07 to 12-11, moved to ai4 to keep the channel before
% the photo sensor at 0 V).
addinput(d_in, "Dev1", "ai0", "Voltage") %col 1: camera strobe (GS3 GPIO pin2 white, 1k pull-up to +5V; LOW = exposure). +-10 V [was iRec pupil X]
addinput(d_in, "Dev1", "ai1", "Voltage") %col 2: free, shorted (keeps the channel before ai2 at 0 V). +-10 V [was iRec pupil Y, then TTL monitor]
addinput(d_in, "Dev1", "ai2", "Voltage") %col 3: photo sensor (TIA board: S6775 + LMC6482, Rf 100k; 0-0.25 V). +-1 V (set below)
addinput(d_in, "Dev1", "ai3", "Voltage") %col 4: trigger monitor (DAQ start trigger, > 4 V = trigger). +-10 V
addinput(d_in, "Dev1", "ai4", "Voltage") %col 5: TTL monitor (ao0 copy, e.g. LED sync) when used; otherwise shorted. +-10 V [was iRec pupil size]
addinput(d_in, "Dev1", "ai5", "Voltage") %col 6: free, shorted. +-10 V

% Add Rotary Encoder (ch7)
addinput(d_in, "Dev1", "ctr0",  "Position");
d_in.Channels(7).EncoderType = "X4";
% Add PTB_serialport connection RTS monitor (ch8)
addinput(d_in, "Dev1", "Port0/Line4", "Digital")
% Reward board (XIAO SAMD21, reward_controller_combo_fast), 3.3 V TTL; its GND to D GND
addinput(d_in, "Dev1", "Port0/Line5", "Digital") %lick TTL  (board D7 / BNC2) -> column 9
addinput(d_in, "Dev1", "Port0/Line6", "Digital") %valve TTL (board D2)        -> column 10

%Range: can be set per channel (default +-10 V; USB-6341 also +-5, +-1, +-0.2 V).
%ai0 strobe stays at the default +-10 V (only the 2.9 V crossing is used).
d_in.Channels(3).Range = [-1, 1];   % ai2 photo sensor; check that it stays below 1 V

%% Output Channel Setting

%DO for TTL trigger for hardware
%%% TTL Condition %%%
% Port0/Line0: DAQ Start (L -> H)
% Port0/Line1: FV Start (L -> H) 
% Port0/Line2: PTB Start (H -> L)
% Port0/Line3: researve
addoutput(d_out, "Dev1", "Port0/Line0:3", "Digital")

%Add analong output channels
addoutput(d_out_ao, "Dev1", "ao0", "Voltage") 
addtrigger(d_out_ao, "Digital", "StartTrigger", "External", "Dev1/PFI0")


%% Reset trigger
write(d_out, [0,0,0,0]);

%% Return app struct
app.d_in = d_in;
app.d_out = d_out;
app.d_out_ao = d_out_ao;
end
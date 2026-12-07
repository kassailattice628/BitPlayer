function Generate_TTL_AO(app)
%
% Generate TTL pulses
%
r = app.recobj;
ao = app.d_out_ao;

%%
% Outputsignal is represnted as data point
% Total size is same as recobj.recp
% To que data fro AO, use "preload(d, outputSingla)

delay = zeros(ao.Rate * r.TTL.Delay_in_sec, 1);

% One cycle = 1/Freq; ON for DutyCycle of it (= SinglePulseWidth ms).
% (Before 2026-12, ON was SinglePulseWidth*DutyCycle and the cycle was
%  SinglePulseWidth, i.e. the pulse was DutyCycle times too short and the
%  frequency 1/DutyCycle times too high, e.g. 100 Hz/0.5 gave 2.5 ms at 200 Hz.)
size_cycle = round(ao.Rate / r.TTL.Freq);
size_pulseON = round(ao.Rate * r.TTL.DutyCycle / r.TTL.Freq);
size_pulseON = min(max(size_pulseON, 1), size_cycle);
pulseON = ones(size_pulseON, 1);

size_pulseOFF = size_cycle - size_pulseON;
pulseOFF = zeros(size_pulseOFF, 1);

pulses = repmat([pulseON; pulseOFF], r.TTL.PulseNum, 1);

% off =zeros(r.recp - (length(delay) + length(pulses)),1);
% r.TTL.outputSignal = [delay; pulses; off];
r.TTL.outputSignal = [delay; pulses; zeros(10, 1)];

%ao.ScansRequiredFcnCount = r.recp;
% 
% t = (1:length(r.TTL.outputSignal))/r.sampf - 1/r.sampf;
% figure, plot(t, r.TTL.outputSignal);

%% Return
app.recobj = r;
app.d_out_ao = ao;
end
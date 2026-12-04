clear; clc; close all;

% Option A: .mat file from MATLAB Drive
S = load('sandworm_run1.mat');
A = S.Acceleration;

% Option B: log copied over USB (zip file). Use these two lines instead:
% S = readMobileSensorData('sandworm_run1.zip');
% A = S.Acceleration;

% Timestamps to seconds, starting at 0
t = seconds(A.Timestamp - A.Timestamp(1));

% Resample to an even 20 Hz so the windows are all the same size
Fs = 20;
tNew = (0:1/Fs:floor(t(end)))';

ax = interp1(t,A.X,tNew);
ay = interp1(t,A.Y,tNew);
az = interp1(t,A.Z,tNew);

T = table(tNew,ax,ay,az, 'VariableNames', {'time_s','ax_mps2','ay_mps2','az_mps2'});
writetable(T,'phone_motion_real.csv');
disp('Real data converted.')
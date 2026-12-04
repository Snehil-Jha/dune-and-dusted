clear; clc; close all;
rng(7);

Fs = 20;
t = (0:1/Fs:40)';
N = numel(t);
noise = 0.08;

% Stationary baseline
ax = noise*randn(N,1);
ay = noise*randn(N,1);
az = 9.81 + noise*randn(N,1);

% Erratic movement: 6 to 12 s and 30 to 36 s
% Loud, but no steady beat (smoothed random noise)
erratic = (t >= 6 & t < 12) | (t >= 30 & t < 36);
n = nnz(erratic);
ax(erratic) = 2.0*movmean(randn(n,1),4);
ay(erratic) = 1.1*movmean(randn(n,1),4);
az(erratic) = 9.81 + 1.3*movmean(randn(n,1),4);

% Rhythmic movement: 14 to 24 s and 28 to 30 s
% A steady 2 Hz beat
rhythmic = (t >= 14 & t < 24) | (t >= 28 & t < 30);
tr = t(rhythmic);
m = nnz(rhythmic);
ax(rhythmic) = 1.00*sin(2*pi*2.0*tr) + 0.14*randn(m,1);
ay(rhythmic) = 0.55*sin(2*pi*2.0*tr+0.7) + 0.14*randn(m,1);
az(rhythmic) = 9.81 + 0.65*sin(2*pi*2.0*tr+1.2) + 0.14*randn(m,1);

% Save as CSV
T = table(t,ax,ay,az, 'VariableNames', {'time_s','ax_mps2','ay_mps2','az_mps2'});
writetable(T,'phone_motion_demo.csv');
disp('Dataset generated.')
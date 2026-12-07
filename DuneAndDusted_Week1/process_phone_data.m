%% initial plotting

clear; clc; close all;

D = readtable('phone_motion_demo.csv');
t  = D.time_s;
ax = D.ax_mps2;
ay = D.ay_mps2;
az = D.az_mps2;

figure;
plot(t,ax); hold on;
plot(t,ay);
plot(t,az);
xlabel('Time (s)')
ylabel('Acceleration (m/s^2)')
title('Smartphone Accelerometer Data')
legend('X','Y','Z')
grid on;


%% baseline treating

Fs = 1/median(diff(t));
nBase = round(2*Fs);

g0x = mean(ax(1:nBase));
g0y = mean(ay(1:nBase));
g0z = mean(az(1:nBase));

motionAccel = sqrt((ax-g0x).^2 + (ay-g0y).^2 + (az-g0z).^2);

figure;
plot(t,motionAccel);
xlabel('Time (s)')
ylabel('Dynamic acceleration (m/s^2)')
title('Processed Motion Signal')
grid on;


%% energy and rhythm plots

dynAccel = [ax-g0x, ay-g0y, az-g0z];

[scoreTime,energy,rhythm] = makeFeatures(t,dynAccel,2);

figure;
subplot(2,1,1);
plot(scoreTime,energy,'-o');
ylabel('Energy')
title('Two-Second Window Scores')
grid on;

subplot(2,1,2);
plot(scoreTime,rhythm,'-o');
xlabel('Time (s)')
ylabel('Rhythm (0 to 1)')
grid on;


%% thresholds

stationaryMask = scoreTime <= 6 | (scoreTime > 12 & scoreTime <= 14) | ...
    (scoreTime > 24 & scoreTime <= 28) | scoreTime > 36;

rhythmicMask = (scoreTime > 14 & scoreTime <= 24) | ...
    (scoreTime > 28 & scoreTime <= 30);

Te = (median(energy(stationaryMask)) + min(energy(~stationaryMask)))/2;
Tr = (median(rhythm(~rhythmicMask)) + median(rhythm(rhythmicMask)))/2;

figure;
subplot(2,1,1);
plot(scoreTime,energy,'-o'); hold on;
yline(Te,'--r','Stationary / Moving');
ylabel('Energy')
title('Calibrated Thresholds')
grid on;

subplot(2,1,2);
plot(scoreTime,rhythm,'-o'); hold on;
yline(Tr,'--m','Erratic / Rhythmic');
xlabel('Time (s)')
ylabel('Rhythm')
grid on;

%% prepare the input to simulink

energyTS = timeseries(energy,(0:numel(energy)-1)');
rhythmTS = timeseries(rhythm,(0:numel(rhythm)-1)');
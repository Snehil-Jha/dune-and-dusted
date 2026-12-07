clear; clc; close all;
make_force_profile;
rng(5);

simOut = sim('sandworm_physics');
vTS = simOut.get('simVelocity');

tSim = vTS.Time;
vSim = vTS.Data;

% Estimate acceleration from velocity
aSim = gradient(vSim,tSim);

% Add a little sensor noise, like a real device would have
aSim = aSim + 0.05*randn(size(aSim));

[simScoreTime,simEnergy,simRhythm] = makeFeatures(tSim,aSim,2);

% Same threshold rules as the phone path
Tr = 0.7;
Te = 4 * simEnergy(1);

figure;
plot(tSim,aSim);
xlabel('Time (s)')
ylabel('Acceleration (m/s^2)')
title('Simscape Acceleration Estimate')
grid on;

figure;
subplot(2,1,1);
plot(simScoreTime,simEnergy,'-o'); hold on;
yline(Te,'--r','Stationary / Moving');
ylabel('Energy')
title('Simscape Two-Second Window Scores')
grid on;

subplot(2,1,2);
plot(simScoreTime,simRhythm,'-o'); hold on;
yline(Tr,'--m','Erratic / Rhythmic');
xlabel('Time (s)')
ylabel('Rhythm (0 to 1)')
grid on;

%% prepare the input to simulink
simulinkTime = (0:numel(simEnergy)-1)';

energyTS = timeseries(simEnergy,simulinkTime);
rhythmTS = timeseries(simRhythm,simulinkTime);
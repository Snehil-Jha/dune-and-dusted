clear; clc;
rng(3);

FsPhys = 100;
tPhys = (0:1/FsPhys:40)';
F = zeros(size(tPhys));

% Erratic: 6 to 12 s and 30 to 36 s
erratic = (tPhys >= 6 & tPhys < 12) | (tPhys >= 30 & tPhys < 36);
F(erratic) = movmean(randn(nnz(erratic),1),3);

% Rhythmic: 14 to 24 s and 28 to 30 s
rhythmic = (tPhys >= 14 & tPhys < 24) | (tPhys >= 28 & tPhys < 30);
F(rhythmic) = 0.30*sin(2*pi*2.0*tPhys(rhythmic));

forceInput = timeseries(F,tPhys);

figure;
plot(tPhys,F);
xlabel('Time (s)')
ylabel('Applied force (N)')
title('Simulated Force Input')
grid on;
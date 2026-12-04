function [scoreTime,energy,rhythm] = makeFeatures(t,X,windowSec)
% X has one column per axis (a single signal is one column)

t = t(:);
if isvector(X)
    X = X(:);
end

if size(X,1) ~= numel(t)
    error('Time and signal must have the same number of rows.')
end

Fs = 1/median(diff(t));
samplesPerWindow = round(Fs*windowSec);
nWindows = floor(size(X,1)/samplesPerWindow);

% Look for repeats 0.25 to 0.75 s apart (about 1.3 to 4 beats per second)
lagMin = round(0.25*Fs);
lagMax = round(0.75*Fs);

energy = zeros(nWindows,1);
rhythm = zeros(nWindows,1);
scoreTime = zeros(nWindows,1);

for k = 1:nWindows
    idx = (k-1)*samplesPerWindow + (1:samplesPerWindow);
    seg = X(idx,:);

    % Energy: RMS of the whole window
    energy(k) = sqrt(mean(sum(seg.^2,2)));

    % Rhythm: best match between the window and a delayed copy of itself
    seg = seg - mean(seg,1);
    total = sum(seg(:).^2);
    best = 0;
    if total > 0
        for L = lagMin:lagMax
            a = seg(1:end-L,:);
            b = seg(1+L:end,:);
            r = (sum(a(:).*b(:))/(samplesPerWindow-L)) / (total/samplesPerWindow);
            best = max(best,r);
        end
    end

    rhythm(k) = best;
    scoreTime(k) = t(idx(end));
end

end
%% MATLAB | Dune & Dusted     Week 2     Operation Safe Landing
% Name(s) and roll number(s):
% Team ID:
% Put this script beside the data folder. Run the whole file.
clear; close all; clc
root = fileparts(mfilename('fullpath'));
D = fullfile(root,'data');
M = load(fullfile(D,'landing_zones.mat'));
Site = string(M.siteNames(:)); n = numel(Site);
centers = M.centers; radius = M.radius; resolution = M.resolution;
I = imread(fullfile(D,'arrakis_overhead.png'));
restricted = imread(fullfile(D,'restricted_regions.png')) > 0;
[H,W,channels] = size(I);
assert(H==M.H && W==M.W && channels==3 && isequal(size(restricted),[H W]))

%% Q1 | Understanding digital images
% Show image size and class. Read the first site centre as RGB.
% Create G (normalised grayscale double) and display its range.
% Answer Q1: Why reverse [u v] for indexing?

%% Q2 | Image Processing Toolbox
% Define F, raw, level, autoMask and obstacleMask. Print both counts
% and the number of pixels where raw and autoMask disagree.
% Answer Q2: Explain your filter choice and the threshold comparison.
figure('Name','Image processing')
subplot(2,2,1); imshow(G); title('Grayscale')
subplot(2,2,2); imhist(F); xline(0.40,'r'); xline(level,'b'); title('Filtered histogram')
subplot(2,2,3); imshow(raw); title('Manual threshold')
subplot(2,2,4); imshow(obstacleMask); title('Clean obstacles')

%% Q3 | Computer Vision Toolbox
% Measure the components and report the largest one. Annotate the RGB
% image using insertObjectAnnotation and display it.
% Answer Q3: Why use foreground area instead of box area?

%% Q4 | LiDAR and point clouds
clouds = cell(n,1); kept = zeros(n,1); removed = zeros(n,1);
for k = 1:n
    T = readtable(fullfile(D,sprintf('site_%s_xyz.csv',char(Site(k)))));
    % Store finite rows as an N-by-3 matrix in clouds{k}.
    % Fill kept(k) and removed(k).
end
disp(table(Site,kept,removed))

%% Q4 continued | Display one scan
% Display Site B with pointCloud and pcshow. Label axes in metres.

%% Q5 | Terrain geometry
coeff = nan(n,3); Slope_deg = nan(n,1); Roughness_m = nan(n,1);
for k = 1:n
    P = clouds{k};
    % Fill coeff(k,:) = [a b c], Slope_deg(k) and Roughness_m(k).
end
disp(coeff); disp(table(Site,Slope_deg,Roughness_m))
% Answer Q5: Compare two sites. Why might an inlier-only RMS differ?

%% Q6 | Integration
[U,V] = meshgrid(1:W,1:H);
Obstacle_pct = nan(n,1); Restricted_pct = nan(n,1); worldCoords = nan(n,3);
for k = 1:n
    u = centers(k,1); v = centers(k,2);
    % Compute the circular ROI, both percentages and worldCoords(k,:).
end
metrics = [Slope_deg Roughness_m Obstacle_pct Restricted_pct];

%% Q7 | Decision and tests
% Complete chooseSite at the bottom, then call it for the base case.
% Outputs in order: isSafe, Score, selectedSite, landingTarget.
% Compare the slope-priority case. Test an all-restricted copy.
% Answer Q7: Explain the winners and every rejection using numbers.
X_m = worldCoords(:,1); Y_m = worldCoords(:,2); Z_m = worldCoords(:,3);
results = table(Site,Slope_deg,Roughness_m,Obstacle_pct,Restricted_pct, ...
    X_m,Y_m,Z_m,isSafe,Score);
disp(results); disp(selectedSite); disp(landingTarget)

%% Q8 | Decision map and local exports
figure('Name','Decision'); imshow(I); hold on
visboundaries(restricted,'Color','m');
for k = 1:n
    % Set col to 'g' for selected, 'c' for other eligible, 'r' otherwise.
    viscircles(centers(k,:),radius,'Color',col,'LineWidth',1.5);
    text(centers(k,1),centers(k,2),char(Site(k)),'Color','k','FontWeight','bold')
end
title('Green: chosen | Cyan: eligible | Red: rejected | Magenta: restricted')
out = fullfile(root,'outputs'); if ~isfolder(out), mkdir(out); end
exportgraphics(gcf,fullfile(out,'landing_decision.png'),'Resolution',150)
writetable(results,fullfile(out,'landing_results.csv'))
save(fullfile(out,'week2_mission_output.mat'),'selectedSite','landingTarget', ...
    'worldCoords','results','obstacleMask','restricted','resolution','H','W')

%% Local function | Complete for Q7
function [ok,score,site,target] = chooseSite(m,xyz,names,w)
% m columns: slope, roughness, obstacle %, restricted %. w is 3-by-1.
% Implement the limits, score and fallback here.
end

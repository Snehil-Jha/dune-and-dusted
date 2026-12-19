%% MATLAB | Dune & Dusted     Week 2     Operation Safe Landing

% Name(s) and roll number(s): Deeksha N Nagar: 25B1836
%                             Snehil Jha     : 25B1828
% Team ID: Crazy Cat-o-holics
% Put this script beside the data folder. Run the whole file.

clear; close all; clc
 
% the original was not working for one of our team members, so modified it
% root = fileparts(mfilename('fullpath'));
root = pwd; 
D    = fullfile(root,'data');
M    = load(fullfile(D,'landing_zones.mat'));
 
Site       = string(M.siteNames(:));
n          = numel(Site);
centers    = M.centers;
radius     = M.radius;
resolution = M.resolution;
 
I          = imread(fullfile(D,'arrakis_overhead.png'));
restricted = imread(fullfile(D,'restricted_regions.png')) > 0;
[H,W,channels] = size(I);
assert(H==M.H && W==M.W && channels==3 && isequal(size(restricted),[H W]))
 
 
%% Q1 | Understanding digital images
% Show image size and class. Read the first site centre as RGB.
% Create G (normalised grayscale double) and display its range.
% Answer Q1: Why reverse [u v] for indexing?

fprintf('Image size: %d x %d x %d | Class: %s\n', H, W, channels, class(I));
 
u1   = round(centers(1,1));
v1   = round(centers(1,2));
rgb1 = squeeze(I(v1,u1,:))';
fprintf('Site %s centre [u v] = [%d %d], RGB = [%d %d %d]\n', ...
    char(Site(1)), u1, v1, rgb1);
 
G = im2double(im2gray(I));      % double in [0,1]; I stays as the RGB original
fprintf('G class: %s | min = %.4f, max = %.4f\n', ...
    class(G), min(G(:)), max(G(:)));
 
% Answer Q1:
% The site coordinate [u v] is [column row]: u runs left to right and v runs top to bottom. MATLAB indexes arrays as (row, column),
% so the pixel at [u v] is I(v,u,:), which reverses the order.
 
 
%% Q2 | Image Processing Toolbox
% Define F, raw, level, autoMask and obstacleMask. Print both counts
% and the number of pixels where raw and autoMask disagree.
% Answer Q2: Explain your filter choice and the threshold comparison.

F            = medfilt2(G,[3 3],'symmetric');   % 3x3 median, symmetric padding
raw          = F < 0.40;                        % manual threshold (dark pixels)
level        = graythresh(F);                   % Otsu threshold
autoMask     = F < level;
obstacleMask = bwareaopen(raw,30,8);            % cleaned manual mask, used below
 
fprintf('Otsu threshold: %.4f\n', level)
fprintf('raw vs autoMask disagree on %d pixels\n', nnz(raw ~= autoMask))
fprintf('Foreground pixels: raw = %d, autoMask = %d, cleaned = %d\n', ...
    nnz(raw), nnz(autoMask), nnz(obstacleMask))

figure('Name','Image processing')
subplot(2,2,1); imshow(G);            title('Grayscale')
subplot(2,2,2); imhist(F); xline(0.40,'r'); xline(level,'b'); title('Filtered histogram')
subplot(2,2,3); imshow(raw);          title('Manual threshold')
subplot(2,2,4); imshow(obstacleMask); title('Clean obstacles')

% Answer Q2:
% The image has isolated bright and dark noise pixels (those different color dots). A median filter replaces each pixel by its neighborhood
% median, so it removes such outliers while keeping rock edges sharper than Gaussian smoothing. In the filtered histogram, a small 
% dark peak and a large bright peak are separated by a valley. The fixed 0.40 cut and Otsu's level sit at different places
% in that valley; the disagreement count shows how many pixels that difference changes.
 

%% Q3 | Computer Vision Toolbox
% Measure the components and report the largest one. Annotate the RGB
% image using insertObjectAnnotation and display it.
% Answer Q3: Why use foreground area instead of box area?

cc        = bwconncomp(obstacleMask,8);
stats     = regionprops(cc,'Area','BoundingBox','Centroid');
annotated = I;
fprintf('8-connected objects: %d\n', cc.NumObjects)
 
if ~isempty(stats)
    [largestArea,iMax] = max([stats.Area]);
    bb = stats(iMax).BoundingBox;
    fprintf(['Largest: area %d px = %.4f m^2 | centroid [u v] = [%.2f %.2f]' ...
        ' | bbox [x y width height] = [%.1f %.1f %.1f %.1f]\n'], ...
        largestArea, largestArea*resolution^2, stats(iMax).Centroid, bb)
 
    lbl       = compose("#%d",(1:numel(stats))');
    annotated = insertObjectAnnotation(I,'rectangle', ...
        vertcat(stats.BoundingBox), lbl, 'Color','yellow','TextColor','black');
end
 
figure('Name','Annotated obstacles')
imshow(annotated); title('Detected obstacles')
 
% Answer Q3:
% A bounding box is an axis-aligned rectangle around the object. For round, slanted or irregular obstacles it also contains background
% pixels, so its area is larger than the obstacle's true foreground area.
 
 
%% Q4 | LiDAR and point clouds (sites in metadata order)
clouds  = cell(n,1);
kept    = zeros(n,1);
removed = zeros(n,1);
 
for k = 1:n
    T     = readtable(fullfile(D,sprintf('site_%s_xyz.csv',char(Site(k)))));
    % Store finite rows as an N-by-3 matrix in clouds{k}.
    % Fill kept(k) and removed(k).
    names = lower(string(T.Properties.VariableNames));
    if all(ismember(["x","y","z"],names))
        P = [T{:,find(names=="x",1)}, T{:,find(names=="y",1)}, ...
             T{:,find(names=="z",1)}];
    else
        assert(width(T) >= 3,'CSV needs x, y, z columns')
        P = T{:,1:3};
    end
    good       = all(isfinite(P),2);
    clouds{k}  = P(good,:);                     % N-by-3 cleaned scan
    kept(k)    = nnz(good);
    removed(k) = nnz(~good);
end
disp(table(Site,kept,removed))
 
 
%% Q4 continued | Display one scan
% Display Site B with pointCloud and pcshow. Label axes in metres.

kB = find(upper(Site)=="B" | upper(Site)=="SITE B", 1);
assert(~isempty(kB),'Site B not found in siteNames')
 
figure('Name','Site B scan')
pcshow(pointCloud(clouds{kB}))
xlabel('X (m)'); ylabel('Y (m)'); zlabel('Z (m)')
title('Site B LiDAR point cloud')
 
 
%% Q5 | Terrain geometry
inlierTol   = 0.05;     % m, used only for the inlier comparison below
coeff       = nan(n,3);
Slope_deg   = nan(n,1);
Roughness_m = nan(n,1);
InlierRMS_m = nan(n,1);
 
for k = 1:n
    P = clouds{k};
    % Fill coeff(k,:) = [a b c], Slope_deg(k) and Roughness_m(k).
    A = [P(:,1), P(:,2), ones(size(P,1),1)];
    c = A \ P(:,3);                                  % OLS: z = a*x + b*y + c
 
    coeff(k,:)     = c';
    Slope_deg(k)   = atand(hypot(c(1),c(2)));
    Roughness_m(k) = sqrt(mean((P(:,3) - A*c).^2));  % vertical residuals, full scan
 
    try   % comparison only; not the reported roughness
        [~,inl] = pcfitplane(pointCloud(P),inlierTol);
        InlierRMS_m(k) = sqrt(mean((P(inl,3) - A(inl,:)*c).^2));
    catch
    end
end
coeff_a = coeff(:, 1); coeff_b = coeff(:, 2); coeff_c = coeff(:, 3);
disp(table(Site, coeff_a, coeff_b, coeff_c,Slope_deg,Roughness_m,InlierRMS_m))

[~,iSS] = max(Slope_deg ./ Roughness_m);   % steep relative to its roughness
[~,iFR] = min(Slope_deg ./ Roughness_m);   % flat relative to its roughness
fprintf('Steep, smooth:    Site %s (slope %.2f deg, RMS %.3f m)\n', ...
    char(Site(iSS)), Slope_deg(iSS), Roughness_m(iSS))
fprintf('Flatter, rougher: Site %s (slope %.2f deg, RMS %.3f m)\n', ...
    char(Site(iFR)), Slope_deg(iFR), Roughness_m(iFR))
 
% Answer Q5: Compare two sites. Why might an inlier-only RMS differ?
% Steep, smooth: Site B (slope 10.20 deg, RMS 0.046 m)
% Flatter, rougher: Site D (slope 1.70 deg, RMS 0.181 m)
% Slope is the tilt of the fitted plane; RMS roughness is the scatter about it,
% so a site can be steep yet smooth, or flat yet rough. A robust fit that keeps
% only inliers would drop rocks, pits and spikes, so the reported roughness
% would be lower and could hide real hazards (the plane may also tilt less).
 
 
%% Q6 | Integration
[U,V]          = meshgrid(1:W,1:H);
Obstacle_pct   = nan(n,1);
Restricted_pct = nan(n,1);
worldCoords    = nan(n,3);
 
for k = 1:n
    u = centers(k,1);
    v = centers(k,2);
    r = radius(min(k,numel(radius)));
    roi = (U-u).^2 + (V-v).^2 <= r^2;                % includes the boundary
 
    Obstacle_pct(k)   = 100*nnz(obstacleMask & roi)/nnz(roi);
    Restricted_pct(k) = 100*nnz(restricted & roi)/nnz(roi);
 
    X = (u-1)*resolution;                            % origin: bottom-left pixel centre
    Y = (H-v)*resolution;
    Z = coeff(k,1)*X + coeff(k,2)*Y + coeff(k,3);    % fitted plane at (X,Y)
    worldCoords(k,:) = [X Y Z];
 
    % Sanity check: these two should be close
    fprintf('Site %s: world XY = (%.2f, %.2f) m | scan mean XY = (%.2f, %.2f) m\n', ...
        char(Site(k)), X, Y, mean(clouds{k}(:,1:2),1))
end
metrics = [Slope_deg Roughness_m Obstacle_pct Restricted_pct];
 
 
%% Q7 | Decision and tests
% Complete chooseSite at the bottom, then call it for the base case.
% Outputs in order: isSafe, Score, selectedSite, landingTarget.
% Compare the slope-priority case. Test an all-restricted copy.
% Answer Q7: Explain the winners and every rejection using numbers.

wEqual = [1; 1; 1]/3;
wSlope = [0.6; 0.2; 0.2];
 
[isSafe,Score,selectedSite,landingTarget] = ...
    chooseSite(metrics,worldCoords,Site,wEqual);
[~,ScoreS,siteS] = chooseSite(metrics,worldCoords,Site,wSlope);
 
disp(table(Site,Score,ScoreS,'VariableNames',{'Site','Score_equal','Score_slope06'}))
fprintf('Equal-weight winner: %s | slope-priority winner: %s\n', ...
    char(selectedSite), char(siteS))
 
% Failed limits for every site
lim      = siteLimits();
limNames = ["slope (deg)","RMS roughness (m)","obstacle %","restricted %"];
for k = 1:n
    bad = find(~(metrics(k,:) <= lim));
    for j = bad
        fprintf('Site %s fails %s: %.4f (limit %.4g)\n', ...
            char(Site(k)), char(limNames(j)), metrics(k,j), lim(j))
    end
    if isempty(bad) && isSafe(k)
        fprintf('Site %s passes every limit\n', char(Site(k)))
    end
end
 
% Answer Q7:
% Only A and C pass all limits. Equal weights pick C (J = 0.396 vs 0.567 for A),
% since C has lower roughness (0.040 vs 0.088 m) and fewer obstacles (1.10 vs
% 4.07 %). With weights [0.6 0.2 0.2] slope dominates, so the flatter A wins
% (0.460 vs 0.517): A is flatter, C is smoother with fewer obstacles.
% Site B fails slope (10.199 > 8 deg). Site D fails roughness (0.181 > 0.15 m),
% obstacles (10.066 > 5 %) and restricted overlap (18.135 > 0 %).
 
% Failure test: restricted overlap 1 % at every site
metricsFail = metrics;
metricsFail(:,4) = 1;
[okF,~,siteF,targetF] = chooseSite(metricsFail,worldCoords,Site,wEqual);
assert(~any(okF) && siteF=="NONE" && isempty(targetF), ...
    'Failure test did not return NONE and []')
disp('Failure test passed: "NONE" and empty target.')
 
X_m = worldCoords(:,1);
Y_m = worldCoords(:,2);
Z_m = worldCoords(:,3);
results = table(Site,Slope_deg,Roughness_m,Obstacle_pct,Restricted_pct, ...
    X_m,Y_m,Z_m,isSafe,Score);
disp(results); disp(selectedSite); disp(landingTarget)
 
 
%% Q8 | Decision map and local exports
figure('Name','Decision'); imshow(I); hold on
visboundaries(restricted,'Color','m');
for k = 1:n
    if Site(k) == selectedSite
        col = 'g';
    elseif isSafe(k)
        col = 'c';
    else
        col = 'r';
    end
    viscircles(centers(k,:),radius(min(k,numel(radius))), ...
        'Color',col,'LineWidth',1.5);
    text(centers(k,1),centers(k,2),char(Site(k)), ...
        'Color','k','FontWeight','bold')
end
title('Green: chosen | Cyan: eligible | Red: rejected | Magenta: restricted')
 
out = fullfile(root,'outputs');
if ~isfolder(out), mkdir(out); end
exportgraphics(gcf,fullfile(out,'landing_decision.png'),'Resolution',150)
writetable(results,fullfile(out,'landing_results.csv'))
save(fullfile(out,'week2_mission_output.mat'),'selectedSite','landingTarget', ...
    'worldCoords','results','obstacleMask','restricted','resolution','H','W')
 
 
%% Local function | Complete for Q7
function [ok,score,site,target] = chooseSite(m,xyz,names,w)
% m columns: slope, roughness, obstacle %, restricted %. w is 3-by-1.
% Lower score is better; rejected sites get Inf; ties go to metadata order.
lim = siteLimits();
w   = w(:);
 
valid = all(isfinite(m),2) & all(isfinite(xyz),2) & all(m >= 0,2);
ok    = valid & all(m <= lim,2);        % restricted limit is 0, so exactly 0 %
 
J = (m(:,1)/lim(1))*w(1) + (m(:,2)/lim(2))*w(2) + (m(:,3)/lim(3))*w(3);
score     = inf(size(m,1),1);
score(ok) = J(ok);
 
if any(ok)
    [~,best] = min(score);              % first minimum = metadata-order tie-break
    site   = names(best);
    target = xyz(best,:);               % 1-by-3 row, metres
else
    site   = "NONE";
    target = [];
end
end
 
function lim = siteLimits()
% slope (deg), RMS vertical roughness (m), obstacle coverage (%), restricted (%)
lim = [8 0.15 5 0];
end
 

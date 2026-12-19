%% pix2pix: kc forecasts, errors and figures
% Run with
%
%   publish('pix2pix.m')
%
% MATLAB then runs every section below and writes a step-by-step report
% with the code, the printed results and the figures:
% html/pix2pix.html (open it in a web browser). Running pix2pix in the
% Command Window does the same without the report.
%
% Everything needed is in the repository: the code (matlab/), the 2024
% weights (weights/) and two example files. It runs as delivered.
%
% Part A uses one time series (the SIRTA pixel, all of 2024): forecasts,
% then RMSE, MAE, MBE and NICE versus horizon.
% Part B uses full maps (256 x 256 pixels, two days): forecast maps are
% compared with the measured maps, with the same errors plus the gamma
% index.
%
% Four methods: persistence, BLEND-LS, CLIPER and ELM.

%% 1. Settings
series_file = 'kc_sirta.mat';    % part A: one or more pixels, a whole year
maps_file   = 'kc_maps.mat';     % part B: all 65536 pixels, a few days
weights     = 'weights';         % folder with the 2024 weights
hz          = 15;                % horizon for the series plots, minutes (15, 30, ..., 360)
dta         = 2;                 % gamma: distance criterion, pixels (1 pixel = 2.5 km)
dI          = 0.1;               % gamma: kc criterion (0.1 = 10 % of a clear sky)
addpath('matlab')

%% 2. The weights
% Three parts, read by forecast through load_weights:
%
%   weights/elm.mat          ELM, one model for all pixels: seed of the
%                            random hidden layer, ridge output weights
%   weights/cliper.mat       CLIPER, rho and mean, 24 x 65536
%   weights/blend_ls/        BLEND-LS, 128 files of 512 pixels, lambda
%                            (96 quarter hours x 24 horizons x 512 pixels)
%
% The ELM hidden layer is not stored: elm_layer rebuilds it exactly from
% the seed (same numbers on any machine).
need = fullfile(weights, {'elm.mat'; 'cliper.mat'; 'blend_ls'});
for n = 1:numel(need)
    assert(exist(need{n}, 'file') > 0, 'missing: %s (clone the whole repository)', need{n});
end
E = load(fullfile(weights, 'elm.mat'));
nh = size(E.beta, 1);
fprintf('ELM: seed %d, %d hidden units, 100 inputs, 24 outputs, ridge lambda %g\n', E.seed, nh, E.lambda);
fprintf('     %d random weights rebuilt from the seed, %d output weights fitted\n', 101 * nh, numel(E.beta));

%% A1. Data format: one time series
% A series file holds three variables:
%
%   kc     : T x P single, measured clear-sky index, one row per 15-min
%            step from 1 January 00:00 UTC (T = 35136 in 2024), one column
%            per pixel; NaN where there is no measurement (night, gaps)
%   year   : the year (2024)
%   pixels : 1 x P pixel numbers, p = 256*(row - 1) + col, row 1 = north,
%            col 1 = west; the SIRTA is p = 32897 (row 129, col 129)
%
% Any other pixel or set of pixels works the same way (P columns).
S = load(series_file);
kc = S.kc; year = S.year; pixels = S.pixels;
fprintf('%s: kc %d x %d, year %d, pixels %s\n', series_file, size(kc), year, mat2str(pixels));
t = datetime(year, 1, 1) + minutes(15 * (0:size(kc, 1) - 1))';
k = find(t >= datetime(year, 7, 15, 3, 0, 0) & t <= datetime(year, 7, 15, 21, 0, 0));
k = k(1:4:end);                                % one value per hour, 15 July
disp(table(t(k), kc(k, 1), 'VariableNames', {'time_UTC', 'kc'}))
new_figure([100 100 900 300]);
plot(t, kc(:, 1), '.', 'MarkerSize', 2); grid on; box off; ylabel('k_c'); ylim([0 1.2])
title(sprintf('%s: pixel %d, %d (NaN at night)', series_file, pixels(1), year), 'Interpreter', 'none')

%% A2. Inputs
% Fixed rules of the study:
%
% * forecasts are made at every round UTC hour, day and night;
% * at night (solar elevation <= 2 degrees) a missing kc is set to 1 in
%   the model inputs;
% * a target is scored only if kc is measured and the solar elevation is
%   at least 5 degrees.
D = prepare_inputs(kc, year, pixels);
fprintf('missing kc in daytime (elevation > 2 deg): %.2f %%\n', ...
    100 * mean(isnan(D.kc_input(D.elevation > 2))));

%% A3. Forecasts
% Four methods, 24 horizons from +15 min to +6 h, at every round hour of
% the year (no forecast during the first 24 h: history needed).
tic
F = forecast(D, weights);
fprintf('%d origins x 24 horizons x %d pixels in %.0f s\n', numel(F.time), numel(pixels), toc);
names = ["Persistence", "BLEND-LS", "CLIPER", "ELM"];
c = method_colors();

%% A4. Errors versus horizon
% RMSE, MAE, MBE, NICE^1..3 and NICE^Sigma, scored points pooled over the
% year. The solar elevation of each target is computed from the time and
% the pixel position; only targets at elevation >= 5 degrees are scored.
% NICE compares each method with persistence on the same points
% (below 1: better than persistence).
[lat, lon] = pixel_grid();
R = metric(F.measured, F.pred, F.time, lat(pixels), lon(pixels));
plot_metric(R, F.horizon, names, c, sprintf('%s, %d', series_file, year))
fields = ["RMSE", "MAE", "MBE", "NICE1", "NICE2", "NICE3", "NICES"];
for h = [1 4 12 24]
    fprintf('\n+%d min (%d scored points)\n', F.horizon(h), R.n(h));
    for f = fields
        fprintf('  %-6s', f); fprintf(' %8.4f', R.(f)(h, :)); fprintf('\n');
    end
end
fprintf('  columns: %s\n', strjoin(names, ', '));

%% A5. One forecast, 24 steps of 15 min
% First pixel of the file, origin 15 July at 10:00 UTC.
j = 1;
i = find(abs(F.time - datenum(year, 7, 15, 10, 0, 0)) < 1e-6);
t = datetime(F.time(i) + F.horizon / 1440, 'ConvertFrom', 'datenum');
new_figure([100 100 900 380]); hold on
for m = 1:4
    plot(t, F.pred(i, :, j, m), '-', 'Color', c(m, :), 'LineWidth', 1.6 + 0.8 * (m == 4))
end
plot(t, F.measured(i, :, j), '-o', 'Color', measured_color(), 'LineWidth', 2.5, 'MarkerSize', 4, 'MarkerFaceColor', measured_color())
ylabel('k_c'); ylim([0 1.15]); grid on; box off
legend([names, "Measured"], 'Location', 'eastoutside', 'Box', 'off')
title(sprintf('Pixel %d, origin %s UTC', pixels(j), datestr(F.time(i), 'dd/mm/yyyy HH:MM')))

%% A6. Series at a fixed horizon
% Three days, horizon hz (section 1). Points outside the support (night,
% missing measurement) are not drawn.
h = find(F.horizon == hz);
t = datetime(F.time + hz / 1440, 'ConvertFrom', 'datenum');
k = t >= datetime(year, 7, 14) & t < datetime(year, 7, 17);
s = F.support(:, h, j);
new_figure([100 100 900 350]); hold on
for m = 1:4
    y = F.pred(:, h, j, m); y(~s) = NaN;
    plot(t(k), y(k), '-', 'Color', c(m, :), 'LineWidth', 1.4 + 0.8 * (m == 4))
end
y = F.measured(:, h, j); y(~s) = NaN;
plot(t(k), y(k), '-', 'Color', measured_color(), 'LineWidth', 2.5)
ylabel('k_c'); ylim([0 1.15]); grid on; box off
legend([names, "Measured"], 'Location', 'eastoutside', 'Box', 'off')
title(sprintf('Pixel %d, horizon +%d min', pixels(j), hz))

%% A7. Forecast against measurement
new_figure([100 100 1000 420]);
for a = 1:2
    m = [1 4]; m = m(a);
    subplot(1, 2, a)
    scatter(F.measured(s, h, j), F.pred(s, h, j, m), 6, c(m, :), 'filled', 'MarkerFaceAlpha', 0.25); hold on
    plot([0 1.1], [0 1.1], 'Color', [.4 .4 .4]); axis square; grid on; xlim([0 1.1]); ylim([0 1.1])
    xlabel('measured k_c'); ylabel('forecast k_c'); title(sprintf('%s, +%d min', names(m), hz))
end

%% B1. Data format: full maps
% A maps file holds three variables:
%
%   kc    : T x 65536 single, one row per 15-min step, one column per
%           pixel p (all pixels of the image, in the order p = 1..65536);
%           NaN where there is no measurement
%   start : datenum (UTC) of the first row
%   year  : the year
%
% Row k as a 256 x 256 image (north up, west left):
% reshape(kc(k, :), 256, 256)'.
% The example holds 14 and 15 July 2024: the 24 h of 14 July give the
% history needed to forecast 15 July.
B = load(maps_file);
fprintf('%s: kc %d x %d, from %s UTC, year %d\n', maps_file, size(B.kc), datestr(B.start, 'dd/mm/yyyy HH:MM'), B.year);
img = @(v) reshape(v, 256, 256)';

%% B2. Forecast maps, origin 15 July 10:00 UTC
% All 65536 pixels, the four methods, 24 horizons.
t0 = datetime(B.year, 7, 15, 10, 0, 0);
D2 = prepare_inputs(B.kc, B.year, 1:65536, B.start);
tic
F2 = forecast(D2, weights, 'start', t0, 'end', t0 + minutes(1));
fprintf('1 origin x 24 horizons x 65536 pixels in %.0f s\n', toc);

%% B3. Measured map and forecast map: errors and gamma
% map1: measured kc at the target time; map2: forecast of one method for
% that time. score_image gives RMSE, MAE, MBE over the scored pixels and
% the 2D gamma index with criteria dta pixels and dI in kc (section 1).
% Gamma at a pixel: smallest sqrt(d^2/dta^2 + dkc^2/dI^2) over the measured
% pixels around it; the pixel passes if gamma <= 1.
h2 = 4;                                       % +1 h
tt = t0 + minutes(F2.horizon(h2));
map1 = img(squeeze(F2.measured(1, h2, :)));
fprintf('target %s UTC (+%d min), dta = %g pixels, dI = %g\n', datestr(tt, 'dd/mm/yyyy HH:MM'), F2.horizon(h2), dta, dI);
fprintf('  %-12s %8s %8s %8s %8s %8s\n', 'method', 'RMSE', 'MAE', 'MBE', 'gamma', 'GPR');
for m = 1:4
    map2 = img(squeeze(F2.pred(1, h2, :, m)));
    Si = score_image(map1, map2, tt, dta, dI);
    fprintf('  %-12s %8.4f %8.4f %8.4f %8.4f %8.4f\n', names(m), Si.rmse, Si.mae, Si.mbe, Si.gamma_mean, Si.gpr);
    if m == 4, S4 = Si; m4 = map2; end
end
m4(~S4.support) = NaN; map1(~S4.support) = NaN;
new_figure([100 100 1300 380]); colormap(gray(256))
subplot(1, 3, 1); imagesc(map1, 'AlphaData', ~isnan(map1), [0 1.1]); axis image off
title(sprintf('map1: measured, %s UTC', datestr(tt, 'dd/mm HH:MM')))
subplot(1, 3, 2); imagesc(m4, 'AlphaData', ~isnan(m4), [0 1.1]); axis image off
title(sprintf('map2: ELM, +%d min', F2.horizon(h2)))
subplot(1, 3, 3); imagesc(S4.gamma <= 1, 'AlphaData', isfinite(S4.gamma)); axis image off
title(sprintf('ELM gamma <= 1 (white), GPR %.2f', S4.gpr))

%% B4. Maps: errors and gamma versus horizon (this origin)
% The same image-by-image scores for the 24 horizons of this origin.
G = nan(24, 4, 5);                             % horizon x method x (RMSE, MAE, MBE, gamma, GPR)
for h = 1:24
    tt = t0 + minutes(F2.horizon(h));
    map1 = img(squeeze(F2.measured(1, h, :)));
    for m = 1:4
        Si = score_image(map1, img(squeeze(F2.pred(1, h, :, m))), tt, dta, dI);
        G(h, m, :) = [Si.rmse, Si.mae, Si.mbe, Si.gamma_mean, Si.gpr];
    end
end
lab = ["RMSE (lower is better)", "MAE (lower is better)", "MBE (closer to 0 is better)", ...
    "Mean gamma (lower is better)", "Gamma passing rate (higher is better)"];
new_figure([100 100 1400 300]);
tiledlayout(1, 5, 'TileSpacing', 'compact', 'Padding', 'compact');
for q = 1:5
    nexttile; hold on
    for m = 1:4, plot(F2.horizon / 60, G(:, m, q), '-', 'Color', c(m, :), 'LineWidth', 1.6); end
    grid on; box off; xlim([0 6.1]); xticks([0.25 1:6]); xticklabels(["15'", string(1:6) + " h"])
    title(lab(q), 'FontWeight', 'normal')
end
legend(names, 'Box', 'off', 'Location', 'best')

%% Save
% F (part A) and F2 (part B) hold every forecast (see forecast.m for the
% fields), R the errors of part A, G those of part B.
save('pix2pix_results.mat', 'F', 'R', 'F2', 'G', '-v7.3')
disp('saved: pix2pix_results.mat')

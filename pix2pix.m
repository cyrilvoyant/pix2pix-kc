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
% As delivered, the script runs on kc_sirta.mat (the SIRTA pixel, 2024),
% which comes with the repository: you only need to unzip the weights.
% For your own data, change data_file in section 1 (format in README.md).

%% 1. Settings
data_file = 'kc_sirta.mat';      % kc (T x P), year, pixels (see README)
weights   = 'weights';           % folder with the 2024 weights
hz        = 15;                  % horizon for the series plots, minutes (15, 30, ..., 360)
addpath('matlab')

%% 2. Files read by the script
% The weights folder holds several files; they are read when needed by
% forecast (through load_weights), only for the pixels in the data:
%
%   weights/s1.mat           ELM S1, one model for all pixels
%   weights/s2.mat           ELM S2, one model for all pixels
%   weights/cliper.mat       CLIPER, rho and mean, 24 x 65536
%   weights/s3/              ELM S3, one model per pixel, 128 files of 512 pixels
%   weights/blend_ls/        BLEND-LS weights, 128 files of 512 pixels
%
% Pixel p is in the files whose name holds the range containing p, e.g.
% p = 32897 (SIRTA) is in s3_32769_33280.mat and blend_ls_32769_33280.mat.
% The data file holds kc, year and pixels.
assert(exist(data_file, 'file') > 0, 'missing data file: %s (set data_file in section 1)', data_file);
need = [fullfile(weights, {'s1.mat'; 's2.mat'; 'cliper.mat'}); fullfile(weights, {'s3'; 'blend_ls'})];
for n = 1:numel(need)
    assert(exist(need{n}, 'file') > 0, 'missing: %s. Unzip weights_2024_part1.zip and weights_2024_part2.zip in this folder (README, "What to put in the local folder")', need{n});
end
load(data_file, 'kc', 'year', 'pixels')
blocks = unique(floor((pixels(:)' - 1) / 512)) * 512 + 1;
for p0 = blocks
    f = {fullfile(weights, 's3', sprintf('s3_%05d_%05d.mat', p0, p0 + 511)), ...
         fullfile(weights, 'blend_ls', sprintf('blend_ls_%05d_%05d.mat', p0, p0 + 511))};
    for n = 1:2
        assert(exist(f{n}, 'file') > 0, 'missing: %s', f{n});
        fprintf('will read %s\n', f{n});
    end
end
fprintf('%s: %d steps of 15 min, %d pixels, year %d\n', data_file, size(kc, 1), numel(pixels), year);

%% 3. Inputs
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

%% 4. Forecasts
% Six methods, 24 horizons from +15 min to +6 h, at every round hour of
% the year (no forecast during the first 24 h: history needed).
tic
F = forecast(D, weights);
fprintf('%d origins x 24 horizons x %d pixels in %.0f s\n', numel(F.time), numel(pixels), toc);
names = ["Persistence", "BLEND-LS", "ELM S1", "ELM S2", "ELM S3", "CLIPER"];
c = method_colors();
styles = ["-", "-", "--", "-", "-", "-"];   % S1 dashed: at the SIRTA it is the same model as S3

%% 5. Errors
% RMSE, MAE, MBE, NICE^1..3, NICE^Sigma, and the gamma index when the
% pixels form a run of consecutive pixels on one image row. The solar
% elevation of each target is computed from the time and the pixel
% position; only targets at elevation >= 5 degrees are scored.
[lat, lon] = pixel_grid();
row_run = numel(pixels) >= 7 && all(diff(pixels) == 1) && ...
    floor((pixels(1) - 1) / 256) == floor((pixels(end) - 1) / 256);
R = metric(F.measured, F.pred, F.time, lat(pixels), lon(pixels), 'gamma', row_run);
plot_metric(R, F.horizon, names, c, sprintf('%d pixels, %d', numel(pixels), year), styles)
fields = ["RMSE", "MAE", "MBE", "NICES", "GAMMA", "GPR"];
for h = [1 4 12 24]
    fprintf('\n+%d min (%d scored points)\n', F.horizon(h), R.n(h));
    for f = fields
        if all(isnan(R.(f)(h, :))), continue, end
        fprintf('  %-6s', f); fprintf(' %8.4f', R.(f)(h, :)); fprintf('\n');
    end
end
fprintf('  columns: %s\n', strjoin(names, ', '));

%% 6. One forecast, 24 steps of 15 min
% Pixel: the SIRTA if it is in the data, otherwise the first pixel.
% Origin: 15 July at 10:00 UTC.
j = find(pixels == 32897, 1); if isempty(j), j = 1; end
i = find(abs(F.time - datenum(year, 7, 15, 10, 0, 0)) < 1e-6);
t = datetime(F.time(i) + F.horizon / 1440, 'ConvertFrom', 'datenum');
new_figure([100 100 900 380]); hold on
for m = 1:6
    plot(t, F.pred(i, :, j, m), styles(m), 'Color', c(m, :), 'LineWidth', 1.6 + 0.8 * (m == 3))
end
plot(t, F.measured(i, :, j), '-o', 'Color', measured_color(), 'LineWidth', 2.5, 'MarkerSize', 4, 'MarkerFaceColor', measured_color())
ylabel('k_c'); ylim([0 1.15]); grid on; box off
legend([names, "Measured"], 'Location', 'eastoutside', 'Box', 'off')
title(sprintf('Pixel %d, origin %s UTC', pixels(j), datestr(F.time(i), 'dd/mm/yyyy HH:MM')))

%% 7. Series at a fixed horizon
% Three days, horizon hz (section 1). Points outside the support (night,
% missing measurement) are not drawn.
h = find(F.horizon == hz);
t = datetime(F.time + hz / 1440, 'ConvertFrom', 'datenum');
k = t >= datetime(year, 7, 14) & t < datetime(year, 7, 17);
s = F.support(:, h, j);
new_figure([100 100 900 350]); hold on
for m = 1:6
    y = F.pred(:, h, j, m); y(~s) = NaN;
    plot(t(k), y(k), styles(m), 'Color', c(m, :), 'LineWidth', 1.4 + 0.8 * (m == 3))
end
y = F.measured(:, h, j); y(~s) = NaN;
plot(t(k), y(k), '-', 'Color', measured_color(), 'LineWidth', 2.5)
ylabel('k_c'); ylim([0 1.15]); grid on; box off
legend([names, "Measured"], 'Location', 'eastoutside', 'Box', 'off')
title(sprintf('Pixel %d, horizon +%d min', pixels(j), hz))

%% 8. Forecast against measurement
new_figure([100 100 1000 420])
for a = 1:2
    m = [1 5]; m = m(a);
    subplot(1, 2, a)
    scatter(F.measured(s, h, j), F.pred(s, h, j, m), 6, c(m, :), 'filled', 'MarkerFaceAlpha', 0.25); hold on
    plot([0 1.1], [0 1.1], 'Color', [.4 .4 .4]); axis square; grid on; xlim([0 1.1]); ylim([0 1.1])
    xlabel('measured k_c'); ylabel('forecast k_c'); title(sprintf('%s, +%d min', names(m), hz))
end

%% 9. Image of the row through one day
% Only when the pixels are consecutive pixels of one row: columns from
% west to east, rows = target times of 15 July.
if row_run
    t = datetime(F.time + hz / 1440, 'ConvertFrom', 'datenum');
    k = find(t >= datetime(year, 7, 15) & t < datetime(year, 7, 16));
    mes = squeeze(F.measured(k, h, :)); s3 = squeeze(F.pred(k, h, :, 5));
    s = squeeze(F.support(k, h, :)); mes(~s) = NaN; s3(~s) = NaN;
    col = mod(pixels - 1, 256) + 1;
    new_figure([100 100 1000 380]); colormap(gray(256))
    subplot(1, 2, 1); imagesc(col, 1:numel(k), mes, 'AlphaData', ~isnan(mes), [0 1.1]); title('Measured')
    subplot(1, 2, 2); imagesc(col, 1:numel(k), s3, 'AlphaData', ~isnan(s3), [0 1.1]); title(sprintf('ELM S3, +%d min', hz))
    for a = 1:2
        subplot(1, 2, a); xlabel('column (west to east)')
        yticks(1:3:numel(k)); yticklabels(string(t(k(1:3:end)), 'HH:mm'))
    end
    colorbar
else
    disp('pixels are not one run of a row: no row image')
end

%% 10. Save
% F holds every forecast (see forecast.m for the fields), R the errors.
save('pix2pix_results.mat', 'F', 'R', '-v7.3')
disp('saved: pix2pix_results.mat')

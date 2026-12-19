%% Example 4: chosen pixels, chosen period
% Pixels given by row and column, origins limited to one month, results
% written to a table.

addpath('../matlab')
weights = '../weights';
load('kc_my_pixels.mat')                   % kc (T x P, T = 35136 in 2024), year, pixels

%% Pixel numbers from rows and columns
% p = 256 (row - 1) + col, row 1 = north, column 1 = west.
% For instance a 3 x 3 box around the SIRTA:
[cc, rr] = meshgrid(128:130, 128:130);
box = 256 * (rr(:)' - 1) + cc(:)';
disp(box)
[lat, lon] = pixel_grid();                 % approximate centres of the pixels
fprintf('pixel %d: %.3f N, %.3f E\n', [pixels; lat(pixels); lon(pixels)]);

%% Forecast for June only
D = prepare_inputs(kc, year, pixels);
F = forecast(D, weights, 'start', datetime(year, 6, 1), 'end', datetime(year, 7, 1));

%% Table: one line per origin, horizon and pixel
[i, h, j] = ndgrid(1:numel(F.time), 1:24, 1:numel(pixels));
P = reshape(F.pred, [], 6);
T = table(datetime(F.time(i(:)), 'ConvertFrom', 'datenum'), F.horizon(h(:))', pixels(j(:))', ...
    F.measured(:), P(:, 1), P(:, 2), P(:, 3), P(:, 4), P(:, 5), P(:, 6), F.support(:), ...
    'VariableNames', ["origin_utc", "horizon_min", "pixel", "measured", F.methods, "scored"]);
head(T)
writetable(T, 'forecast_june.csv')

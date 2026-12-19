%% Example 2: one image row (256 pixels)
% Row 129, which crosses the SIRTA: pixels p = 32769 ... 33024.
% Input: kc (35040 x 256, columns in the order of pixels), year, pixels.

addpath('../matlab')
weights = '../weights';
load('kc_row129.mat')                      % kc, year, pixels

%% Forecast
tic
D = prepare_inputs(kc, year, pixels);
F = forecast(D, weights);
fprintf('forecast: %.0f s\n', toc);
names = ["Persistence", "BLEND-LS", "ELM S1", "ELM S2", "ELM S3", "CLIPER"];
c = method_colors();

%% Metrics, with the gamma index along the row
% Scored: targets with solar elevation >= 5 degrees and a measurement.
[lat, lon] = pixel_grid();
R = metric(F.measured, F.pred, F.time, lat(F.pixels), lon(F.pixels));
plot_metric(R, F.horizon, names, c, sprintf('Row 129, %d', year))

%% The row through one day, as an image
% Columns: the 256 pixels from west to east; rows: target times.
hz = 60; h = find(F.horizon == hz);
t = datetime(F.time + hz / 1440, 'ConvertFrom', 'datenum');
k = find(t >= datetime(year, 7, 15) & t < datetime(year, 7, 16));
mes = squeeze(F.measured(k, h, :)); s3 = squeeze(F.pred(k, h, :, 5));
s = squeeze(F.support(k, h, :)); mes(~s) = NaN; s3(~s) = NaN;
new_figure([100 100 1000 380]); colormap(gray(256))
subplot(1, 2, 1); imagesc(mes, 'AlphaData', ~isnan(mes), [0 1.1]); title('Measured')
subplot(1, 2, 2); imagesc(s3, 'AlphaData', ~isnan(s3), [0 1.1]); title(sprintf('ELM S3, +%d min', hz))
for a = 1:2
    subplot(1, 2, a); xlabel('column (west to east)'); xline(129, 'r:')
    yticks(1:3:numel(k)); yticklabels(string(t(k(1:3:end)), 'HH:mm'))
end
colorbar

%% Save the forecasts
% Results for later use (MATLAB file, about 1 GB for one row and one year).
save('forecast_row129.mat', '-struct', 'F', '-v7.3')

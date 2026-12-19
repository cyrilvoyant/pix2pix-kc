%% Example 5: score one forecast image against the measured image
% mes is the measured kc map at the target time, pred the forecast map for
% the same time. Both are 256 x 256 images (row 1 = north, column 1 = west).
%
% Here both come from example_3_map (forecast_map.mat). With your own maps,
% replace the three lines of section 1.

%% 1. The two images and the target time
addpath('../matlab')
load forecast_map.mat F                      % saved by example_3_map
h = 4;                                       % +1 h
m = 5;                                       % ELM S3 (see F.methods)
toimg = @(x) reshape(double(x), 256, 256)';  % pixel order p -> image
mes  = toimg(F.measured(1, h, :));
pred = toimg(F.pred(1, h, :, m));
t    = F.time(1) + F.horizon(h) / 1440;      % target time (datenum, UTC)

%% 2. Scores
S = score_image(mes, pred, t);
fprintf('%s, %s + %d min: %d pixels scored\n', F.methods(m), datestr(F.time(1), 'dd/mm/yyyy HH:MM'), F.horizon(h), S.n);
fprintf('RMSE %.3f   MAE %.3f   MBE %+.3f   (lower is better; MBE closer to 0 is better)\n', S.rmse, S.mae, S.mbe);
fprintf('mean gamma %.3f (lower is better)   gamma passing rate %.1f %% (higher is better)\n', S.gamma_mean, 100 * S.gpr);

%% 3. Figure: measured, forecast, gamma
new_figure([100 100 1200 380]);
tiledlayout(1, 3, 'TileSpacing', 'compact');
nexttile; imagesc(mes, [0 1.05]); axis image off; title('Measured kc'); colorbar
nexttile; imagesc(pred, [0 1.05]); axis image off; title("Forecast, " + F.methods(m), 'Interpreter', 'none'); colorbar
nexttile; imagesc(S.gamma, 'AlphaData', isfinite(S.gamma), [0 2]); axis image off
colormap(gca, [0.10 0.62 0.47; 0.85 0.33 0.10]); colorbar('Ticks', [0.5 1.5], 'TickLabels', {'pass', 'fail'})
title(sprintf('gamma <= 1: %.1f %% of pixels pass', 100 * S.gpr))

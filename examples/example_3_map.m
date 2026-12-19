%% Example 3: a full map
% Forecast of the whole 256 x 256 image from one origin. Only two days of
% data are needed: the day before (24 h of history) and the day itself.
% Input: kc (192 x 65536: 2 days of 15-min steps, all pixels in order
% p = 1 ... 65536), start (time of the first row, UTC), year.

addpath('../matlab')
weights = '../weights';
load('kc_map_2days.mat')                   % kc, start, year
pixels = 1:65536;

%% Forecast from 10:00 UTC on the second day
tic
D = prepare_inputs(kc, year, pixels, start);
t0 = floor(D.time(1)) + 1 + 10 / 24;
F = forecast(D, weights, 'start', t0, 'end', t0 + 1 / 48);
fprintf('forecast of %d pixels: %.0f s\n', numel(pixels), toc);

%% Measured map and ELM S3 at +3 h
h = find(F.horizon == 180);
toimg = @(x) reshape(double(x), 256, 256)';               % pixel order p -> image
s   = toimg(F.support(1, h, :));
mes = toimg(F.measured(1, h, :)); mes(~s) = NaN;
s3  = toimg(F.pred(1, h, :, 5));  s3(~s) = NaN;
new_figure([100 100 1150 360])
ax = subplot(1, 3, 1); imagesc(mes, 'AlphaData', s, [0 1.1]); axis image off; colormap(ax, gray); colorbar
hold on; plot(129, 129, 'r+'); title('Measured')
ax = subplot(1, 3, 2); imagesc(s3, 'AlphaData', s, [0 1.1]); axis image off; colormap(ax, gray); colorbar
hold on; plot(129, 129, 'r+'); title('ELM S3, +3 h')
ax = subplot(1, 3, 3); imagesc(s3 - mes, 'AlphaData', s, [-0.6 0.6]); axis image off; colorbar
colormap(ax, [linspace(0,1,128)' linspace(0,1,128)' ones(128,1); ones(128,1) linspace(1,0,128)' linspace(1,0,128)'])
title('Forecast - measured')
sgtitle(sprintf('Origin %s UTC', datestr(F.time(1), 'dd/mm/yyyy HH:MM')))

%% Scores of this map
% RMSE and 2D gamma index (2 pixels, 0.1 in kc) for each method.
names = ["Persistence", "BLEND-LS", "ELM S1", "ELM S2", "ELM S3", "CLIPER"];
v = toimg(F.valid(1, h, :)) > 0;
for m = 1:6
    p = toimg(F.pred(1, h, :, m));
    [gm, gp] = gamma_map(p, toimg(F.measured(1, h, :)), s > 0, v);
    fprintf('%-12s RMSE %.4f   mean gamma %.3f   gamma passing rate %.1f %%\n', names(m), ...
        sqrt(mean((p(s > 0) - mes(s > 0)).^2)), gm, 100 * gp);
end

%% Save for example 5
save('forecast_map.mat', 'F', '-v7.3')

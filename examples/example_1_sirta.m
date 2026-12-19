%% Example 1: forecasts at the SIRTA
% One pixel (the SIRTA, p = 32897), one year, all round UTC hours.
% Input: a file with the kc time series of this pixel, see README.
%   kc     : 35040 x 1 (35136 in a leap year), 15-min steps from 1 January 00:00 UTC
%   year   : the year
%   pixels : 32897

addpath('../matlab')
weights = '../weights';
load('../kc_sirta.mat')                    % kc, year, pixels (comes with the repository)

%% Prepare and forecast
D = prepare_inputs(kc, year, pixels);
F = forecast(D, weights);
names = ["Persistence", "BLEND-LS", "ELM S1", "ELM S2", "ELM S3", "CLIPER"];
c = method_colors();
fprintf('%d origins, %d scored points\n', numel(F.time), nnz(F.support));

%% One forecast, 24 steps of 15 min
% Origin 15 July at 10:00 UTC. At the SIRTA, S1 and S3 are the same model
% (S1 was fitted on this pixel), so S1 is dashed.
i = find(abs(F.time - datenum(year, 7, 15, 10, 0, 0)) < 1e-6);
t = datetime(F.time(i) + F.horizon / 1440, 'ConvertFrom', 'datenum');
styles = ["-", "-", "--", "-", "-", "-"];
new_figure([100 100 900 380]); hold on
for m = 1:6
    plot(t, F.pred(i, :, 1, m), styles(m), 'Color', c(m, :), 'LineWidth', 1.6 + 0.8 * (m == 3))
end
plot(t, F.measured(i, :, 1), '-o', 'Color', measured_color(), 'LineWidth', 2.5, 'MarkerSize', 4, 'MarkerFaceColor', measured_color())
ylabel('k_c'); ylim([0 1.15]); grid on; box off
legend([names, "Measured"], 'Location', 'eastoutside', 'Box', 'off')
title(sprintf('SIRTA, origin %s UTC', datestr(F.time(i), 'dd/mm/yyyy HH:MM')))

%% Fixed horizon: three days at +15 min
% Change hz to 60, 180 or 360 for other horizons. Points outside the
% support (night, missing measurement) are not drawn.
hz = 15; h = find(F.horizon == hz);
t = datetime(F.time + hz / 1440, 'ConvertFrom', 'datenum');
k = t >= datetime(year, 7, 14) & t < datetime(year, 7, 17);
s = F.support(:, h, 1);
new_figure([100 100 900 350]); hold on
for m = 1:6
    y = F.pred(:, h, 1, m); y(~s) = NaN;
    plot(t(k), y(k), styles(m), 'Color', c(m, :), 'LineWidth', 1.4)
end
y = F.measured(:, h, 1); y(~s) = NaN;
plot(t(k), y(k), '-', 'Color', measured_color(), 'LineWidth', 2.5)
ylabel('k_c'); ylim([0 1.15]); grid on; box off
legend([names, "Measured"], 'Location', 'eastoutside', 'Box', 'off')
title(sprintf('SIRTA, horizon +%d min', hz))

%% Scatter plot, ELM S3
new_figure([100 100 450 420])
scatter(F.measured(s, h, 1), F.pred(s, h, 1, 5), 6, c(5, :), 'filled', 'MarkerFaceAlpha', 0.25); hold on
plot([0 1.1], [0 1.1], 'Color', [.4 .4 .4]); axis square; grid on; xlim([0 1.1]); ylim([0 1.1])
xlabel('measured k_c'); ylabel('forecast k_c (ELM S3)'); title(sprintf('SIRTA, +%d min', hz))

%% Errors versus horizon
% metric computes the solar elevation at each target and scores only the
% points with elevation >= 5 degrees. One pixel: no gamma index (it needs
% neighbours).
[lat, lon] = pixel_grid();
R = metric(F.measured, F.pred, F.time, lat(F.pixels), lon(F.pixels));
plot_metric(R, F.horizon, names, c, sprintf('SIRTA, %d', year), styles)
T = array2table(round([R.RMSE(24, :); R.MAE(24, :); R.MBE(24, :); R.NICES(24, :)], 4), ...
    'VariableNames', cellstr(names), 'RowNames', {'RMSE', 'MAE', 'MBE', 'NICE_Sigma'});
disp('At +6 h:'), disp(T)

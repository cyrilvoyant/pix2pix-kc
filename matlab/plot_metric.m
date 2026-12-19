function plot_metric(R, horizon_min, names, colors, title_text, styles)
%PLOT_METRIC  The metrics of metric() versus horizon, one panel per metric.
%   R : output of metric; horizon_min : horizons in minutes (1 x H); names : method names;
%   colors : M x 3 (optional); title_text : text; styles (optional) : line style per method ("-", "--").
%   The gamma panels appear only when the gamma was computed.
if nargin < 4 || isempty(colors), colors = method_colors(numel(names)); end
if nargin < 5, title_text = ''; end
if nargin < 6, styles = repmat("-", 1, numel(names)); end
fields = ["RMSE", "MAE", "MBE", "NICE1", "NICE2", "NICE3", "NICES", "GAMMA", "GPR"];
labels = ["RMSE (lower is better)", "MAE (lower is better)", "MBE (closer to 0 is better)", ...
    "NICE^1 (lower is better)", "NICE^2 (lower is better)", "NICE^3 (lower is better)", ...
    "NICE^{\Sigma} (lower is better)", "Mean gamma (lower is better)", ...
    "Gamma passing rate, % (higher is better)"];
keep = false(size(fields));
for c = 1:numel(fields), keep(c) = any(isfinite(R.(fields(c))), 'all'); end
fields = fields(keep); labels = labels(keep);
nt = numel(fields); nl = ceil((nt + 1) / 4);
new_figure([100 100 1400 300 * nl]);
t = tiledlayout(nl, 4, 'TileSpacing', 'compact', 'Padding', 'compact');
x = horizon_min(:) / 60;
for c = 1:nt
    nexttile; hold on
    Y = R.(fields(c)); if fields(c) == "GPR", Y = 100 * Y; end
    for m = 1:numel(names)
        plot(x, Y(:, m), styles(m), 'Color', colors(m, :), 'LineWidth', 1.6 + 0.8 * (styles(m) == "--"), ...
            'DisplayName', names(m))
    end
    if fields(c) == "MBE", yline(0, 'Color', [.5 .5 .5], 'HandleVisibility', 'off'); end
    if startsWith(fields(c), "NICE"), yline(1, ':', 'persistence', 'Color', [.4 .4 .4], ...
            'HandleVisibility', 'off', 'LabelHorizontalAlignment', 'left', 'FontSize', 8); end
    grid on; box off; xlim([0 6.1]); xticks([0.25 1:6]); xticklabels(["15'", string(1:6) + " h"])
    title(labels(c), 'FontWeight', 'normal', 'Interpreter', 'tex')
end
lg = legend(names, 'Box', 'off', 'FontSize', 11); lg.Layout.Tile = nt + 1;   % legend in the next panel
title(t, title_text, 'FontWeight', 'bold'); xlabel(t, 'Forecast horizon (24 steps of 15 min)')
end

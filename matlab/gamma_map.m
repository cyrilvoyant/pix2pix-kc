function [gmean, gpr, g] = gamma_map(pred, mes, support, valid, dta, dI)
%GAMMA_MAP  2D gamma index of one forecast map against the measured map.
%   [gmean, gpr, g] = gamma_map(pred, mes, support, valid, dta, dI)
%   pred, mes : 256 x 256 maps (or 1 x 65536 vectors in pixel order p)
%   support   : pixels to score (measured, elevation >= 5 deg, forecast available)
%   valid     : measured pixels usable as neighbours (default or []: support)
%   dta       : distance criterion in pixels (default 2)
%   dI        : kc criterion (default 0.1, i.e. 10 % of a clear sky)
%   Neighbours within a disc of radius r = ceil(1.5 dta) pixels (3 for the
%   default), r-pixel border excluded. gmean: mean gamma; gpr: gamma passing
%   rate, share of gamma <= 1; g: map of gamma without the border.
if nargin < 4 || isempty(valid), valid = support; end
if nargin < 5 || isempty(dta), dta = 2; end
if nargin < 6 || isempty(dI), dI = 0.1; end
toimg = @(x) reshape(double(x), 256, 256)';                 % pixel order p -> image (row, col)
if isvector(pred), pred = toimg(pred); mes = toimg(mes); support = toimg(support) > 0; valid = toimg(valid) > 0; end
r = ceil(1.5 * dta); in = r+1:256-r; m = numel(in);
c = double(pred(in, in));
ref = double(mes); ref(~valid) = NaN;
best = inf(m);
for i = -r:r
    for j = -r:r
        d2 = i^2 + j^2;
        if d2 <= r^2
            best = min(best, d2 / dta^2 + ((c - ref(in+i, in+j)) / dI).^2, 'omitnan');
        end
    end
end
g = sqrt(best);
g(~(support(in, in) & isfinite(c))) = NaN;
gmean = mean(g(:), 'omitnan');
gpr = mean(g(isfinite(g)) <= 1);
end

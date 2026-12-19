function [gmean, gpr, g] = gamma_map(pred, mes, support, valid)
%GAMMA_MAP  2D gamma index of one forecast map against the measured map.
%   pred, mes : 256 x 256 maps (or 1 x 65536 vectors in pixel order p)
%   support   : pixels to score (measured, elevation >= 5 deg, forecast available)
%   valid     : measured pixels usable as neighbours (default: support)
%   Criteria 2 pixels and 0.1 in kc, neighbours within a disc of radius 3 pixels,
%   3-pixel border excluded. gmean: mean gamma; gpr: share of gamma <= 1; g: 250 x 250 map.
if nargin < 4, valid = support; end
toimg = @(x) reshape(double(x), 256, 256)';                 % pixel order p -> image (row, col)
if isvector(pred), pred = toimg(pred); mes = toimg(mes); support = toimg(support) > 0; valid = toimg(valid) > 0; end
c = double(pred(4:253, 4:253));
ref = double(mes); ref(~valid) = NaN;
best = inf(250);
for i = -3:3
    for j = -3:3
        d2 = i^2 + j^2;
        if d2 <= 9
            best = min(best, d2 / 4 + ((c - ref(4+i:253+i, 4+j:253+j)) / 0.1).^2, 'omitnan');
        end
    end
end
g = sqrt(best);
g(~(support(4:253, 4:253) & isfinite(c))) = NaN;
gmean = mean(g(:), 'omitnan');
gpr = mean(g(isfinite(g)) <= 1);
end

function [gmean, gpr, g] = gamma_index(mes, pred, dta, dI)
%GAMMA_INDEX  Indice gamma 2D d'une image prévue face à l'image mesurée.
%   [gmean, gpr, g] = gamma_index(mes, pred)            dta = 2 pixels, dI = 0,1
%   [gmean, gpr, g] = gamma_index(mes, pred, dta, dI)
%   mes, pred : images 256 x 256 au même instant (NaN : pixel non noté ; dans mes, NaN
%               exclut aussi le pixel des voisins)
%   gamma(r) = min sur r' de sqrt(|r - r'|^2 / dta^2 + (pred(r) - mes(r'))^2 / dI^2), pour les
%   r' à au plus ceil(1,5 dta) pixels de r ; une bordure de cette largeur est exclue.
%   gmean : gamma moyen (lower is better) ; gpr : gamma passing rate, part des gamma <= 1
%   (higher is better) ; g : image des gamma sans la bordure.
if nargin < 3, dta = 2; end
if nargin < 4, dI = 0.1; end
mes = double(mes); pred = double(pred);
r = ceil(1.5 * dta); in = r+1:size(mes, 1)-r; jn = r+1:size(mes, 2)-r;
c = pred(in, jn);
best = inf(size(c));
for i = -r:r
    for j = -r:r
        if i^2 + j^2 <= r^2
            best = min(best, (i^2 + j^2) / dta^2 + ((c - mes(in+i, jn+j)) / dI).^2, 'omitnan');
        end
    end
end
g = sqrt(best);
g(isnan(mes(in, jn)) | isnan(c)) = NaN;
gmean = mean(g(:), 'omitnan');
gpr = mean(g(isfinite(g)) <= 1);
end

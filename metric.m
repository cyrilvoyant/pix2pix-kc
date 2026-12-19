function S = metric(mes, pred, pers)
%METRIC  Erreurs d'une prévision à un horizon : RMSE, MAE, MBE et NICE.
%   S = metric(mes, pred)         mes, pred : vecteurs de même taille (mesure, prévision)
%   S = metric(mes, pred, pers)   pers : persistance aux mêmes points, pour le NICE
%   Les points où une valeur manque (NaN) sont ignorés. e = pred - mes.
%   S.n     nombre de points
%   S.rmse  sqrt(moyenne e^2)                          lower is better
%   S.mae   moyenne |e|                                lower is better
%   S.mbe   moyenne e                                  closer to 0 is better
%   S.nice  [NICE1 NICE2 NICE3], (somme |e|^k / somme |e_pers|^k)^(1/k)   lower is better
%   S.nices moyenne des trois (NICE Sigma)             lower is better
if nargin < 3, pers = mes; end
ok = isfinite(mes(:)) & isfinite(pred(:)) & isfinite(pers(:));
e = double(pred(ok)) - double(mes(ok)); ep = double(pers(ok)) - double(mes(ok));
S.n = numel(e);
S.rmse = sqrt(mean(e.^2)); S.mae = mean(abs(e)); S.mbe = mean(e);
S.nice = NaN(1, 3); S.nices = NaN;
if nargin > 2
    for k = 1:3, S.nice(k) = (sum(abs(e).^k) / sum(abs(ep).^k))^(1/k); end
    S.nices = mean(S.nice);
end
end

function S = score_image(mes, pred, t, dta, dI)
%SCORE_IMAGE  Errors of one forecast map against the measured map at the same time.
%   S = score_image(mes, pred, t)
%   S = score_image(mes, pred, t, dta, dI)
%   mes  : measured kc map, 256 x 256 (NaN where missing)
%   pred : forecast kc map for the same time, 256 x 256 (one method)
%   t    : target time, UTC (datetime or datenum), i.e. origin + horizon
%   dta, dI : gamma criteria, pixels and kc (default 2 and 0.1)
%   A pixel is scored if kc is measured, the forecast exists and the solar
%   elevation at that pixel and time is at least 5 degrees.
%   S.n, S.rmse, S.mae, S.mbe        over the scored pixels
%   S.gamma_mean, S.gpr, S.gamma      2D gamma (dta pixels, dI in kc), see gamma_map
%   S.support                         256 x 256 logical, scored pixels
if nargin < 4, dta = []; end
if nargin < 5, dI = []; end
[lat, lon] = pixel_grid();
el = reshape(solar_elevation(t, lat(:)', lon(:)'), 256, 256);
day = el >= 5 & isfinite(mes);
S.support = day & isfinite(pred);
e = double(pred(S.support)) - double(mes(S.support));
S.n = numel(e);
S.rmse = sqrt(mean(e.^2));
S.mae = mean(abs(e));
S.mbe = mean(e);
[S.gamma_mean, S.gpr, S.gamma] = gamma_map(pred, mes, S.support, day, dta, dI);
end

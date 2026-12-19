function h = solar_elevation(t, lat, lon)
%SOLAR_ELEVATION  Geometric solar elevation in degrees (no refraction).
%   h = solar_elevation(t, lat, lon)
%   t        : times, UTC, datenum or datetime (N x 1)
%   lat, lon : degrees (1 x P)
%   h        : N x P, single
%   NOAA fractional year and Spencer series.
if isdatetime(t), t = datenum(t); end
t = double(t(:));
[y, ~, ~] = datevec(t);
d0 = datenum(y, 1, 1);
days = datenum(y + 1, 1, 1) - d0;
q = round((t - d0) * 96 * 1e6) / 1e6;                      % quarter hours since 1 January 00:00
g = 2 * pi * (q / 96 - 0.5) ./ days;
dec = 0.006918 - 0.399912 * cos(g) + 0.070257 * sin(g) - 0.006758 * cos(2*g) ...
    + 0.000907 * sin(2*g) - 0.002697 * cos(3*g) + 0.001480 * sin(3*g);
eq = 0.0000075 + 0.001868 * cos(g) - 0.032077 * sin(g) - 0.014615 * cos(2*g) - 0.040849 * sin(2*g);
la = deg2rad(double(lat(:)')); lo = deg2rad(double(lon(:)'));
ha = (mod(q, 96) - 48) * (2 * pi / 96) + eq;
dot = (cos(dec) .* cos(ha)) .* (cos(la) .* cos(lo));
dot = dot - (cos(dec) .* sin(ha)) .* (cos(la) .* sin(lo));
dot = dot + sin(dec) .* sin(la);
h = single(rad2deg(asin(min(max(dot, -1), 1))));
end

function h = solar_elevation(t, pixels)
%SOLAR_ELEVATION  Hauteur géométrique du soleil (degrés, sans réfraction) au centre des pixels.
%   h = solar_elevation(t, pixels)    t : N x 1 datetime UTC ; pixels : 1 x P ; h : N x P
%   Position des pixels : plan tangent centré sur le SIRTA (48,713 N, 2,208 E, pixel 32897),
%   pixels de 2,5 km, nord en haut. Année fractionnaire NOAA et séries de Spencer.
p = double(pixels(:)') - 1; i = floor(p / 256); j = mod(p, 256);   % ligne - 1, colonne - 1
lat = 48.713 - (i - 128) * 2.5 / 111.2;
lon = 2.208 + (j - 128) * 2.5 ./ (111.2 * cos(deg2rad(lat)));
t = t(:); y0 = dateshift(t, 'start', 'year');
nd = days(dateshift(t, 'start', 'year', 'next') - y0);
q = round(minutes(t - y0) / 15 * 1e6) / 1e6;               % quarts d'heure depuis le 1er janvier
g = 2 * pi * (q / 96 - 0.5) ./ nd;
dec = 0.006918 - 0.399912 * cos(g) + 0.070257 * sin(g) - 0.006758 * cos(2*g) ...
    + 0.000907 * sin(2*g) - 0.002697 * cos(3*g) + 0.001480 * sin(3*g);
eq = 0.0000075 + 0.001868 * cos(g) - 0.032077 * sin(g) - 0.014615 * cos(2*g) - 0.040849 * sin(2*g);
la = deg2rad(lat); lo = deg2rad(lon);
ha = (mod(q, 96) - 48) * (2 * pi / 96) + eq;
s = (cos(dec) .* cos(ha)) .* (cos(la) .* cos(lo)) - (cos(dec) .* sin(ha)) .* (cos(la) .* sin(lo)) ...
    + sin(dec) .* sin(la);
h = rad2deg(asin(min(max(s, -1), 1)));
end

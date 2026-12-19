function [lat, lon] = pixel_grid()
%PIXEL_GRID  APPROXIMATE latitude and longitude (degrees) of the pixel centres, 256 x 256.
%   Tangent plane centred on the SIRTA (BSRN station PAL, 48.713 N, 2.208 E) at the centre of pixel
%   row 129, column 129; 2.5 km pixels; north up. The exact projection of the maps is not given:
%   errors of a few km are possible near the edges. Pixel p is lat(p), lon(p) (column-major MATLAB
%   indexing is handled: lat(p) refers to row ceil(p/256), column mod(p-1,256)+1).
[j, i] = meshgrid(0:255, 0:255);                     % i = row - 1, j = column - 1
lat = 48.713 - (i - 128) * 2.5 / 111.2;
lon = 2.208 + (j - 128) * 2.5 ./ (111.2 * cos(deg2rad(lat)));
lat = reshape(lat', 1, []); lon = reshape(lon', 1, []);   % 1 x 65536, in pixel order p
end

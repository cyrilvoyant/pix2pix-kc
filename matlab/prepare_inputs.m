function D = prepare_inputs(kc, year, pixels, start)
%PREPARE_INPUTS  Put a kc time series in the form used by forecast(), with the fixed rules of the study.
%
%   D = prepare_inputs(kc, year, pixels)          kc covers the whole year
%   D = prepare_inputs(kc, year, pixels, start)   kc starts at time start (UTC, datetime or datenum)
%
%   kc     : T x P matrix of measured kc, one row per 15-min step (UTC); NaN = missing.
%            Without start: the whole year from 1 January 00:00 (T = 35136 in a leap year, else 35040).
%            With start: any stretch of consecutive steps inside the year, e.g. 2 days to forecast
%            the second one (each forecast needs the 24 h before its origin).
%            Column j is pixel pixels(j).
%   year   : the year (for the solar position and the calendar inputs)
%   pixels : 1 x P pixel numbers, p = 256*(row - 1) + col (row 1 = north, col 1 = west), 1..65536.
%            The SIRTA is p = 32897 (row 129, column 129).
%
%   Output structure D:
%     D.kc        : the measured kc (targets)
%     D.kc_input  : model input: a missing kc at night (solar elevation <= 2 degrees) is replaced by 1
%     D.eligible  : scored target: kc measured and solar elevation >= 5 degrees
%     D.elevation : solar elevation (degrees) at each step and pixel
%     D.time      : T x 1 datenum (UTC); D.slot : step number k since 1 January 00:00 (0 for the first
%                   step of the year); D.days : 365 or 366; D.pixels
days = 365 + (mod(year, 4) == 0 & (mod(year, 100) ~= 0 | mod(year, 400) == 0));
pixels = double(pixels(:)');
if nargin < 4 || isempty(start)
    k0 = 0;
    assert(size(kc, 1) == 96 * days, 'kc must have one row per 15-min step of %d (%d rows)', year, 96 * days);
else
    if isdatetime(start), start = datenum(start); end
    k0 = round((start - datenum(year, 1, 1)) * 96);
    assert(abs(k0 / 96 + datenum(year, 1, 1) - start) < 1e-6, 'start must be on a 15-min step');
    assert(k0 >= 0 && k0 + size(kc, 1) <= 96 * days, 'kc must stay inside the year %d', year);
end
assert(size(kc, 2) == numel(pixels), 'kc must have one column per pixel');
assert(all(pixels >= 1 & pixels <= 65536 & pixels == round(pixels)), 'pixel numbers must be integers in 1..65536');
D.kc = single(kc); D.pixels = pixels; D.days = days;
D.slot = k0 + (0:size(kc, 1)-1)'; D.time = datenum(year, 1, 1) + D.slot / 96;
[lat, lon] = pixel_grid();
D.elevation = solar_elevation(D.time, lat(pixels), lon(pixels));
D.kc_input = D.kc;
D.kc_input(isnan(D.kc) & D.elevation <= 2) = 1;
D.eligible = isfinite(D.kc) & D.elevation >= 5;
end

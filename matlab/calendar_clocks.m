function c = calendar_clocks(k, days)
%CALENDAR_CLOCKS  The 4 calendar inputs of the ELM, at the forecast origin k (shared by the 24 horizons):
%   [sin, cos] of the time of day and [sin, cos] of the day of the year.
%   k : step number since 1 January 00:00 UTC (15-min steps, 0 for the first); days : 365 or 366.
k = double(k(:));
d = 2 * pi * mod(k, 96) / 96;
y = 2 * pi * mod(floor(k / 96), days) / days;
c = [sin(d), cos(d), sin(y), cos(y)];
end

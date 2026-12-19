function R = metric(mes, pred, time, lat, lon, varargin)
%METRIC  Error metrics per horizon and per method.
%
%   R = metric(mes, pred, time, lat, lon)
%   R = metric(mes, pred, time, lat, lon, 'ref', m, 'gamma', false)
%
%   mes  : measured kc, N x H (one pixel) or N x H x P (P pixels along an image row)
%   pred : forecasts, N x H x M or N x H x P x M (M methods)
%   time : origin times, UTC, N x 1 (datenum or datetime). 15-min data only: horizon h is the
%          target h x 15 min after the origin (h = 1..24 for +15 min ... +6 h).
%   lat, lon : pixel centres in degrees, scalars or 1 x P (see pixel_grid)
%   ref  : method used as reference for NICE (persistence), default 1
%   gamma: true (default) to compute the gamma index; only meaningful when the P pixels are
%          consecutive pixels of one image row
%
%   A point is scored when the solar elevation at the target is >= 5 degrees, the measurement
%   exists and all M forecasts exist. The elevation is computed here from time, lat and lon.
%   With time = [], every point with a measurement and forecasts is scored.
%
%   Output, H x M arrays (row = horizon, column = method), e = forecast - measured, scored points
%   pooled:
%     n      number of scored points (H x 1)
%     RMSE   sqrt(mean e^2)                               lower is better
%     MAE    mean |e|                                     lower is better
%     MBE    mean e                                       closer to 0 is better
%     NICE1, NICE2, NICE3   (sum |e|^k / sum |e_ref|^k)^(1/k), k = 1, 2, 3; below 1 = better
%            than persistence                             lower is better
%     NICES  mean of NICE1, NICE2, NICE3 (NICE Sigma)     lower is better
%     GAMMA  mean gamma index                             lower is better
%     GPR    gamma passing rate, share of gamma <= 1      higher is better
%
%   Gamma, only for P >= 7 pixels side by side: criteria 2 pixels and 0.1 in kc. At a scored
%   pixel r (3-pixel border excluded), gamma(r) = min over r' with |r - r'| <= 3 pixels
%   (measured, elevation >= 5 deg) of sqrt((r - r')^2/2^2 + (pred(r) - mes(r'))^2/0.1^2).
%   Mean over the pixels of each origin, then over the origins. Along a row this is a 1D gamma;
%   for a full map use gamma_map.

o = struct('ref', 1, 'gamma', true);
for n = 1:2:numel(varargin), o.(lower(varargin{n})) = varargin{n + 1}; end
ref = o.ref;
if ndims(pred) == 4                                         % N x H x P x M
    mes = reshape(mes, size(pred, 1), size(pred, 2), size(pred, 3));
else                                                        % one pixel: N x H x M
    pred = reshape(pred, size(pred, 1), size(pred, 2), 1, size(pred, 3));
end
[N, H, P] = size(mes, 1:3);
if isempty(time)
    valid = isfinite(mes);
else
    if isdatetime(time), time = datenum(time); end
    assert(numel(time) == N, 'time: one origin time per row of mes');
    time = time(:) + (1:H) / 96;                            % targets, 15-min steps
    el = solar_elevation(time(:), lat, lon);                % (N*H) x P
    if isscalar(lat) && P > 1, el = repmat(el, 1, P); end
    valid = isfinite(mes) & reshape(el, N, H, P) >= 5;
end
support = valid;

DTA = 2; DKC = 0.1; RADIUS = 3;
M = size(pred, 4);

z = zeros(H, M);
R = struct('n', zeros(H, 1), 'RMSE', z, 'MAE', z, 'MBE', z, 'NICE1', z, 'NICE2', z, 'NICE3', z, ...
    'NICES', z, 'GAMMA', nan(H, M), 'GPR', nan(H, M));
for h = 1:H
    m_h = double(reshape(mes(:, h, :), N, P));
    p_h = double(reshape(pred(:, h, :, :), N, P, M));
    s_h = logical(reshape(support(:, h, :), N, P)) & isfinite(m_h) & all(isfinite(p_h), 3);

    % RMSE, MAE, MBE, NICE: all scored points pooled
    e = reshape(p_h, [], M) - m_h(:);
    e = e(s_h(:), :);
    R.n(h) = size(e, 1);
    a1 = sum(abs(e), 1); a2 = sum(e.^2, 1); a3 = sum(abs(e).^3, 1);
    R.RMSE(h, :) = sqrt(a2 / R.n(h));
    R.MAE(h, :)  = a1 / R.n(h);
    R.MBE(h, :)  = sum(e, 1) / R.n(h);
    R.NICE1(h, :) = a1 / a1(ref);
    R.NICE2(h, :) = sqrt(a2 / a2(ref));
    R.NICE3(h, :) = (a3 / a3(ref)).^(1/3);

    % 1D gamma along the row
    if o.gamma && P >= 2 * RADIUS + 1
        obs = m_h; obs(~logical(reshape(valid(:, h, :), N, P))) = NaN;
        centre = RADIUS + 1 : P - RADIUS;
        ok = s_h(:, centre);
        for m = 1:M
            best = inf(N, numel(centre));
            for d = -RADIUS:RADIUS
                best = min(best, d^2 / DTA^2 + ((p_h(:, centre, m) - obs(:, centre + d)) / DKC).^2, 'omitnan');
            end
            g = sqrt(best); g(~ok) = NaN;
            n = sum(ok, 2); a = n > 0;
            R.GAMMA(h, m) = mean(sum(g(a, :), 2, 'omitnan') ./ n(a));
            R.GPR(h, m)   = mean(sum(g(a, :) <= 1, 2) ./ n(a));
        end
    end
end
R.NICES = (R.NICE1 + R.NICE2 + R.NICE3) / 3;
end

function F = forecast(D, weights, varargin)
%FORECAST  kc forecasts at 24 horizons (+15 min ... +6 h) with the published 2024 weights.
%
%   F = forecast(D, weights)                       every round UTC hour of the year
%   F = forecast(D, weights, 'start', t0, 'end', t1)   origins with t0 <= origin < t1 (datetime or datenum)
%
%   D       : output of prepare_inputs (one year of kc for some pixels);
%   weights : the weights folder (see README), or the output of load_weights.
%
%   Output structure F (all arrays aligned: origin i, horizon h, pixel j, method m):
%     F.time     : N x 1 datenum (UTC) of the origins; the target time is F.time + F.horizon/1440
%     F.horizon  : 1 x 24 horizons in minutes (15, 30, ..., 360)
%     F.methods  : 1 x 6 method names (persistence, blend_ls, elm_s1, elm_s2, elm_s3, cliper)
%     F.pred     : N x 24 x P x 6 forecasts
%     F.measured : N x 24 x P measured kc at the target (NaN after the end of the year)
%     F.support  : N x 24 x P true where the point is scored (solar elevation >= 5 degrees,
%                  measured kc, all 6 methods available)
%     F.valid    : N x 24 x P measured and elevation >= 5 degrees (neighbours usable by the gamma index)
%     F.pixels   : 1 x P pixel numbers
%   Origins in the first 24 h of D have no forecast (24 h of history are needed): pred = NaN there;
%   targets after the end of D have no measurement.
o = struct('start', -inf, 'end', inf);
for n = 1:2:numel(varargin), o.(lower(varargin{n})) = varargin{n + 1}; end
if isdatetime(o.start), o.start = datenum(o.start); end
if isdatetime(o.end), o.end = datenum(o.end); end
if ischar(weights) || isstring(weights), M = load_weights(weights, D.pixels); else, M = weights; end
assert(isequal(M.pixels, D.pixels), 'the weights were loaded for other pixels');

T = numel(D.slot); P = numel(D.pixels); hz = 1:24;
k0 = D.slot(1);                                             % step of the first row of D
d0 = D.time(1) - k0 / 96;                                   % 1 January 00:00 of the year
k = D.slot(mod(D.slot, 4) == 0);                            % round UTC hours
t = d0 + k / 96;
k = k(t >= o.start - 1e-9 & t < o.end - 1e-9); N = numel(k);
F.time = d0 + k / 96; F.horizon = 15 * hz;
F.methods = ["persistence", "blend_ls", "elm_s1", "elm_s2", "elm_s3", "cliper"];
F.pixels = D.pixels;
F.pred = nan(N, 24, P, 6, 'single');
F.measured = nan(N, 24, P, 'single'); el = false(N, 24, P);
for i = 1:N                                                  % targets k+1 ... k+24
    r = k(i) - k0 + 1 + hz; in = r <= T;
    F.measured(i, in, :) = reshape(D.kc(r(in), :), 1, nnz(in), P);
    el(i, in, :) = reshape(D.eligible(r(in), :), 1, nnz(in), P);
end
ok = k - k0 >= 96; kv = k(ok); iv = find(ok);              % 24 h of history inside D
rv = kv - k0;                                               % kv as an offset inside D
X = D.kc_input;
if ~isempty(kv)
    % Persistence, BLEND-LS and CLIPER
    for n = 1:numel(kv)
        x = X(rv(n) + 1, :);                                % kc(k), 1 x P
        prev = X(rv(n) + hz - 96 + 1, :);                   % kc(k+h-96), 24 x P
        lam = M.lambda(mod(kv(n) + hz, 96) + 1 + 96 * (hz - 1) + 96 * 24 * (0:P-1)');   % P x 24
        F.pred(iv(n), :, :, 1) = reshape(repmat(x, 24, 1), 1, 24, P);
        F.pred(iv(n), :, :, 2) = reshape(lam' .* x + (1 - lam') .* prev, 1, 24, P);
        F.pred(iv(n), :, :, 6) = reshape(M.rho .* x + (1 - M.rho) .* M.mean, 1, 24, P);
    end
    % ELM S1 and S2 (one model for all pixels), S3 (one model per pixel)
    [W1, b1] = elm_layer(M.s1.seed, size(M.s1.beta, 1));
    [W2, b2] = elm_layer(M.s2.seed, size(M.s2.beta, 1));
    seeds = unique(M.s3.seed); layers = cell(size(seeds));
    for s = 1:numel(seeds), [layers{s}.W, layers{s}.b] = elm_layer(seeds(s), size(M.s3.beta, 1)); end
    idx = rv + (-94:1);                                     % rows of the 96 last values
    for j = 1:P
        hist = reshape(X(idx, j), numel(kv), 96);
        F.pred(iv, :, j, 3) = elm_predict(M.s1, hist, kv, D.days, W1, b1);
        F.pred(iv, :, j, 4) = elm_predict(M.s2, hist, kv, D.days, W2, b2);
        m3 = struct('mean', M.s3.mean(j), 'scale', M.s3.scale(j), 'cap', M.s3.cap(j), ...
            'mu', M.s3.mu(j, :), 'sd', M.s3.sd(j, :), 'beta', M.s3.beta(:, :, j));
        L = layers{seeds == M.s3.seed(j)};
        F.pred(iv, :, j, 5) = elm_predict(m3, hist, kv, D.days, L.W, L.b);
    end
end
F.valid = el & isfinite(F.measured);
F.support = F.valid & all(isfinite(F.pred), 4);
end

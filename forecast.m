function F = forecast(kc, t, pixels, origins)
%FORECAST  Prévisions de kc de +15 min à +6 h : persistance, BLEND-LS, CLIPER et ELM.
%   F = forecast(kc, t, pixels)           à chaque heure ronde UTC
%   F = forecast(kc, t, pixels, origins)  seulement aux heures d'origine données (datetime)
%   kc     : T x P, kc mesuré au pas de 15 min (NaN si absent), une colonne par pixel
%   t      : T x 1, heures UTC des lignes de kc (datetime, pas de 15 min consécutifs)
%   pixels : 1 x P, numéros de pixel p = 256*(ligne - 1) + colonne (SIRTA : 32897)
%   F.time    : N x 1, heures d'origine ; F.horizon : 1 x 24, horizons en minutes
%   F.mes     : N x 24 x P, kc mesuré à la cible, NaN si le soleil est à moins de 5 degrés
%   F.pers, F.blend, F.cliper, F.elm : N x 24 x P, prévisions
%   Une prévision demande les 24 h qui précèdent l'origine. La nuit (soleil à 2 degrés ou
%   moins), un kc absent vaut 1 en entrée. Poids lus dans weight_elm.mat, lambda_cliper.mat
%   et lambda_blend.mat ; les mêmes pour tous les pixels.
E = load('weight_elm.mat'); C = load('lambda_cliper.mat'); B = load('lambda_blend.mat');
t = t(:); [T, P] = size(kc); pixels = double(pixels(:)');
el = solar_elevation(t, pixels);
x = double(kc); x(isnan(x) & el <= 2) = 1;                  % entrées
y = double(kc); y(el < 5) = NaN;                            % cibles notées
y0 = dateshift(t, 'start', 'year');
q = round(minutes(t - y0) / 15);                            % pas de 15 min depuis le 1er janvier
nd = round(days(dateshift(t(1), 'start', 'year', 'next') - y0(1)));   % 365 ou 366
o = find(mod(q, 4) == 0 & (1:T)' >= 97);                    % heures rondes avec 24 h d'historique
if nargin > 3, o = o(ismember(t(o), origins(:))); end
N = numel(o); F.time = t(o); F.horizon = 15 * (1:24);
lam = B.lambda;                                             % BLEND-LS : 96 quarts d'heure x 24 horizons
rho = C.rho(:); m = C.m(:);                                 % CLIPER : 24 horizons
[F.mes, F.pers, F.blend, F.cliper, F.elm] = deal(nan(N, 24, P, 'single'));
for n = 1:N
    i = o(n); r = i + (1:24); in = r <= T;
    F.mes(n, in, :) = reshape(y(r(in), :), 1, nnz(in), P);
    xi = x(i, :);
    L = lam(mod(q(i) + (1:24)', 96) + 1 + 96 * (0:23)');          % 24 x 1
    F.pers(n, :, :) = reshape(repmat(xi, 24, 1), 1, 24, P);
    F.blend(n, :, :) = reshape(L .* xi + (1 - L) .* x(i - 96 + (1:24), :), 1, 24, P);
    F.cliper(n, :, :) = reshape(rho .* xi + (1 - rho) .* m, 1, 24, P);
    d = 2 * pi * mod(q(i), 96) / 96; a = 2 * pi * floor(q(i) / 96) / nd;
    for j = 1:8192:P                                        % ELM, par paquets de pixels
        J = j:min(j + 8191, P);
        u = [x(i - 95:i, J)', repmat([sin(d), cos(d), sin(a), cos(a)], numel(J), 1)];
        Y = max(0, u * E.W' + E.b') * E.beta + E.beta0;
        F.elm(n, :, J) = reshape(min(max(Y, 0), E.cap)', 1, 24, numel(J));
    end
end
end

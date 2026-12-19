%% pix2pix : prévision de kc pixel par pixel, de +15 min à +6 h
% À lancer avec publish('pix2pix.m') : le rapport html/pix2pix.html
% contient le code, les résultats et les figures.
%
% Quatre méthodes : persistance, BLEND-LS, CLIPER et ELM. Poids 2024 :
%
%   weight_elm.mat     W (2000 x 100), b (2000 x 1), beta (2000 x 24),
%                      beta0 (1 x 24), cap
%   lambda_cliper.mat  rho et m (24 horizons x 65536 pixels)
%   lambda_blend.mat   lambda (96 quarts d'heure x 24 horizons x 65536
%                      pixels, entier de 0 à 255 : lambda = valeur / 255)
%
% Partie A : une série (le pixel du SIRTA, 2024), erreurs selon l'horizon.
% Partie B : deux images (mesure et prévision), erreurs et indice gamma.

%% A1. Les données : une série de kc
% kc_sirta.mat : kc (35136 x 1, un pas de 15 min à partir du 1er janvier
% 2024 00:00 UTC, NaN si absent), year (2024) et pixel (32897 = SIRTA,
% ligne 129, colonne 129 ; p = 256*(ligne - 1) + colonne).
load('kc_sirta.mat')
t = datetime(year, 1, 1) + minutes(15 * (0:numel(kc) - 1))';
k = t >= datetime(year, 7, 15, 4, 0, 0) & t <= datetime(year, 7, 15, 20, 0, 0) & minute(t) == 0;
disp(table(t(k), kc(k), 'VariableNames', {'heure_UTC', 'kc'}))

%% A2. Prévisions à chaque heure ronde
F = forecast(kc, t, pixel);
fprintf('%d origines x 24 horizons\n', numel(F.time));

%% A3. Erreurs selon l'horizon
% Pour chaque horizon h, metric reçoit deux vecteurs : la mesure et la
% prévision (et la persistance pour le NICE). La nuit (soleil à moins de
% 5 degrés), la mesure vaut NaN : ces points ne sont pas notés.
names = ["Persistance", "BLEND-LS", "CLIPER", "ELM"];
P = {F.pers, F.blend, F.cliper, F.elm};
R = zeros(24, 4, 5);                       % horizon x méthode x (RMSE, MAE, MBE, NICE1, NICEsigma)
for h = 1:24
    for m = 1:4
        S = metric(F.mes(:, h), P{m}(:, h), F.pers(:, h));
        R(h, m, :) = [S.rmse, S.mae, S.mbe, S.nice(1), S.nices];
    end
end
S = metric(F.mes(:, 4), F.elm(:, 4), F.pers(:, 4))   % exemple : ELM à +1 h
lab = ["RMSE (lower is better)", "MAE (lower is better)", "MBE (closer to 0 is better)", ...
    "NICE^1 (lower is better)", "NICE^\Sigma (lower is better)"];
figure('Position', [100 100 1400 300]); tiledlayout(1, 5, 'TileSpacing', 'compact');
for c = 1:5
    nexttile; plot(F.horizon / 60, R(:, :, c), 'LineWidth', 1.5); grid on
    title(lab(c)); xlabel('horizon (h)')
end
legend(names, 'Location', 'best')

%% A4. Une prévision : origine le 15 juillet à 10:00 UTC
i = find(F.time == datetime(year, 7, 15, 10, 0, 0));
tt = F.time(i) + minutes(F.horizon);
figure('Position', [100 100 900 350]); hold on
for m = 1:4, plot(tt, P{m}(i, :), 'LineWidth', 1.5); end
plot(tt, F.mes(i, :), 'ko-', 'LineWidth', 2)
legend([names, "Mesure"], 'Location', 'eastoutside'); ylabel('k_c'); grid on

%% B1. Les données : deux images
% kc_maps.mat : kc (192 x 65536, 14 et 15 juillet 2024 au pas de 15 min,
% une colonne par pixel p = 1..65536), start (datenum UTC de la première
% ligne) et year. La ligne k en image : reshape(kc(k, :), 256, 256)'.
% On prévoit le 15 juillet à 10:00 UTC (les 24 h d'avant servent
% d'historique) et on compare, à +1 h, l'image prévue à l'image mesurée.
load('kc_maps.mat')
t = datetime(start, 'ConvertFrom', 'datenum') + minutes(15 * (0:size(kc, 1) - 1))';
t0 = datetime(year, 7, 15, 10, 0, 0);
F = forecast(kc, t, 1:65536, t0);
img = @(v) reshape(v, 256, 256)';
mes = img(F.mes(1, 4, :));                 % image mesurée à 11:00
pred = img(F.elm(1, 4, :));                % image prévue par l'ELM pour 11:00

%% B2. Erreurs et gamma entre les deux images
% metric sur les deux images mises en vecteurs ; gamma_index sur les deux
% images, avec dta = 2 pixels (5 km) et dI = 0,1 en kc (10 %).
S = metric(mes(:), pred(:), img(F.pers(1, 4, :)))
[gmean, gpr, g] = gamma_index(mes, pred, 2, 0.1);
fprintf('gamma moyen %.3f, gamma passing rate %.3f\n', gmean, gpr);
figure('Position', [100 100 1300 380]); colormap(gray)
subplot(1, 3, 1); imagesc(mes, [0 1.1]); axis image off; title('Mesure, 15/07 11:00 UTC')
subplot(1, 3, 2); imagesc(pred, [0 1.1]); axis image off; title('ELM, +1 h')
subplot(1, 3, 3); imagesc(g <= 1); axis image off; title(sprintf('gamma <= 1 (blanc), GPR %.2f', gpr))

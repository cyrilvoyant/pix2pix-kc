%% pix2pix : prévision de kc pixel par pixel, de +15 min à +6 h
% À lancer en tapant lancer : publish écrit le rapport pix2pix.html
% (code, résultats, figures) dans ce dossier, puis une fenêtre propose de l'ouvrir une
% fois tout terminé.
%
% Quatre méthodes : persistance, BLEND-LS, CLIPER et ELM. Poids 2024, les
% mêmes pour tous les pixels :
%
%   weight_elm.mat     W (2000 x 100), b (2000 x 1), beta (2000 x 24),
%                      beta0 (1 x 24), cap
%   lambda_cliper.mat  rho et m (1 x 24, un par horizon)
%   lambda_blend.mat   lambda (96 quarts d'heure x 24 horizons)
%
% Partie A : une série (le pixel du SIRTA, 2024), erreurs selon l'horizon.
% Partie B : deux images (mesure et prévision), erreurs et indice gamma.
%
% Autre année ou autres pixels : ne remplacer que les deux fichiers de
% données (même format) et l'origine t0 ci-dessous. Les poids ne changent
% pas.

%% Réglages
series_file = 'kc_sirta.mat';              % série : kc (T x P), year, pixel
maps_file   = 'kc_maps.mat';               % images : kc (T x 65536), start, year
t0  = datetime(2024, 7, 15, 10, 0, 0);     % origine des exemples A4 et B (heure ronde UTC)
dta = 2; dI = 0.1;                         % critères du gamma : pixels et kc

%% A1. Les données : une série de kc
% kc_sirta.mat : kc (35136 x 1, un pas de 15 min à partir du 1er janvier
% 2024 00:00 UTC, NaN si absent), year (2024) et pixel (32897 = SIRTA,
% ligne 129, colonne 129 ; p = 256*(ligne - 1) + colonne). Pour une autre
% année : T = 35040 (ou 35136 si bissextile), une colonne par pixel.
load(series_file)
t = datetime(year, 1, 1) + minutes(15 * (0:numel(kc) - 1))';
k = t >= dateshift(t0, 'start', 'day') + hours(4) & t <= dateshift(t0, 'start', 'day') + hours(20) & minute(t) == 0;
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

%% A4. Une prévision : origine t0
i = find(F.time == t0);
tt = F.time(i) + minutes(F.horizon);
figure('Position', [100 100 900 350]); hold on
for m = 1:4, plot(tt, P{m}(i, :), 'LineWidth', 1.5); end
plot(tt, F.mes(i, :), 'ko-', 'LineWidth', 2)
legend([names, "Mesure"], 'Location', 'eastoutside'); ylabel('k_c'); grid on

%% B1. Les données : deux images
% kc_maps.mat : kc (192 x 65536, 14 et 15 juillet 2024 au pas de 15 min,
% une colonne par pixel p = 1..65536), start (datenum UTC de la première
% ligne) et year. La ligne k en image : reshape(kc(k, :), 256, 256)'.
% On prévoit à l'origine t0 (les 24 h d'avant servent d'historique) et
% on compare, à +1 h, l'image prévue à l'image mesurée. Pour une autre
% date : un fichier de même format couvrant au moins les 24 h avant t0 et
% les 6 h après.
load(maps_file)
t = datetime(start, 'ConvertFrom', 'datenum') + minutes(15 * (0:size(kc, 1) - 1))';
F = forecast(kc, t, 1:65536, t0);
img = @(v) reshape(v, 256, 256)';
mes = img(F.mes(1, 4, :));                 % image mesurée à t0 + 1 h
pred = img(F.elm(1, 4, :));                % image prévue par l'ELM pour t0 + 1 h

%% B2. Erreurs et gamma entre les deux images
% metric sur les deux images mises en vecteurs ; gamma_index sur les deux
% images, avec dta pixels et dI en kc (2 pixels = 5 km et 0,1 = 10 % par
% défaut, voir Réglages).
S = metric(mes(:), pred(:), img(F.pers(1, 4, :)))
[gmean, gpr, g] = gamma_index(mes, pred, dta, dI);
fprintf('gamma moyen %.3f, gamma passing rate %.3f\n', gmean, gpr);
figure('Position', [100 100 1300 380]); colormap(gray)
subplot(1, 3, 1); imagesc(mes, [0 1.1]); axis image off; title(['Mesure, ' char(t0 + hours(1), 'dd/MM HH:mm') ' UTC'])
subplot(1, 3, 2); imagesc(pred, [0 1.1]); axis image off; title('ELM, +1 h')
subplot(1, 3, 3); imagesc(g <= 1); axis image off; title(sprintf('gamma <= 1 (blanc), GPR %.2f', gpr))


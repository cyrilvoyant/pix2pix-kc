# Mines Paris - PSL Pix2Pix : prévision de kc pixel par pixel, de 15 min à 6 h

Prévision de l'indice de ciel clair $k_c$ sur des images de 256 x 256 pixels (2,5 km, centrées sur
le SIRTA), toutes les heures, pour 24 horizons de +15 min à +6 h. Chaque pixel est prévu à partir
de son seul passé. Quatre méthodes : persistance, BLEND-LS, CLIPER et ELM.

## Utilisation

Télécharger le dépôt (bouton **Code**, puis **Download ZIP**), le décompresser, ouvrir MATLAB
dans le dossier et taper :

```matlab
lancer
```

`lancer` calcule le rapport `pix2pix.html` (format des données, prévisions, erreurs, indice
gamma), dans le même dossier, avec ses figures (`pix2pix*.png`). Quand c'est fini, une fenêtre « Rapport prêt » s'affiche : cliquer sur **Ouvrir** pour le
voir dans le navigateur. MATLAB R2020b ou plus récent, sans boîte à outils.

## Tester sur une autre année

Les poids ne changent pas. On remplace seulement les deux fichiers d'exemple par les siens.

**1. La série** (à la place de `kc_sirta.mat`) : les valeurs de $k_c$ d'un pixel pendant une année.

* `kc` : une colonne, une ligne par quart d'heure, du 1er janvier 00:00 UTC au 31 décembre 23:45
  (35040 lignes, 35136 si l'année est bissextile). `NaN` si la valeur manque.
* `year` : l'année, par exemple 2025.
* `pixel` : le numéro du pixel (32897 pour le SIRTA). Il sert seulement à retrouver la latitude
  et la longitude du pixel, donc la hauteur du soleil : elle dit quand c'est la nuit et quelles
  valeurs sont notées. Les modèles eux-mêmes n'utilisent pas la position.

**2. Les images** (à la place de `kc_maps.mat`) : quelques heures d'images entières, pour comparer
une image prévue à l'image mesurée (gamma).

* `kc` : une ligne par quart d'heure, une colonne par pixel de l'image, soit 65536 colonnes
  (256 x 256). Il faut au moins 30 heures d'images : les 24 h avant l'heure de prévision
  (l'historique) et les 6 h après (pour comparer). L'exemple fourni couvre les 14 et 15 juillet
  2024, soit 192 lignes.
* `start` : la date de la première ligne, en datenum UTC, par exemple `datenum(2024, 7, 14)`.

Pour voir une ligne `k` comme une image : `imagesc(reshape(kc(k, :), 256, 256)')`.

**3. En haut de `pix2pix.m`**, changer trois lignes :

* `series_file` et `maps_file` : les noms des deux nouveaux fichiers ;
* `t0` : l'heure de prévision des exemples, une heure ronde présente dans les deux fichiers, par
  exemple `datetime(2025, 7, 15, 10, 0, 0)`.

Puis taper `lancer`.

## Fichiers

| fichier | contenu |
|---|---|
| `lancer.m` | lance l'exemple et ouvre le rapport à la fin |
| `pix2pix.m` | l'exemple complet |
| `forecast.m` | `F = forecast(kc, t, pixels)` : les quatre prévisions à chaque heure ronde |
| `metric.m` | `S = metric(mes, pred, pers)` : RMSE, MAE, MBE, NICE à partir de deux vecteurs |
| `gamma_index.m` | `[gmean, gpr] = gamma_index(mes, pred, dta, dI)` : gamma entre deux images |
| `solar_elevation.m` | hauteur du soleil au centre des pixels |
| `weight_elm.mat` | ELM : `W` (2000 x 100), `b` (2000 x 1), `beta` (2000 x 24), `beta0` (1 x 24), `cap` |
| `lambda_cliper.mat` | CLIPER : `rho` et `m` (1 x 24, un par horizon) |
| `lambda_blend.mat` | BLEND-LS : `lambda` (96 quarts d'heure x 24 horizons) |
| `kc_sirta.mat` | exemple : la série du SIRTA en 2024 (`kc` 35136 x 1, `year`, `pixel`) |
| `kc_maps.mat` | exemple : toutes les images des 14 et 15 juillet 2024 (`kc` 192 x 65536, `start`, `year`) |

## Données

`kc` : une ligne par pas de 15 min (UTC), une colonne par pixel, `NaN` si absent. Pixel
$p = 256\,(\text{ligne} - 1) + \text{colonne}$, ligne 1 au nord, colonne 1 à l'ouest ; le SIRTA est
$p = 32897$. Une ligne de `kc_maps.mat` en image : `reshape(kc(k, :), 256, 256)'`.

Du numéro de pixel à la position (`solar_elevation.m`) : ligne $i$ et colonne $j$ comptées depuis 0,
$\text{lat} = 48{,}713 - (i - 128)\,2{,}5 / 111{,}2$ et
$\text{lon} = 2{,}208 + (j - 128)\,2{,}5 / (111{,}2 \cos \text{lat})$ (plan tangent centré sur le
SIRTA, pixels de 2,5 km, position approchée surtout aux bords). La position sert seulement au
calcul de la hauteur du soleil.

Règles : une prévision demande les 24 h qui précèdent ; la nuit (soleil à 2 degrés ou moins), un
$k_c$ absent vaut 1 en entrée ; seules les cibles avec le soleil à 5 degrés ou plus sont notées
(`F.mes` vaut `NaN` ailleurs).

## Méthodes

$x_k$ : $k_c$ à l'origine $k$, $h$ : horizon (pas de 15 min).

* Persistance : $\hat y_{k+h} = x_k$.
* BLEND-LS : $\hat y_{k+h} = \lambda\, x_k + (1 - \lambda)\, x_{k+h-96}$, un $\lambda$ par horizon
  et par quart d'heure de la cible, $\lambda = \sum (C - Y)(C - P) / \sum (C - P)^2$ borné à
  $[0, 1]$ ($P = x_k$, $C = x_{k+h-96}$, $Y = y_{k+h}$).
* CLIPER : $\hat y_{k+h} = \rho_h\, x_k + (1 - \rho_h)\, m_h$, $\rho_h$ corrélation entre $x_k$ et
  $y_{k+h}$, $m_h$ moyenne de $y$.
* ELM : $\mathbf u_k$ = les 96 dernières valeurs de $x$ et 4 horloges
  ($\sin$, $\cos$ du quart d'heure du jour et du jour de l'année),
  $\hat{\mathbf y}_k = \min(\max(\max(0, W\mathbf u_k + \mathbf b)^\top \beta + \beta_0, 0), c)$,
  2000 neurones cachés, un seul modèle pour tous les pixels, appris sur 35040 couples
  (pixel, instant) de 2024 tirés au hasard.

Comme l'ELM, BLEND-LS et CLIPER utilisent un seul jeu de paramètres pour tous les pixels, appris
sur 2024 (sommes cumulées sur 4096 pixels tirés au hasard). Par rapport à des paramètres par
pixel, l'erreur ne change presque pas (RMSE + 0,3 %) et les mêmes poids s'appliquent à d'autres
années ou d'autres images.

## Métriques

$e$ = prévision − mesure, $e_p$ = persistance − mesure.
RMSE, MAE (lower is better), MBE (closer to 0 is better),
$\text{NICE}^k = \left(\sum |e|^k / \sum |e_p|^k\right)^{1/k}$ pour $k = 1, 2, 3$ et leur moyenne
$\text{NICE}^\Sigma$ (lower is better).
Gamma : $\gamma(r) = \min_{r'} \sqrt{|r - r'|^2/\Delta d^2 + (\hat y(r) - y(r'))^2/\Delta I^2}$,
$\Delta d$ = 2 pixels et $\Delta I$ = 0,1 par défaut ; gamma moyen (lower is better) et gamma
passing rate, part des pixels où $\gamma \le 1$ (higher is better).

## Licence

PolyForm Noncommercial 1.0.0 (voir `LICENSE.md`). Citer avec `CITATION.cff`.

The computations were performed on the National Platform for Artificial Intelligence of the
Republic of Serbia, hosted at the Government Data Centre in Kragujevac by the Office for IT and
eGovernment. We thank its team for their support.

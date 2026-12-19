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

## Autre année, autres pixels

Les poids ne changent pas. Remplacer seulement les données, dans le même format, et régler le
haut de `pix2pix.m` :

* `series_file` : à la place de `kc_sirta.mat`, un fichier avec `kc` (T x P, toute l'année au pas
  de 15 min depuis le 1er janvier 00:00 UTC, T = 35040 ou 35136), `year` et `pixel` (1 x P) ;
* `maps_file` : à la place de `kc_maps.mat`, un fichier avec `kc` (T x 65536, au moins les 24 h
  avant l'origine et les 6 h après), `start` (datenum UTC de la première ligne) et `year` ;
* `t0` : l'origine des exemples (une heure ronde UTC présente dans les deux fichiers).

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

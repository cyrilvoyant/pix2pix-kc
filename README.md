# Mines Paris - PSL Pix2Pix: pixel-wise kc forecasts, 15 min to 6 h

MATLAB code and 2024 weights to forecast the clear-sky index $k_c$ on 256 x 256 maps
(2.5 km pixels, centred on the SIRTA observatory near Paris), every 15 min, at 24 horizons from
+15 min to +6 h. Each pixel is forecast from its own past only (no spatial information).

Four methods are included: persistence, BLEND-LS, CLIPER and an extreme learning machine (ELM).
The code also computes the error metrics used in the study (RMSE, MAE, MBE, NICE, gamma index)
and draws the figures.

Everything needed is in the repository: the code, the weights and two example data files.
`publish('pix2pix.m')` runs right after cloning. The training code is not included.

## Contents

```
pix2pix.m          main script: data format, forecasts, errors, figures (run it with publish)
kc_sirta.mat       example 1: one time series, the SIRTA pixel, 2024 (50 kB)
kc_maps.mat        example 2: all 65536 pixels, 14 and 15 July 2024 (22 MB)
weights/
  elm.mat            ELM: seed of the hidden layer, output weights (one model for all pixels)
  cliper.mat         CLIPER: rho and mean, 24 x 65536
  blend_ls/          BLEND-LS: 128 files blend_ls_00001_00512.mat ... blend_ls_65025_65536.mat
matlab/            functions
  prepare_inputs.m   kc time series -> model inputs (fixed rules below)
  forecast.m         the four forecasts for every round UTC hour
  load_weights.m     reads the weights of the requested pixels
  elm_layer.m        rebuilds the hidden layer of the ELM from its seed
  elm_predict.m      ELM forward pass
  calendar_clocks.m  calendar inputs of the ELM
  solar_elevation.m  solar elevation
  pixel_grid.m       approximate latitude and longitude of the pixels
  metric.m           RMSE, MAE, MBE, NICE per horizon and method (time series)
  score_image.m      errors of one forecast map against the measured map (RMSE, MAE, MBE, gamma)
  gamma_map.m        2D gamma index of one map
  plot_metric.m      metrics versus horizon
  method_colors.m    one colour per method
  new_figure.m       figure of a given size
  measured_color.m   colour of the measured curve (black or white, depending on the theme)
LICENSE.md, CITATION.cff
```

## Requirements

MATLAB R2020b or later. No toolbox. About 350 MB of disk space. Part B of `pix2pix.m` (full
maps) needs about 4 GB of RAM.

## Running it

1. Clone the repository (or download it as a zip) and open MATLAB in its folder.
2. In the Command Window:

   ```matlab
   publish('pix2pix.m')
   web('html/pix2pix.html')
   ```

   MATLAB runs the script section by section and writes a report, `html/pix2pix.html`, with the
   code, the printed results and every figure. Typing `pix2pix` instead runs the same script
   without the report. It takes about one minute.

The script has two parts.

* **Part A, one time series** (`kc_sirta.mat`): shows the data format, prepares the inputs,
  computes the four forecasts at every round UTC hour of 2024, then RMSE, MAE, MBE, NICE$^1$,
  NICE$^2$, NICE$^3$ and NICE$^\Sigma$ versus horizon; plots one forecast, a series at a fixed
  horizon and scatter plots.
* **Part B, full maps** (`kc_maps.mat`): shows the map format, forecasts the whole image from
  15 July 2024 at 10:00 UTC, compares each forecast map (map2) with the measured map at the same
  time (map1): RMSE, MAE, MBE, mean gamma and gamma passing rate, for the 24 horizons.

The gamma criteria are set in section 1: `dta` (pixels, default 2) and `dI` ($k_c$, default 0.1,
i.e. 10 % of a clear sky). Results are saved to `pix2pix_results.mat`.

## Data format

**Time series** (example `kc_sirta.mat`), one MATLAB file with three variables:

| variable | size | content |
|---|---|---|
| `kc` | T x P single | measured $k_c$, one row per 15-min step of the whole year, from 1 January 00:00 UTC (T = 35040, or 35136 in a leap year), one column per pixel. `NaN` = missing. |
| `year` | 1 x 1 | the year |
| `pixels` | 1 x P | pixel number of each column of `kc` |

For instance, at the SIRTA on 15 July 2024: `kc(18857) = 0.787` is 15 July 10:00 UTC (row
$96 \times 196 + 40 + 1$), and the night rows are `NaN`.

**Maps** (example `kc_maps.mat`):

| variable | size | content |
|---|---|---|
| `kc` | T x 65536 single | one row per 15-min step, one column per pixel $p = 1, \dots, 65536$. `NaN` = missing. |
| `start` | 1 x 1 | datenum (UTC) of the first row |
| `year` | 1 x 1 | the year |

Row `k` as an image (north up, west left): `reshape(kc(k, :), 256, 256)'`. A forecast needs the
24 h before its origin, so two days of maps give forecasts for the second day.

**Pixel numbers.** The image is numbered row by row from the north-west corner,

$$p = 256\,(\text{row} - 1) + \text{column}, \qquad p = 1, \dots, 65536 .$$

Row 1 is the northern edge, column 1 the western edge. The SIRTA is the centre of the image:
row 129, column 129, $p = 32897$.

Times are UTC. Night values may be missing (`NaN`): the rules below handle them.

## Calling the functions

```matlab
addpath('matlab')
load('kc_sirta.mat')                                  % kc, year, pixels
D = prepare_inputs(kc, year, pixels);
F = forecast(D, 'weights');                           % F.pred: origins x 24 x pixels x 4
[lat, lon] = pixel_grid();
R = metric(F.measured, F.pred, F.time, lat(pixels), lon(pixels));
plot_metric(R, F.horizon, F.methods)

load('kc_maps.mat')                                   % kc, start, year
D = prepare_inputs(kc, year, 1:65536, start);
t0 = datetime(year, 7, 15, 10, 0, 0);
F = forecast(D, 'weights', 'start', t0, 'end', t0 + minutes(1));
img = @(v) reshape(v, 256, 256)';
map1 = img(squeeze(F.measured(1, 4, :)));             % measured, 11:00
map2 = img(squeeze(F.pred(1, 4, :, 4)));              % ELM forecast for 11:00
S = score_image(map1, map2, t0 + minutes(60), 2, 0.1) % RMSE, MAE, MBE, gamma, GPR
```

## Output of `forecast`

| field | size | content |
|---|---|---|
| `time` | N x 1 | origin times (datenum, UTC); target of horizon h: `time + horizon(h)/1440` |
| `horizon` | 1 x 24 | 15, 30, ..., 360 minutes |
| `methods` | 1 x 4 | persistence, blend_ls, cliper, elm |
| `pred` | N x 24 x P x 4 | forecasts |
| `measured` | N x 24 x P | measured $k_c$ at the target |
| `support` | N x 24 x P | true where the point is scored |
| `valid` | N x 24 x P | measured and elevation >= 5 degrees (neighbours for the gamma index) |
| `pixels` | 1 x P | pixel numbers |

## Rules applied

These rules were used for the 2024 results and are applied by the code:

* **Forecasts at every round UTC hour, day and night.** With a full year, N = 8760 (8784 in a
  leap year) origins. Origins in the first 24 h have no forecast (24 h of history are needed),
  and targets after the end of the data have no measurement.
* **Night input set to 1.** In the model inputs, a missing $k_c$ when the solar elevation is at
  most 2 degrees is replaced by 1. This applies to all methods: persistence at night is 1.
* **Scores only by day.** A target is scored only if the solar elevation at the target time and
  pixel is at least 5 degrees and $k_c$ is measured. `metric` computes the elevation itself from
  the origin times and the pixel positions, so night points never enter the scores.
* **Same points for all methods.** A point is scored only if all four methods have a forecast.
* Daytime gaps are not filled: a missing value in the last 24 h of a pixel gives no ELM
  forecast for that origin.

The solar elevation is the geometric elevation (no refraction), from the NOAA fractional year
and the Spencer series for declination and equation of time.

## Methods

Notation: $k$ is the forecast origin (a 15-min step), $h = 1, \dots, 24$ the horizon in 15-min
steps, $x_k$ the input $k_c$ (night set to 1) of a pixel, $y_{k+h}$ the measured $k_c$ at the
target.

**Persistence.**

$$\hat y_{k+h} = x_k .$$

**BLEND-LS.** A mix of persistence and of the value 24 h before the target:

$$\hat y_{k+h} = \lambda\, x_k + (1 - \lambda)\, x_{k+h-96},$$

with one $\lambda$ per pixel, per horizon and per quarter hour of the target ($96 \times 24$
values per pixel). Over the training triplets $(P_i, C_i, Y_i) = (x_k, x_{k+h-96}, y_{k+h})$
of one phase, $\lambda$ minimises the squared error:

$$\lambda = \frac{\sum_i (C_i - Y_i)(C_i - P_i)}{\sum_i (C_i - P_i)^2},$$

then is clipped to $[0, 1]$; $\lambda = 0.5$ when fewer than 3 triplets are available or the
denominator is below $10^{-12}$.

**CLIPER.** A mix of persistence and of the mean, per pixel and horizon:

$$\hat y_{k+h} = \rho_h\, x_k + (1 - \rho_h)\, m_h ,$$

where $\rho_h$ is the correlation between $x_k$ and $y_{k+h}$ and $m_h$ the mean of $y_{k+h}$,
over all 15-min steps of 2024 ($\rho_h = 0$ if a variance is zero).

**ELM.** A single hidden layer network with random input weights. Inputs: the last 96 values
(24 h) of $x$, normalised, and four calendar inputs taken at the origin,

$$\mathbf u_k = \left(\frac{x_{k-95} - \mu}{\sigma}, \dots, \frac{x_k - \mu}{\sigma},\;
\sin\tfrac{2\pi d_k}{96}, \cos\tfrac{2\pi d_k}{96}, \sin\tfrac{2\pi j_k}{J}, \cos\tfrac{2\pi j_k}{J}\right),$$

where $d_k$ is the quarter hour of the day, $j_k$ the day of the year (from 0) and $J$ the number
of days of the year. With $N_h = 2000$ hidden units, $W$ ($N_h \times 100$) and $\mathbf b$
($N_h$) drawn uniformly in $[-1, 1]$ and $[0, 1]$,

$$\mathbf z_k = \max(0,\; W \mathbf u_k + \mathbf b), \qquad
\hat y_{k+h} = \min\!\big(\max(0,\; s_h\, \boldsymbol\beta_h^\top \mathbf z_k + m_h),\; c\big),$$

for the 24 horizons at once. $\boldsymbol\beta$ ($N_h \times 24$) is obtained by ridge regression
on the standardised targets (mean $m_h$, standard deviation $s_h$), $c$ is the maximum of the
training data. The model has $125\,N_h = 250\,000$ weights: $101\,N_h$ random ones (rebuilt from
the seed) and $24\,N_h = 48\,000$ fitted ones.

Training (2024, 15-min steps): one model for all pixels, fitted on 35040 (pixel, time) samples
drawn at random over the image and the year (seed 20261216); one ridge parameter shared by the
24 outputs, chosen in $\{10^{-8}, \dots, 10^{6}\}$ by 5-fold time-ordered cross-validation
(each fold trained on the past only), the validation error counting daytime targets only;
10 random hidden layers tried (seeds 20261216 to 20261225), the one with the lowest
cross-validation error kept (seed 20261223, $\lambda = 10^4$); final fit on all samples. These
seeds are stored in `weights/elm.mat` (`seed`, `sample_seed`, `trial_seeds`).

Why this model: the study compared one model trained at the SIRTA pixel only, one model per
pixel (65536 models, 2.8 GB of weights) and this single model trained on pixels drawn over the
whole image. The single model was within 2 % of the per-pixel models (mean NICE$^\Sigma$ 0.803
against 0.785 with 500 hidden units) for a 45 kB file. With 2000 hidden units and the same
training it reaches 0.789.

The hidden layer is stored as its seed. `elm_layer` rebuilds it with a 32-bit generator
(Mulberry32) that gives the same numbers on every machine. The MATLAB forecasts match the
reference implementation used for the study to within $10^{-7}$.

## Error metrics

For each horizon and method, over the scored points ($e = \hat y - y$):

| metric | definition | |
|---|---|---|
| RMSE | $\sqrt{\frac1n \sum e^2}$ | lower is better |
| MAE | $\frac1n \sum \lvert e\rvert$ | lower is better |
| MBE | $\frac1n \sum e$ | closer to 0 is better |
| NICE$^k$, $k = 1, 2, 3$ | $\left(\sum \lvert e\rvert^k \,/\, \sum \lvert e_{\text{pers}}\rvert^k\right)^{1/k}$ | lower is better |
| NICE$^\Sigma$ | $(\text{NICE}^1 + \text{NICE}^2 + \text{NICE}^3)/3$ | lower is better |
| mean gamma | mean of $\gamma$ over the scored pixels of a map | lower is better |
| gamma passing rate | share of scored pixels of a map with $\gamma \le 1$ | higher is better |

NICE compares each method with persistence on the same points: below 1, the method does better
than persistence.

**Gamma index.** It needs full maps. For a forecast map, at each scored pixel $r$,

$$\gamma(r) = \min_{r'} \sqrt{\frac{\lVert r - r'\rVert^2}{\Delta d^2} + \frac{\big(\hat y(r) - y(r')\big)^2}{\Delta I^2}},$$

over the measured daytime pixels $r'$ within $\lceil 1.5\,\Delta d \rceil$ pixels of $r$ (a border
of that width is excluded). A pixel passes if $\gamma(r) \le 1$. Defaults: $\Delta d = 2$
pixels (5 km) and $\Delta I = 0.1$ in $k_c$ (10 % of a clear sky), hence a radius of 3 pixels;
both are arguments of `gamma_map` and `score_image` (`dta`, `dI`).

**Two ways of averaging.** `metric` pools all scored points of all pixels. The scores of the
study (table below) were computed map by map over the 65536 pixels, then averaged over the
maps, each map counting the same. The two give close but different values.

## Results on 2024

Scores of the study, map by map over the full image, mean over the 24 horizons, 6075 origins
(the round hours of 2024 with at least one daytime target at the SIRTA), targets with solar
elevation >= 5 degrees. The ELM row is the model with 500 hidden units; the published model
(2000 units) is better (see above).

| method | RMSE | MAE | MBE | mean gamma | gamma passing rate |
|---|---|---|---|---|---|
| | lower is better | lower is better | closer to 0 | lower is better | higher is better |
| Persistence | 0.3227 | 0.2468 | 0.0798 | 1.786 | 0.512 |
| BLEND-LS | 0.2707 | 0.2122 | 0.0256 | 1.531 | 0.492 |
| CLIPER | 0.2645 | 0.2289 | 0.0231 | 1.712 | 0.373 |
| ELM | 0.2497 | 0.2080 | 0.0187 | 1.520 | 0.436 |

These are **in-sample** scores: the ELM, CLIPER and BLEND-LS were fitted on 2024. A drop of
about 2 % is expected on another year. The ELM and CLIPER give smoother maps than persistence:
better RMSE and mean gamma, lower gamma passing rate.

## Pixel positions

Only $k_c$ is provided with the maps. The SIRTA (48.713 N, 2.208 E, BSRN station PAL) is at the
centre of pixel row 129, column 129, and pixels are 2.5 km wide. North up and east right were
deduced from the motion of sunrise and sunset across the maps. `pixel_grid` gives approximate
latitudes and longitudes from a tangent plane centred on the SIRTA; the exact projection of the
maps is not known, so positions can be off by a few km near the edges. The solar elevation
used by the rules is computed from these positions.

## Licence and citation

Code: PolyForm Noncommercial 1.0.0. Weights: CC BY-NC 4.0. See `LICENSE.md`.
Please cite this repository with `CITATION.cff`.

The computations were performed on the National Platform for Artificial Intelligence of the
Republic of Serbia, hosted at the Government Data Centre in Kragujevac by the Office for IT and
eGovernment. We thank its team for their support.

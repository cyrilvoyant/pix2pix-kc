# Mines Paris - PSL Pix2Pix: pixel-wise kc forecasts, 15 min to 6 h

MATLAB code and 2024 weights to forecast the clear-sky index $k_c$ on 256 x 256 maps
(2.5 km pixels, centred on the SIRTA observatory near Paris), every 15 min, at 24 horizons from
+15 min to +6 h. Each pixel is forecast from its own past only (no spatial information).

Six methods are included: persistence, BLEND-LS, CLIPER and three extreme learning machines
(ELM S1, S2, S3). The code also computes the error metrics used in the study (RMSE, MAE, MBE,
NICE, gamma index) and draws the figures.

The repository contains the forecasting and scoring code and the fitted weights. It does not
contain any data, nor the training code.

## Contents

```
pix2pix.m          main script: forecasts, errors, figures (run it with publish)
matlab/            functions
  prepare_inputs.m   kc time series -> model inputs (fixed rules below)
  forecast.m         the six forecasts for every round UTC hour
  load_weights.m     reads the weights of the requested pixels
  elm_layer.m        rebuilds the hidden layer of an ELM from its seed
  elm_predict.m      ELM forward pass
  calendar_clocks.m  calendar inputs of the ELM
  solar_elevation.m  solar elevation
  pixel_grid.m       approximate latitude and longitude of the pixels
  metric.m           RMSE, MAE, MBE, NICE, gamma index, per horizon and method
  gamma_map.m        2D gamma index of one map
  score_image.m      errors of one forecast map against the measured map (RMSE, MAE, MBE, gamma)
  plot_metric.m      metrics versus horizon
  method_colors.m    one colour per method
  new_figure.m       figure of a given size
  measured_color.m   colour of the measured curve (black or white, depending on the theme)
examples/          four example scripts
weights/           put the weights here (see below)
LICENSE.md, CITATION.cff
```

## Requirements

MATLAB R2020b or later. No toolbox.
About 4 GB of disk space for the weights. Memory: one year for one image row (256 pixels)
needs about 4 GB of RAM.

## What to put in the local folder

After cloning the repository and downloading the weights, the folder must look like this:

```
pix2pix/
  pix2pix.m
  matlab/              (from the repository)
  examples/            (from the repository)
  weights/
    s1.mat
    s2.mat
    cliper.mat
    s3/                128 files s3_00001_00512.mat ... s3_65025_65536.mat
    blend_ls/          128 files blend_ls_00001_00512.mat ... blend_ls_65025_65536.mat
  kc_sirta.mat         SIRTA pixel, 2024 (in the repository)
  kc_data.mat          your data (see below)
```

The weights are not stored on GitHub (about 3 GB). They are sent on request by the authors as
two zip files, `weights_2024_part1.zip` and `weights_2024_part2.zip`. Unzip both in the
repository folder: together they create `weights/` as above.

`kc_sirta.mat` (the SIRTA pixel, 2024, 50 kB) comes with the repository: `pix2pix.m` and
`example_1_sirta.m` run on it as soon as the weights are unzipped. Larger example files, ready to
use, can be sent with the weights (`example_data.zip`). Unzip it in
the repository folder:

| file | content | used by |
|---|---|---|
| `kc_data.mat` | image row 129 (256 pixels, through the SIRTA), 2024 | `pix2pix.m` with `data_file = 'kc_data.mat'` |
| `kc_row129.mat` | same as `kc_data.mat` | `examples/example_2_row.m` |
| `kc_map_2days.mat` | all 65536 pixels, 14 and 15 July 2024 | `examples/example_3_map.m` |
| `kc_my_pixels.mat` | 3 x 3 pixels around the SIRTA, 2024 | `examples/example_4_my_pixels.m` |

The examples load their file from their own folder: copy the `kc_*.mat` files used by an example
into `examples/` before running it. With these files, `publish('pix2pix.m')` runs as is; with your
own data, write a file in the same format (next section).

## Input data

One MATLAB file with three variables:

| variable | size | content |
|---|---|---|
| `kc` | T x P | measured $k_c$, one row per 15-min step of the whole year, from 1 January 00:00 UTC (T = 35040, or 35136 in a leap year). `NaN` = missing. |
| `year` | 1 x 1 | the year |
| `pixels` | 1 x P | pixel number of each column of `kc` |

Pixel numbers: the image is numbered row by row from the north-west corner,

$$p = 256\,(\text{row} - 1) + \text{column}, \qquad p = 1, \dots, 65536 .$$

Row 1 is the northern edge, column 1 the western edge. The SIRTA is the centre of the image:
row 129, column 129, $p = 32897$. Row 129 is $p = 32769, \dots, 33024$.

Times are UTC. Night values may be missing (`NaN`): the rules below handle them.

To forecast a single day on many pixels (a full map, for instance), a year is not needed: give
two days of data and their start time, `prepare_inputs(kc, year, pixels, start)` (see
`examples/example_3_map.m`).

## Running it, step by step

1. Put the weights and `kc_data.mat` in the folder as shown above.
2. Open MATLAB in the repository folder.
3. If needed, edit section 1 of `pix2pix.m` (name of the data file, horizon of the series
   plots).
4. In the Command Window:

   ```matlab
   publish('pix2pix.m')
   ```

   MATLAB runs the script section by section and writes a report, `html/pix2pix.html`, with the
   code, the printed results and every figure. Open it in a web browser:

   ```matlab
   web('html/pix2pix.html')
   ```

   Typing `pix2pix` instead runs the same script without the report.

The script

* checks that the weight files it needs are there and lists them (section 2),
* prepares the inputs (section 3),
* computes the six forecasts at every round UTC hour of the year (section 4),
* computes the errors per horizon and draws them (section 5),
* draws one full forecast at 15-min steps, a series at a fixed horizon, scatter plots and,
  for a row of pixels, an image of the row through one day (sections 6 to 9),
* saves everything to `pix2pix_results.mat` (section 10).

The examples in `examples/` work the same way (`cd examples`, then for instance
`publish('example_1_sirta.m')`):

| script | what it does |
|---|---|
| `example_1_sirta.m` | one pixel (SIRTA): forecasts, series, scatter plot, errors versus horizon |
| `example_2_row.m` | image row 129: errors with the gamma index along the row, image of the row through one day |
| `example_3_map.m` | full 256 x 256 map from one origin, measured and forecast maps, 2D gamma index of each method |
| `example_4_my_pixels.m` | pixels chosen by row and column, one month of origins, export to a CSV table |
| `example_5_one_image.m` | one measured image and one forecast image (256 x 256) for the same time: scores and gamma map (run example 3 first) |

The functions can also be called directly:

```matlab
addpath('matlab')
load('kc_data.mat')                                   % kc, year, pixels
D = prepare_inputs(kc, year, pixels);
F = forecast(D, 'weights');                           % F.pred: origins x 24 x pixels x 6
[lat, lon] = pixel_grid();
R = metric(F.measured, F.pred, F.time, lat(pixels), lon(pixels));
plot_metric(R, F.horizon, F.methods)
```

## Output of `forecast`

| field | size | content |
|---|---|---|
| `time` | N x 1 | origin times (datenum, UTC); target of horizon h: `time + horizon(h)/1440` |
| `horizon` | 1 x 24 | 15, 30, ..., 360 minutes |
| `methods` | 1 x 6 | persistence, blend_ls, elm_s1, elm_s2, elm_s3, cliper |
| `pred` | N x 24 x P x 6 | forecasts |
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
* **Same points for all methods.** A point is scored only if all methods have a forecast.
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
of days of the year. With $W$ (500 x 100) and $\mathbf b$ (500) drawn uniformly in $[-1, 1]$ and
$[0, 1]$,

$$\mathbf z_k = \max(0,\; W \mathbf u_k + \mathbf b), \qquad
\hat y_{k+h} = \min\!\big(\max(0,\; s_h\, \boldsymbol\beta_h^\top \mathbf z_k + m_h),\; c\big),$$

for the 24 horizons at once. $\boldsymbol\beta$ (500 x 24) is obtained by ridge regression on the
standardised targets (mean $m_h$, standard deviation $s_h$), $c$ is the maximum of the training
series.

Training protocol (2024, 15-min steps): 500 hidden neurons; one ridge parameter shared by the
24 outputs, chosen in $\{10^{-8}, \dots, 10^{6}\}$ by 5-fold time-ordered cross-validation
(each fold trained on the past only), the validation error counting daytime targets only;
10 random hidden layers tried, the one with the lowest cross-validation error kept; final fit
on the whole year. The three variants:

* **S1**: one model, trained at the SIRTA pixel, used for every pixel;
* **S2**: one model, trained on 35040 (pixel, time) samples drawn at random over the image and
  the year, used for every pixel;
* **S3**: one model per pixel, trained on that pixel.

At the SIRTA, S1 and S3 are the same model.

The hidden layer of each model is stored as its seed. `elm_layer` rebuilds it with a 32-bit
generator (Mulberry32) that gives the same numbers on every machine. The MATLAB forecasts match
the reference implementation used for the study to within $10^{-7}$.

## Error metrics

For each horizon and method, over the scored points ($e = \hat y - y$):

| metric | definition | |
|---|---|---|
| RMSE | $\sqrt{\frac1n \sum e^2}$ | lower is better |
| MAE | $\frac1n \sum \lvert e\rvert$ | lower is better |
| MBE | $\frac1n \sum e$ | closer to 0 is better |
| NICE$^k$, $k = 1, 2, 3$ | $\left(\sum \lvert e\rvert^k \,/\, \sum \lvert e_{\text{pers}}\rvert^k\right)^{1/k}$ | lower is better |
| NICE$^\Sigma$ | $(\text{NICE}^1 + \text{NICE}^2 + \text{NICE}^3)/3$ | lower is better |
| mean gamma | mean of $\gamma$ over the scored pixels | lower is better |
| gamma passing rate | share of scored pixels with $\gamma \le 1$ | higher is better |

NICE compares each method with persistence on the same points: below 1, the method does better
than persistence.

**Gamma index.** For a forecast map, at each scored pixel $r$ (a 3-pixel border excluded),

$$\gamma(r) = \min_{r'} \sqrt{\frac{\lVert r - r'\rVert^2}{\Delta d^2} + \frac{\big(\hat y(r) - y(r')\big)^2}{\Delta k_c^2}},
\qquad \Delta d = 2 \text{ pixels},\; \Delta k_c = 0.1,$$

over the measured daytime pixels $r'$ within 3 pixels of $r$. A pixel passes if
$\gamma(r) \le 1$: the forecast value is found in the measured map within 0.1 of $k_c$ and a few
pixels. `gamma_map` computes it on a full map (2D, disc of radius 3 pixels). `metric` computes
it along an image row (1D) when the pixels are consecutive pixels of one row; the 1D values are
not comparable with the 2D ones.

**Two ways of averaging.** `metric` pools all scored points of all pixels. The scores of the
study (table below) were computed map by map over the 65536 pixels, then averaged over the
maps, each map counting the same. The two give close but different values.

## Results on 2024

Scores of the study, map by map over the full image, mean over the 24 horizons, 6075 origins
(the round hours of 2024 with at least one daytime target at the SIRTA), targets with solar
elevation >= 5 degrees.

| method | RMSE | MAE | MBE | mean gamma | gamma passing rate |
|---|---|---|---|---|---|
| | lower is better | lower is better | closer to 0 | lower is better | higher is better |
| Persistence | 0.3227 | 0.2468 | 0.0798 | 1.786 | 0.512 |
| BLEND-LS | 0.2707 | 0.2122 | 0.0256 | 1.531 | 0.492 |
| ELM S1 | 0.2511 | 0.2096 | 0.0158 | 1.532 | 0.430 |
| ELM S2 | 0.2497 | 0.2080 | 0.0187 | 1.520 | 0.436 |
| ELM S3 | 0.2444 | 0.2032 | 0.0204 | 1.486 | 0.445 |

At +6 h the RMSE is about 0.28 for the ELMs and 0.42 for persistence.

These are **in-sample** scores: the ELMs and BLEND-LS were fitted on 2024. A drop of about 2 %
is expected on another year. The ELMs give smoother maps than persistence: better RMSE and mean
gamma, lower gamma passing rate.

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

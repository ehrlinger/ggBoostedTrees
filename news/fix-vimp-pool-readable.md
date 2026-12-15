* `plot()` of a pooled `gg_boost_vimp_pool` stays readable with many
  covariates. A new `top_n` argument (default 15; `NULL` draws every one)
  caps the rows drawn. Every covariate that cleared its shadow band in some
  run is always drawn, even past `top_n`; the remaining rows go to the largest
  median margin in any panel. The caption says how many of how many are
  shown. This changes the default figure for a pool of more than 15
  covariates: pass `top_n = NULL` for the old every-covariate figure.
* A row that cleared its band in no run is now left unlabelled instead of
  reading `0/N`. A tie in the ordering goes to the covariate that cleared in
  more runs, not to the alphabet.
* Before, 40 covariates over three ordinal thresholds drew 120 rows in the
  templates' 6.5 x 7 in figure, and the names and `k/N` labels printed over
  each other. The x axis stays shared across panels, so a component whose
  covariates all sit at the noise band is not stretched to look like more.

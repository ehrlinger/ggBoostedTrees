* `plot()` of a pooled `gg_boost_vimp_pool` stays readable with many
  covariates. A new `top_n` argument (default 15; `NULL` draws every one)
  keeps the covariates ranked highest by the plot's own ordering, the largest
  median margin in either panel, and the caption says how many of how many are
  shown. A row that cleared its band in no run is now left unlabelled instead
  of reading `0/N`. Before, 40 covariates over three ordinal thresholds drew
  120 rows in the templates' 6.5 x 7 in figure, and the names and `k/N`
  labels printed over each other. The x axis stays shared across panels, so a
  component whose covariates all sit at the noise band is not stretched to
  look like more.

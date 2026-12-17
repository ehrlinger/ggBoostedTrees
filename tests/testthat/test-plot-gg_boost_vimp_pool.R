pooled_fixture <- function() {
  gg_boost_vimp(list(
    a = vimp_shadow_fixture(), # nolint: object_usage_linter. A test helper.
    b = vimp_shadow_fixture(shadow_main = c(0.015, 0),
                            shadow_inter = c(0.035, 0)),
    c = vimp_shadow_fixture(shadow_main = c(-0.02, -0.01),
                            shadow_inter = c(0.5, 0.1))
  ))
}

test_that("plot is an alias for autoplot", {
  gg <- pooled_fixture()

  b1 <- ggplot2::ggplot_build(plot(gg))
  b2 <- ggplot2::ggplot_build(ggplot2::autoplot(gg))

  expect_equal(b1$data, b2$data)
  expect_equal(b1$layout$layout, b2$layout$layout)
})

test_that("the renderer rejects a foreign object", {
  expect_error(plot.gg_boost_vimp_pool(data.frame(x = 1)),
               "gg_boost_vimp_pool")
})

test_that("each box is drawn from the extracted percentiles", {
  gg <- pooled_fixture()
  box <- layer_of(ggplot2::autoplot(gg), "GeomBoxplot")

  expect_identical(nrow(box), nrow(gg))
  expect_setequal(box$xmiddle, gg$q50)
  expect_setequal(box$xmin, gg$q15)
  expect_setequal(box$xmax, gg$q85)
  expect_setequal(box$xlower, gg$q25)
  expect_setequal(box$xupper, gg$q75)
})

test_that("every run is drawn as a point at its margin", {
  gg <- pooled_fixture()
  pts <- layer_of(ggplot2::autoplot(gg), "GeomPoint")

  expect_identical(nrow(pts), nrow(attr(gg, "runs")))
  expect_setequal(pts$x, attr(gg, "runs")$margin)
})

test_that("each row is labelled with the runs that cleared the band", {
  gg <- pooled_fixture()
  txt <- layer_of(ggplot2::autoplot(gg), "GeomText")

  cleared <- gg$n_detected > 0
  expect_setequal(txt$label[txt$label != ""],
                  paste0(gg$n_detected[cleared], "/", gg$n_runs[cleared]))
  expect_true("3/3" %in% txt$label)
})

test_that("a row that cleared in no run is left unlabelled", {
  gg <- pooled_fixture()
  txt <- layer_of(ggplot2::autoplot(gg), "GeomText")

  expect_true(any(gg$n_detected == 0))
  expect_identical(sum(txt$label == ""), sum(gg$n_detected == 0))
  expect_false(any(grepl("^0/", txt$label)))
})

# A pool of 20 covariates over 10 runs. v01 to v19 sit tightly just under
# their band and never clear it, v01 highest. v20 is borderline: it clears in
# runs 1 to 3 and falls far below in the rest, so its median is the lowest.
wide_pool_fixture <- function(n_runs = 10L) {
  v0 <- vimp_fixture() # nolint: object_usage_linter. A test helper.
  vars <- sprintf("v%02d", 1:20)
  one_run <- function(r) {
    imp <- c(-0.01 - (0:18) * 1e-4, if (r <= 3L) 0.1 else -1)
    shadow <- c(0, 0)
    v <- v0
    v$main <- matrix(c(imp, shadow), ncol = 1,
                     dimnames = list(c(vars, "shadow1.v01", "shadow1.v02"),
                                     colnames(v0$main)))
    v$interaction <- matrix(c(imp, shadow), ncol = 1,
                            dimnames = list(paste0(c(vars, "shadow1.v01",
                                                     "shadow1.v02"), ":time"),
                                            colnames(v0$interaction)))
    v$x.var.names <- c(vars, "shadow1.v01", "shadow1.v02")
    v
  }
  gg_boost_vimp(lapply(seq_len(n_runs), one_run))
}

test_that("top_n fills the rows left by cleared covariates in rank order", {
  gg <- wide_pool_fixture()
  p <- ggplot2::autoplot(gg, top_n = 4)

  # v20 (cleared, lowest median) plus the three largest medians; v20 still
  # sits at the bottom of the ordering.
  expect_identical(p$scales$get_scales("y")$limits,
                   c("v20", "v03", "v02", "v01"))
  kept <- c("v01", "v02", "v03", "v20")
  box <- layer_of(p, "GeomBoxplot")
  expect_identical(nrow(box), sum(gg$variable %in% kept))
  pts <- layer_of(p, "GeomPoint")
  runs <- attr(gg, "runs")
  expect_identical(nrow(pts), sum(runs$variable %in% kept))
  expect_match(p$labels$caption, "The 4 of 20 covariates: every one that")
})

test_that("top_n at or above the covariate count changes nothing", {
  gg <- pooled_fixture()
  p_all <- ggplot2::autoplot(gg, top_n = NULL)
  p_big <- ggplot2::autoplot(gg, top_n = 4)

  expect_identical(p_big$scales$get_scales("y")$limits,
                   c("x4", "x3", "x2", "x1"))
  expect_equal(ggplot2::ggplot_build(p_all)$data,
               ggplot2::ggplot_build(p_big)$data)
  expect_no_match(p_big$labels$caption, "covariates with the largest")
})

test_that("top_n is validated", {
  gg <- pooled_fixture()
  for (bad in list(0, -1, 1.5, NA, c(2, 3), "5")) {
    expect_error(ggplot2::autoplot(gg, top_n = bad), "`top_n` must be")
  }
})

test_that("zero is drawn as the reference every run was judged against", {
  vline <- layer_of(ggplot2::autoplot(pooled_fixture()), "GeomVline")

  expect_true(all(vline$xintercept == 0))
})

test_that("variables run top to bottom by their largest median margin", {
  p <- ggplot2::autoplot(pooled_fixture())

  # ggplot draws the first level at the bottom: x1 (main) and x2
  # (interaction) have the largest medians and sit at the top.
  expect_identical(p$scales$get_scales("y")$limits,
                   c("x4", "x3", "x2", "x1"))
})

test_that("the axis and caption say what is drawn", {
  gg <- pooled_fixture()
  p <- ggplot2::autoplot(gg)

  expect_identical(p$labels$x,
                   paste0(attr(gg, "metric"), " minus the run's shadow band"))
  expect_match(p$labels$caption, "^3 runs, each judged against its own")
})

test_that("components are side-by-side panels with readable titles", {
  p <- ggplot2::autoplot(pooled_fixture())
  layout <- ggplot2::ggplot_build(p)$layout$layout

  expect_identical(nrow(layout), 2L)
  expect_identical(as.character(layout$component),
                   c("main", "interaction"))
})

test_that("point size can be overridden through ...", {
  p <- ggplot2::autoplot(pooled_fixture(), size = 4)
  pts <- layer_of(p, "GeomPoint")

  expect_true(all(pts$size == 4))
})

test_that("the pooled importance plot is stable", {
  skip_on_cran()
  skip_if_not_installed("vdiffr")

  vdiffr::expect_doppelganger(
    "pooled-vimp", ggplot2::autoplot(pooled_fixture())
  )
})

test_that("a row subset draws only the runs for the cells it keeps", {
  gg <- pooled_fixture()
  main <- gg[gg$component == "main", ]
  p <- ggplot2::autoplot(main)

  pts <- layer_of(p, "GeomPoint")
  expect_identical(nrow(pts), 12L)
  expect_identical(nrow(ggplot2::ggplot_build(p)$layout$layout), 1L)
})

test_that("the default top_n caps a wide pool at 15 rows", {
  gg <- wide_pool_fixture()
  expect_true(all(gg$n_detected[gg$variable != "v20"] == 0))
  p <- ggplot2::autoplot(gg)
  limits <- p$scales$get_scales("y")$limits

  expect_length(limits, 15L)
  expect_match(p$labels$caption, "The 15 of 20 covariates")
})

test_that("a covariate that cleared in some run is never hidden", {
  gg <- wide_pool_fixture()
  # v20 has the lowest median of all 20 but cleared in 3 of 10 runs.
  expect_identical(max(gg$n_detected[gg$variable == "v20"]), 3L)

  for (n in c(1, 5, 15)) {
    limits <- ggplot2::autoplot(gg, top_n = n)$scales$get_scales("y")$limits
    expect_true("v20" %in% limits)
    expect_length(limits, n)
  }
  # The rest of the rows go to the largest medians, v01 first.
  limits <- ggplot2::autoplot(gg, top_n = 3)$scales$get_scales("y")$limits
  expect_setequal(limits, c("v20", "v01", "v02"))
  txt <- layer_of(ggplot2::autoplot(gg, top_n = 3), "GeomText")
  expect_true("3/10" %in% txt$label)
})

test_that("more covariates cleared than top_n draws every one of them", {
  gg <- pooled_fixture()
  cleared <- unique(as.character(gg$variable[gg$n_detected > 0]))
  expect_gt(length(cleared), 1L)
  limits <- ggplot2::autoplot(gg, top_n = 1)$scales$get_scales("y")$limits

  expect_setequal(limits, cleared)
})

test_that("a tie in the median goes to the covariate that cleared more", {
  gg <- pooled_fixture()
  gg$q50 <- 0
  p <- ggplot2::autoplot(gg, top_n = NULL)
  limits <- p$scales$get_scales("y")$limits
  most <- tapply(gg$n_detected, as.character(gg$variable), max)

  # The top row (last level) cleared in the most runs.
  expect_identical(unname(most[limits[length(limits)]]), max(most))
})

test_that("top_n applies after a row subset of the frame", {
  gg <- wide_pool_fixture()
  main <- gg[gg$component == "main", ]
  p <- ggplot2::autoplot(main, top_n = 3)

  expect_identical(nrow(ggplot2::ggplot_build(p)$layout$layout), 1L)
  pts <- layer_of(p, "GeomPoint")
  expect_identical(nrow(pts), 3L * 10L)
  expect_match(p$labels$caption, "The 3 of 20 covariates")
})

test_that("no caption line is long enough to run off a 6.5 in figure", {
  # ggplot neither wraps a caption nor keeps it inside the plot: a line wider
  # than the panels ran off the left edge in the templates' figure.
  p <- ggplot2::autoplot(wide_pool_fixture(), top_n = 4L)
  lines <- strsplit(p$labels$caption, "\n")[[1]]
  expect_gte(length(lines), 5L)
  expect_true(all(nchar(lines) < 60L))
})

test_that("the time-effect line wraps when there are many responses", {
  # One median time effect per response, joined on one line: four or more
  # responses (an ordinal outcome with five grades) ran past 60 characters.
  # Three cannot: format() pads them to at most nine characters each.
  gg <- wide_pool_fixture()
  attr(gg, "time.effect") <- c(-0.000123, -0.0106, -0.0268, 0.00139)
  p <- ggplot2::autoplot(gg)
  lines <- strsplit(p$labels$caption, "\n")[[1]]
  expect_true(all(nchar(lines) < 60L))
  te <- lines[seq(grep("^Median overall time effect", lines), length(lines))]
  expect_match(paste(te, collapse = " "),
               "-0.000123.*-0.010600.*-0.026800.*0.001390")
})

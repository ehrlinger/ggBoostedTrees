#' Plot a \code{\link{gg_boost_vimp_pool}} object
#'
#' Pooled variable importance: for each covariate, the spread over runs of its
#' importance minus that run's shadow band, with the share of runs in which it
#' cleared the band.
#'
#' @details
#' The layout follows \code{\link{plot.gg_boost_vimp}}: one panel for the main
#' effect and one for the interaction with time, sharing a variable axis, with
#' covariates running top to bottom by the largest median they reach in any
#' panel, ties broken by the most runs that cleared the band.
#'
#' Each run has its own band, so the runs are not drawn on the importance
#' scale against one shaded band. Instead the x axis is the margin over the
#' band: each run's importance minus the band of that run and panel. Zero is
#' then the line every run was judged against, and a run right of it cleared
#' its band. The box spans the 25th to 75th percentile of the margin across
#' runs, the whiskers the 15th to 85th, and each run is a small point. The
#' label at the right of each row, such as `18/50`, counts the runs that
#' cleared the band; a row that cleared in no run is left unlabelled.
#'
#' With many covariates the rows crowd each other, and more so with a panel
#' row per response component. `top_n` caps the rows drawn, filling them in
#' that same ordering, but never hides a covariate that cleared its band in
#' any run of any panel: those are always drawn, even past `top_n`, because a
#' borderline covariate has a wide spread and a low median and would otherwise
#' rank below steady noise. The caption says how many of how many are shown.
#' The x axis stays shared across panels, so a component whose covariates all
#' sit at the noise band is not stretched to look like more.
#'
#' A box well right of zero is a covariate that clears the band in nearly
#' every run; one straddling zero is borderline, and its verdict from any
#' single run is not to be trusted. The share is a measure of stability, not
#' a test.
#'
#' The x axis is labelled with the `metric` attribute. The caption gives the
#' number of runs and, when every run records one, the median overall time
#' effect. The returned plot carries no theme.
#'
#' @param object A \code{\link{gg_boost_vimp_pool}} object.
#' @param x A \code{\link{gg_boost_vimp_pool}} object.
#' @param ... Passed to \code{\link[ggplot2]{geom_point}} for the run points.
#' @param top_n The number of covariates to draw, or `NULL` for every one.
#'   Default 15. Every covariate that cleared its band in some run is drawn;
#'   the rest of the `top_n` rows go to those with the largest median margin
#'   in any panel. More than `top_n` rows are drawn when more covariates than
#'   that cleared.
#'
#' @return A `ggplot` object.
#'
#' @seealso \code{\link{gg_boost_vimp_pool}}, \code{\link{plot.gg_boost_vimp}}
#'
#' @examples
#' \donttest{
#' sim <- boostmtree::simLong(n = 25, n.time = 4, model = 1)$data.list
#' x <- boost_shadow(sim$features, sim$id, k = 2)
#' fit <- boostmtree::boostmtree(
#'   x = x, tm = sim$time, id = sim$id, y = sim$y,
#'   M = 50, cv.flag = TRUE, verbose = FALSE
#' )
#' runs <- lapply(1:3, function(i) boostmtree::vimp.boostmtree(fit))
#' plot(gg_boost_vimp(runs))
#' }
#'
#' @importFrom ggplot2 geom_boxplot scale_x_continuous expansion
#' @export
autoplot.gg_boost_vimp_pool <- function(object, ..., top_n = 15L) {
  .boost_check_gg(object, "gg_boost_vimp_pool")
  if (!is.null(top_n) && (!is.numeric(top_n) || length(top_n) != 1L ||
                            is.na(top_n) || top_n < 1 ||
                            top_n != round(top_n))) {
    stop("`top_n` must be NULL or a single whole number of at least 1.",
         call. = FALSE)
  }
  runs <- attr(object, "runs")
  # A row subset of the frame keeps the whole runs attribute; draw only the
  # runs for the cells still in the frame.
  cell_key <- function(d) {
    paste(d$variable, d$component, d$response, sep = "\r")
  }
  runs <- runs[cell_key(runs) %in% cell_key(object), , drop = FALSE]

  # Most important at the top, as in the single-run figure; a tie in the
  # median goes to the covariate that cleared its band in more runs.
  variable <- as.character(object$variable)
  by_median <- tapply(object$q50, variable, max, na.rm = TRUE)
  by_cleared <- tapply(object$n_detected, variable, max)[names(by_median)]
  var_levels <- names(by_median)[order(by_median, by_cleared)]
  # The same ranking fills the rows kept, the last levels drawn at the top, but
  # a covariate that cleared in any run is never dropped: a borderline one has
  # a low median and would otherwise rank below steady noise.
  n_variables <- length(var_levels)
  if (!is.null(top_n) && n_variables > top_n) {
    cleared <- var_levels[by_cleared[var_levels] > 0]
    rest <- setdiff(var_levels, cleared)
    keep <- c(cleared, utils::tail(rest, max(0, top_n - length(cleared))))
    var_levels <- var_levels[var_levels %in% keep]
    object <- object[as.character(object$variable) %in% var_levels, ,
                     drop = FALSE]
    runs <- runs[as.character(runs$variable) %in% var_levels, , drop = FALSE]
  }
  object$variable <- factor(as.character(object$variable), levels = var_levels)
  runs$variable <- factor(as.character(runs$variable), levels = var_levels)
  # A row that cleared in no run is left unlabelled, so the labels that remain
  # are the ones worth reading; the caption says so.
  object$label <- ifelse(object$n_detected > 0,
                         paste0(object$n_detected, "/", object$n_runs), "")

  metric <- attr(object, "metric") %||% "Importance"
  caption <- .vimp_pool_caption(attr(object, "n_runs") %||% max(object$n_runs),
                                attr(object, "time.effect"),
                                shown = length(var_levels),
                                total = n_variables)

  point_args <- list(
    data = runs,
    mapping = ggplot2::aes(x = .data[["margin"]], y = .data[["variable"]]),
    size = 1, alpha = 0.5, inherit.aes = FALSE
  )
  dots <- list(...)
  point_args[names(dots)] <- dots

  gg_plt <- ggplot2::ggplot(object, ggplot2::aes(y = .data[["variable"]])) +
    ggplot2::geom_vline(xintercept = 0, colour = "grey40") +
    ggplot2::geom_boxplot(
      ggplot2::aes(
        xmin = .data[["q15"]], xlower = .data[["q25"]],
        xmiddle = .data[["q50"]], xupper = .data[["q75"]],
        xmax = .data[["q85"]], group = .data[["variable"]]
      ),
      stat = "identity", orientation = "y", width = 0.6, fill = "grey90"
    ) +
    do.call(ggplot2::geom_point, point_args) +
    ggplot2::geom_text(
      ggplot2::aes(label = .data[["label"]]),
      x = Inf, hjust = 1.1, size = 3
    ) +
    # Room at the right for the k/N labels, clear of the boxes and points.
    ggplot2::scale_x_continuous(
      expand = ggplot2::expansion(mult = c(0.05, 0.3))
    ) +
    ggplot2::scale_y_discrete(limits = var_levels) +
    ggplot2::labs(x = paste0(metric, " minus the run's shadow band"),
                  y = NULL, caption = caption)

  labeller <- ggplot2::as_labeller(c(
    main = "Main effect", interaction = "Interaction with time"
  ))
  if (nlevels(object$response) > 1L) {
    gg_plt + ggplot2::facet_grid(
      response ~ component,
      labeller = ggplot2::labeller(component = labeller)
    )
  } else {
    gg_plt + ggplot2::facet_wrap(~ component, labeller = labeller)
  }
}

#' @rdname autoplot.gg_boost_vimp_pool
#' @export
plot.gg_boost_vimp_pool <- function(x, ...) {
  autoplot.gg_boost_vimp_pool(x, ...)
}

# Caption lines: how many runs, what the box and label mean, and the median
# overall time effect. Each line stays short (under 60 characters): ggplot
# aligns a caption to the panels' right edge and does not wrap it, so a long
# line ran off the left of the figure at the templates' 6.5 in width.
.vimp_pool_caption <- function(n_runs, time_effect, shown = NULL,
                               total = NULL) {
  lines <- c(
    paste0(n_runs, " runs, each judged against its own shadow band"),
    "k/N: the runs in which it cleared; no label, none did",
    "Box 25th to 75th percentile, whiskers 15th to 85th"
  )
  if (!is.null(shown) && !is.null(total) && shown < total) {
    lines <- c(lines,
               paste0("The ", shown, " of ", total,
                      " covariates: every one that cleared"),
               "in some run, then the largest median margins")
  }
  if (length(time_effect) > 0L && !anyNA(time_effect)) {
    lines <- c(lines, paste0("Median overall time effect: ",
                             paste(format(signif(time_effect, 3)),
                                   collapse = ", ")))
  }
  # The time-effect line has one value per response, so four or more ran
  # past 60 characters; wrapping every line keeps the promise for all of them.
  paste(unlist(lapply(lines, strwrap, width = 60L)), collapse = "\n")
}

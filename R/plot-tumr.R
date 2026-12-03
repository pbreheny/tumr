#' Process data to be used in plot(tumr_obj)
#'
#' @param time vector of time measurements
#' @param measure vector of tumor growth measurements
#'
#' @returns A list with cleaned measurements and event indicators
process_data <- function(time, measure) {
  if (length(time) != length(measure)) {
    stop("time and measure must have the same length.", call. = FALSE)
  }
  observed <- !is.na(measure)
  if (!any(observed)) {
    stop("Must have at least one non-missing value.", call. = FALSE)
  }
  idx <- seq_along(measure)
  first_obs <- min(idx[observed])
  last_obs <- max(idx[observed])
  measure_clean <- measure

  # Interpolate embedded missing values; leading missing values stay NA
  embedded <- !observed & idx > first_obs & idx < last_obs
  if (any(embedded)) {
    measure_clean[embedded] <- stats::approx(
      time[observed], measure[observed],
      xout = time[embedded], rule = 1
    )$y
  }

  # Carry forward trailing missing values, flagged as censored (event = 0)
  trailing <- idx > last_obs
  measure_clean[trailing] <- measure[last_obs]
  list(data_no_missing_values = measure_clean, missing_vector = as.numeric(!trailing))
}


#' Plot tumor volume or fold change over time
#'
#' @param x A `tumr` object created by [tumr()].
#' @param par Logical. If TRUE, use parametric median estimation. If FALSE, use nonparametric
#'   Kaplan-Meier estimation.
#' @param fold Logical. If TRUE, plot fold change instead of raw volume.
#' @param lld Optional lower limit of detection used to replace zero values. If NULL,
#'   the lower limit is calculated using [get_limit()].
#' @param panel Logical. If TRUE, display each treatment group
#'   in a separate facet. If FALSE, overlay all treatment
#'   groups in a single panel.
#' @param ind Logical. If TRUE, display individual tumor growth
#'   trajectories. Also enabled when panel = TRUE. Default is FALSE.
#' @param ... Additional arguments.
#'
#' @returns A ggplot object
#'
#' @examples
#' data(melanoma2)
#' melanoma2$months <- melanoma2$Day / (365 / 12)
#' mel2 <- tumr(melanoma2, ID, months, Volume, Treatment)
#' plot(mel2)
#' plot(mel2, par = FALSE)
#' plot(mel2, fold = TRUE)
#' plot(mel2, par = FALSE, fold = TRUE)
#' plot(mel2, par = FALSE, fold = FALSE, panel = TRUE)
#'
#' @export
plot.tumr <- function(x, par = TRUE, fold = FALSE, lld = NULL, panel = FALSE, ind = FALSE, ...) {
  value_col <- if (fold) "fold_change" else "volume"
  dat <- prep_plot_data(x, lld)
  med <- median_by_time(dat, x, value_col, par)
  plot_title <- sprintf(
    "%s over Time (%s Method)",
    if (fold) "Fold Change" else "Volume",
    if (par) "Parametric" else "Nonparametric"
  )
  draw_tumr_plot(dat, med, x, value_col, plot_title, show_ind = ind || panel, panel = panel)
}


# Complete the time grid, replace zeros, impute missing values, and compute
# fold change. Returns one row per subject x time with columns id, group,
# time, volume, event (1 = observed/interpolated, 0 = carried forward), and
# fold_change.
prep_plot_data <- function(x, lld = NULL) {
  id <- x$id
  time <- x$time
  measure <- x$measure
  group <- x$group

  dat <- x$data |>
    tidyr::complete(!!rlang::sym(id), !!rlang::sym(time)) |>
    dplyr::group_by(.data[[id]]) |>
    dplyr::arrange(.data[[time]], .by_group = TRUE) |>
    tidyr::fill(!!rlang::sym(group), .direction = "downup") |>
    dplyr::ungroup()

  if (any(dat[[measure]] == 0, na.rm = TRUE)) {
    dat[[measure]] <- replace_zeros(dat[[measure]], lld %||% get_limit(x))
  }

  dat |>
    dplyr::group_by(.data[[id]]) |>
    dplyr::group_modify(~ {
      processed <- process_data(.x[[time]], .x[[measure]])
      tibble::tibble(
        !!group := .x[[group]],
        !!time := .x[[time]],
        volume = processed$data_no_missing_values,
        event = processed$missing_vector
      )
    }) |>
    dplyr::mutate(fold_change = fold_change(.data$volume)) |>
    dplyr::ungroup()
}


# Fold change relative to the first non-missing value; NA if no usable baseline.
# Assumes `volume` is sorted by time.
fold_change <- function(volume) {
  baseline <- volume[!is.na(volume)][1]
  if (is.na(baseline) || baseline <= 0) {
    return(rep(NA_real_, length(volume)))
  }
  volume / baseline
}


# Median of x under right-censoring, assuming log(x) is normal.
median_par <- function(x, event) {
  if (length(x) == 0 || any(x <= 0) || all(event == 0)) {
    return(NA_real_)
  }
  if (all(event == 1) && length(unique(x)) == 1) {
    return(x[1])
  }
  fit <- tryCatch(
    survival::survreg(survival::Surv(log(x), event) ~ 1, dist = "gaussian"),
    warning = function(w) NULL,
    error = function(e) NULL
  )
  if (is.null(fit)) NA_real_ else exp(unname(stats::coef(fit)[1]))
}


# Kaplan-Meier median of x under right-censoring.
median_np <- function(x, event) {
  if (length(x) == 0) {
    return(NA_real_)
  }
  fit <- tryCatch(survival::survfit(survival::Surv(x, event) ~ 1), error = function(e) NULL)
  if (is.null(fit)) NA_real_ else unname(summary(fit)$table["median"])
}


# Median value at each time point within each group. The curve for a group is
# stopped from the first time point at which at least 60% of its subjects are
# censored onward. Returns only rows with a finite median.
median_by_time <- function(dat, x, value_col, parametric = TRUE) {
  id <- x$id
  time <- x$time
  group <- x$group
  estimate <- if (parametric) median_par else median_np

  group_size <- dat |>
    dplyr::distinct(.data[[group]], .data[[id]]) |>
    dplyr::count(.data[[group]], name = "group_n")

  dat |>
    dplyr::filter(!is.na(.data[[value_col]])) |>
    dplyr::group_by(.data[[time]], .data[[group]]) |>
    dplyr::summarise(
      MedianValue = estimate(.data[[value_col]], .data$event),
      censored_n = sum(.data$event == 0),
      .groups = "drop"
    ) |>
    dplyr::left_join(group_size, by = group) |>
    dplyr::arrange(.data[[group]], .data[[time]]) |>
    dplyr::group_by(.data[[group]]) |>
    dplyr::mutate(stopped = cumsum(.data$censored_n / .data$group_n >= 0.6) > 0) |>
    dplyr::ungroup() |>
    dplyr::filter(!.data$stopped, is.finite(.data$MedianValue))
}


# Assemble the ggplot: optional individual trajectories plus median curves.
draw_tumr_plot <- function(dat, med, x, value_col, plot_title, show_ind = FALSE, panel = FALSE) {
  id <- x$id
  time <- x$time
  group <- x$group
  p <- ggplot2::ggplot()
  if (show_ind) {
    data_ind <- dplyr::filter(dat, .data$event == 1, is.finite(.data[[value_col]]))
    p <- p +
      ggplot2::geom_line(
        data = data_ind,
        ggplot2::aes(
          x = .data[[time]],
          y = .data[[value_col]],
          group = .data[[id]],
          color = .data[[group]]
        ),
        alpha = 0.5
      )
  }
  p <- p +
    ggplot2::geom_line(
      data = med,
      ggplot2::aes(x = .data[[time]], y = .data[["MedianValue"]], color = .data[[group]]),
      linewidth = 1.2
    ) +
    ggplot2::labs(
      x = time,
      y = if (value_col == "fold_change") "Fold Change" else "Volume",
      title = plot_title,
      color = group
    ) +
    ggplot2::theme_bw() +
    ggplot2::theme(panel.border = ggplot2::element_blank())
  if (panel) {
    p <- p +
      ggplot2::facet_wrap(ggplot2::vars(!!rlang::sym(group)), axes = "all", axis.labels = "all") +
      ggplot2::theme(legend.position = "none")
  }
  p
}

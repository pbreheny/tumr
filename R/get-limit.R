#' Calculate the one-half of the minimum nonzero volume
#'
#' Calculates a lower detection limit based on the smallest nonzero observed
#' tumor volume. The limit is defined as one-half of the minimum nonzero
#' `Volume` value in the data.
#'
#' @param x The tumr object.
#'
#' @returns A numeric value as the lower detection limit.
#'
#' @examples
#' data(melanoma1)
#' melanoma1$months <- melanoma1$Day / (365 / 12)
#' mel1 <- tumr(melanoma1, ID, months, Volume, Treatment)
#' get_limit(mel1)
#'
#' @export
get_limit <- function(x) {
  values <- x$data[[x$measure]]
  positive <- values[!is.na(values) & values > 0]
  if (length(positive) == 0) {
    stop(
      "Cannot compute a detection limit: '", x$measure, "' has no positive values.",
      call. = FALSE
    )
  }
  min(positive) / 2
}


# Replace zero measurements with a lower limit of detection
replace_zeros <- function(values, lld) {
  values[!is.na(values) & values == 0] <- lld
  values
}

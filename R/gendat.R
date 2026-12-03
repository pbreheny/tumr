#' Generate tumor data: Time to reach endpoint
#'
#' @param n Number of mice per group
#' @param effect_size Vector of effect sizes, as a growth ratio (default: 2)
#' @param m Number of measurements per mouse (default: 3)
#' @param alpha Shape parameter for gamma distribution (default: 9)
#' @param sd Noise (standard deviation, default: 100)
#'
#' @returns y Observed measurements
#' @returns size Idealized 'true' size for each mouse at each time (no error)
#' @returns rate 'True' growth rate for each mouse (in data-generating mechanism)
#'
#' @keywords internal
#'
#' @examples
#' \dontrun{
#' dat <- gendat(5, effect_size = 2, m = 6)
#' matplot(dat$time, t(dat$y[, , 1]),
#'   lty = 1, type = "l",
#'   col = "#FF4E37", bty = "n", las = 1,
#'   ylab = expression("Tumor volume " * (mm^3)), xlab = "Day"
#' )
#' matplot(dat$time, t(dat$y[, , 2]),
#'   lty = 1,
#'   type = "l", col = "#008DFF", add = TRUE
#' )
#' }
gendat <- function(n, effect_size = 2, m = 3, alpha = 9, sd = 100) {
  t1000_group <- 21 * c(1, effect_size)
  g <- length(effect_size) + 1
  time <- seq(0, max(t1000_group), length = m)
  size <- array(NA, dim = c(n, m, g))
  t1000_subject <- matrix(NA, n, g)
  for (j in 1:g) {
    t1000_subject[, j] <- rgamma(n, alpha, alpha / t1000_group[j])
  }
  rate <- 800 / t1000_subject
  for (i in 1:n) {
    for (k in 1:g) {
      size[i, , k] <- 200 + time * rate[i, k]
    }
  }
  y <- size
  y[, -1, ] <- y[, -1, ] + rnorm(n * (m - 1) * g, sd = sd)
  dimnames(y) <- list(1:n, time, 1:g)
  list(
    y = y,
    size = size,
    time = time,
    rate = rate,
    t1000_group = t1000_group,
    t1000_subject = t1000_subject
  )
}

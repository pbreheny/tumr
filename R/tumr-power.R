#' Power calculation for tumor growth
#'
#' Estimates power using simulated tumor growth data and a response-feature analysis.
#'
#' @param n Sample size per group.
#' @param effect_size Treatment effect size.
#' @param n_sim Number of simulations. Default is 1000.
#' @param ... Additional arguments for data generation.
#'
#' @returns A data frame containing simulation settings and p-values.
#'
#' @examples
#' res <- tumr_power(8, 2, n_sim = 10)
#' mean(res$p < 0.05)
#'
#' @export
tumr_power <- function(n, effect_size, n_sim = 1000, ...) {
  out <- expand.grid(rep = 1:n_sim, n = n, effect_size = effect_size, p = NA)
  pb <- utils::txtProgressBar(0, nrow(out), style = 3)
  for (i in 1:nrow(out)) {
    dat <- gendat(n = out$n[i], effect_size = out$effect_size[i], ...)
    out$p[i] <- rfeat_pwr(dat)
    utils::setTxtProgressBar(pb, i)
  }
  close(pb)
  out
}

#' Analysis based on response features
#'
#' @param dat From gendat
#' @param linear Assume linear growth?
#'
#' @returns A p-value
#'
#' @examples
#' \dontrun{
#' dat <- gendat(5, 2, 6)
#' rfeat_pwr(dat)
#' }
rfeat_pwr <- function(dat, linear = TRUE) {
  y <- as.numeric(apply(dat$y, c(1, 3), function(x) coef(lm(x ~ dat$time))[2]))
  n <- dim(dat$y)[1]
  g <- dim(dat$y)[3]
  x <- rep(dimnames(dat$y)[[3]], rep(n, g))
  if (linear) {
    x <- as.numeric(x)
  }
  fit <- lm(y ~ x)
  summary(fit)$coef[2, 4]
}

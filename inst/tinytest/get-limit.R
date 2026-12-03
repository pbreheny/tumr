if (interactive()) {
  library(tinytest)
}

dat <- data.frame(
  ID = rep(c("M1", "M2"), each = 3),
  Time = rep(0:2, 2),
  Group = rep(c("A", "B"), each = 3),
  Volume = c(0, 4, NA, 10, 0, 2)
)
obj <- tumr(dat, ID, Time, Volume, Group)

# get_limit(): half the smallest positive value, ignoring zeros and NAs
expect_equal(get_limit(obj), 1)

# No positive values is an informative error, not Inf
dat_zero <- dat
dat_zero$Volume <- c(0, 0, NA, 0, 0, 0)
expect_error(get_limit(tumr(dat_zero, ID, Time, Volume, Group)), "no positive values")

# replace_zeros(): only exact zeros change; NAs and positives untouched
expect_equal(tumr:::replace_zeros(c(0, 4, NA, 10, 0), 0.5), c(0.5, 4, NA, 10, 0.5))
expect_equal(tumr:::replace_zeros(c(1, 2, NA), 0.5), c(1, 2, NA))
expect_equal(tumr:::replace_zeros(numeric(0), 0.5), numeric(0))

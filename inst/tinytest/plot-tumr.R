if (interactive()) {
  library(tinytest)
}

# process_data() ---------------------------------------------------------------

# Embedded NA is linearly interpolated (in time, not index)
pd <- tumr:::process_data(c(0, 1, 3), c(10, NA, 40))
expect_equal(pd$data_no_missing_values, c(10, 20, 40))
expect_equal(pd$missing_vector, c(1, 1, 1))

# Leading NA stays NA; trailing NAs are carried forward and flagged censored
pd <- tumr:::process_data(1:5, c(NA, 2, 4, NA, NA))
expect_equal(pd$data_no_missing_values, c(NA, 2, 4, 4, 4))
expect_equal(pd$missing_vector, c(1, 1, 1, 0, 0))

# Single observation
pd <- tumr:::process_data(1:3, c(5, NA, NA))
expect_equal(pd$data_no_missing_values, c(5, 5, 5))
expect_equal(pd$missing_vector, c(1, 0, 0))

# No missing values: unchanged
pd <- tumr:::process_data(1:3, c(1, 2, 3))
expect_equal(pd$data_no_missing_values, c(1, 2, 3))
expect_equal(pd$missing_vector, c(1, 1, 1))

expect_error(tumr:::process_data(1:3, 1:2), "same length")
expect_error(tumr:::process_data(1:3, rep(NA_real_, 3)), "non-missing")

# fold_change() ----------------------------------------------------------------

expect_equal(tumr:::fold_change(c(2, 4, 8)), c(1, 2, 4))
expect_equal(tumr:::fold_change(c(NA, 2, 6)), c(NA, 1, 3)) # first non-NA is baseline
expect_equal(tumr:::fold_change(c(0, 2, 6)), rep(NA_real_, 3))
expect_equal(tumr:::fold_change(c(NA_real_, NA_real_)), rep(NA_real_, 2))

# median_par() / median_np() ---------------------------------------------------

x <- c(1, 2, 4, 8, 16)
# Uncensored log-normal fit: median is the geometric mean
expect_equal(tumr:::median_par(x, rep(1, 5)), exp(mean(log(x))))
expect_equal(tumr:::median_par(c(3, 3, 3), c(1, 1, 1)), 3)
expect_true(is.na(tumr:::median_par(x, rep(0, 5)))) # all censored
expect_true(is.na(tumr:::median_par(c(0, 1, 2), c(1, 1, 1)))) # non-positive values
expect_true(is.na(tumr:::median_par(numeric(0), numeric(0))))

# Uncensored Kaplan-Meier median is the sample median
expect_equal(tumr:::median_np(x, rep(1, 5)), 4)
# Censoring the two largest values pushes the KM median above the observed ones
expect_equal(tumr:::median_np(x, c(1, 1, 1, 0, 0)), 4)
expect_true(is.na(tumr:::median_np(x, c(1, 1, 0, 0, 0))))
expect_true(is.na(tumr:::median_np(numeric(0), numeric(0))))

# Toy data ---------------------------------------------------------------------
# Group A: 5 mice, 3 of which drop out after time 1, so 60% are censored from
#   time 2 on and the median curve must stop there.
# Group B: 5 mice observed at every time point.
toy <- expand.grid(Time = 0:3, ID = paste0("M", 1:10), stringsAsFactors = FALSE)
toy$Group <- ifelse(toy$ID %in% paste0("M", 1:5), "A", "B")
toy$Volume <- (as.integer(sub("M", "", toy$ID)) %% 5 + 1) * 2^toy$Time
toy <- toy[!(toy$ID %in% c("M1", "M2", "M3") & toy$Time >= 2), ]
toy_obj <- tumr(toy, ID, Time, Volume, Group)

# prep_plot_data()
dat <- tumr:::prep_plot_data(toy_obj)
expect_equal(nrow(dat), 40) # time grid completed for all mice
expect_equal(sum(dat$event == 0), 6) # 3 mice x 2 carried-forward points
expect_true(all(abs(dat$fold_change[dat$event == 1] - 2^dat$Time[dat$event == 1]) < 1e-12))
expect_false(anyNA(dat$Group))

# Zeros are replaced by lld when supplied
toy0 <- toy
toy0$Volume[toy0$ID == "M10" & toy0$Time == 3] <- 0
dat0 <- tumr:::prep_plot_data(tumr(toy0, ID, Time, Volume, Group), lld = 0.5)
expect_equal(dat0$volume[dat0$ID == "M10" & dat0$Time == 3], 0.5)

# median_by_time(): 60% censoring rule
med <- tumr:::median_by_time(dat, toy_obj, "volume", parametric = FALSE)
expect_equal(sort(med$Time[med$Group == "A"]), c(0, 1))
expect_equal(sort(med$Time[med$Group == "B"]), 0:3)
# Volumes in each group at time t are (1:5) * 2^t, so the KM median is 3 * 2^t
expect_equal(med$MedianValue[med$Group == "B"][order(med$Time[med$Group == "B"])], 3 * 2^(0:3))
med_fold <- tumr:::median_by_time(dat, toy_obj, "fold_change", parametric = FALSE)
expect_equal(med_fold$MedianValue[med_fold$Group == "B"][order(med_fold$Time[med_fold$Group == "B"])], 2^(0:3))

# plot.tumr() ------------------------------------------------------------------

p <- plot(toy_obj)
expect_inherits(p, "ggplot")
expect_equal(length(p$layers), 1) # median curves only
expect_equal(p$labels$title, "Volume over Time (Parametric Method)")
expect_equal(p$labels$y, "Volume")

p <- plot(toy_obj, par = FALSE, fold = TRUE, ind = TRUE)
expect_equal(length(p$layers), 2) # individual trajectories + medians
expect_equal(p$labels$title, "Fold Change over Time (Nonparametric Method)")
expect_equal(p$labels$y, "Fold Change")
# Carried-forward (censored) points are not drawn as individual trajectories
expect_equal(nrow(p$layers[[1]]$data), sum(dat$event == 1))

p <- plot(toy_obj, panel = TRUE)
expect_equal(length(p$layers), 2) # panel implies individual trajectories
expect_inherits(p$facet, "FacetWrap")
expect_equal(p$theme$legend.position, "none")

# Real data smoke test across all argument combinations
data(melanoma2)
melanoma2$months <- melanoma2$Day / (365 / 12)
mel2 <- tumr(melanoma2, ID, months, Volume, Treatment)
for (par in c(TRUE, FALSE)) for (fold in c(TRUE, FALSE)) {
  expect_inherits(plot(mel2, par = par, fold = fold, panel = TRUE), "ggplot")
}

# Response feature analysis

Response feature analysis is a two-stage approach for analyzing
longitudinal tumor growth data. It summarizes each subject’s growth
trajectory using an interpretable response feature and compares these
features across treatment groups.

The [`rfeat()`](https://pbreheny.github.io/tumr/reference/rfeat.md)
function implements this approach by estimating subject-specific growth
slopes and performing statistical comparisons between treatment groups.

## Preparing the data

We use the `melanoma2` dataset included with the package.

``` r

library(tumr)
data("melanoma2")

melanoma2$months <- melanoma2$Day / (365 / 12)
mel2 <- tumr(melanoma2, ID, months, Volume, Treatment)
```

## Fitting response feature analysis

The [`rfeat()`](https://pbreheny.github.io/tumr/reference/rfeat.md)
function:

1.  Estimates a growth slope for each subject.
2.  Summarizes the slopes within each treatment group.
3.  Performs statistical comparisons between groups.

Available comparisons include t-tests, ANOVA, Tukey post-hoc tests, and
a combination of ANOVA and Tukey tests.

The following example uses `comparison = "both"` to perform ANOVA and
Tukey post-hoc comparisons.

``` r

rfeat_mel2 <- rfeat(mel2, comparison = "both")
rfeat_mel2
```

    $anova
                Df  Sum Sq Mean Sq F value Pr(>F)
    Group        4 1667979  416995   3.408 0.0168 *
    Residuals   42 5138859  122354
    ---
    Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1

    $tukey
      Tukey multiple comparisons of means
        95% family-wise confidence level

    Fit: aov(formula = Beta ~ Group, data = betas)

    $Group
              diff       lwr       upr     p adj
    B-A -392.58061 -850.5952  65.43398 0.1239895
    C-A -179.40022 -625.1989 266.39844 0.7807978
    D-A   44.32738 -401.4713 490.12604 0.9985310
    E-A -413.33896 -886.1798  59.50193 0.1120331
    C-B  213.18039 -244.8342 671.19498 0.6765864
    D-B  436.90798  -21.1066 894.92257 0.0679418
    E-B  -20.75835 -505.1336 463.61693 0.9999476
    D-C  223.72759 -222.0711 669.52625 0.6121467
    E-C -233.93874 -706.7796 238.90214 0.6248441
    E-D -457.66633 -930.5072  15.17455 0.0619834

## Visualizing response features

The [`plot()`](https://rdrr.io/r/graphics/plot.default.html) method
displays individual subject slopes and group-level mean estimates.

``` r

plot(rfeat_mel2)
```

![](response-features_files/figure-html/unnamed-chunk-3-1.png)

This visualization provides a convenient way to examine variation in
tumor growth rates across subjects and treatment groups.

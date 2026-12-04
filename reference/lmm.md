# Linear Mixed-effects Modeling for Tumor Growth Data

Linear Mixed-effects Modeling for Tumor Growth Data

## Usage

``` r
lmm(tumr_obj, formula = NULL, ...)
```

## Arguments

- tumr_obj:

  A tumr object created by
  [`tumr()`](https://pbreheny.github.io/tumr/reference/tumr.md).

- formula:

  Linear mixed-effects model formula.

- ...:

  Further arguments to
  [`lme4::lmer()`](https://rdrr.io/pkg/lme4/man/lmer.html).

## Value

Summary of linear mixed-effects model fit.

## Examples

``` r
data(melanoma1)
melanoma1$months <- melanoma1$Day / (365 / 12)
mel1 <- tumr(melanoma1, ID, months, Volume, Treatment)
lmm(mel1)
#> Linear mixed model fit by REML ['lmerMod']
#> Formula: log(Volume) ~ Treatment * months + (months | ID)
#>    Data: data
#> REML criterion at convergence: 1735.071
#> Random effects:
#>  Groups   Name        Std.Dev. Corr  
#>  ID       (Intercept) 0.2335         
#>           months      0.6536   -0.40 
#>  Residual             0.9325         
#> Number of obs: 600, groups:  ID, 35
#> Fixed Effects:
#>       (Intercept)         TreatmentB         TreatmentC         TreatmentD  
#>           3.78107           -1.72877           -0.17974           -1.24607  
#>            months  TreatmentB:months  TreatmentC:months  TreatmentD:months  
#>           1.97101           -1.29407           -0.05209           -2.30365  
lmm(mel1, formula = "Volume ~ Day + (1 | ID)")
#> Linear mixed model fit by REML ['lmerMod']
#> Formula: Volume ~ Day + (1 | ID)
#>    Data: data
#> REML criterion at convergence: 8820.594
#> Random effects:
#>  Groups   Name        Std.Dev.
#>  ID       (Intercept) 299.5   
#>  Residual             353.6   
#> Number of obs: 600, groups:  ID, 35
#> Fixed Effects:
#> (Intercept)          Day  
#>     127.647        3.673  
```

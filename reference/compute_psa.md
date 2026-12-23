# Proportion of Substantive Agreement (Psa)

For each item, computes the proportion of non-missing item-sort
responses assigned to the item's intended (target) construct. This is
Anderson and Gerbing's (1991) proportion of substantive agreement,
\\P\_{sa}\\.

Missing assignments are excluded itemwise and reported in `n_missing` so
that the effective denominator is transparent. Psa is a proportion of a
finite set of judges, so an interval is reported alongside it; see `ci`.

## Usage

``` r
compute_psa(
  assignments,
  item_col = "item",
  rater_col = "rater",
  assigned_col = "assigned_construct",
  target_col = "target_construct",
  ci = c("wilson", "agresti_coull", "exact", "jeffreys", "none"),
  alpha = 0.05,
  posterior = FALSE
)
```

## Arguments

- assignments:

  A data.frame containing item-sort responses.

- item_col, rater_col, assigned_col, target_col:

  Column names for the item, rater, assigned construct, and intended
  target construct.

- ci:

  Interval method for Psa: `"wilson"` (default), the score interval of
  Wilson (1927); `"agresti_coull"`, the adjusted Wald interval of
  Agresti and Coull (1998); `"exact"`, the Clopper and Pearson (1934)
  interval; `"jeffreys"`, the Jeffreys interval of Brown et al. (2001);
  or `"none"`. Newcombe (1998) compared seven methods and recommends
  score intervals over the Wald interval; the evidence for each is
  described under `ci` in
  [`cvi()`](https://juhalt.github.io/contentvalidR/reference/cvi.md).

- alpha:

  Two-sided alpha level for the interval; `0.05` gives a 95% interval.

- posterior:

  Add the posterior probability that more than half of judges would
  assign each item to its target construct, under the Jeffreys and the
  uniform priors. Default `FALSE`. This is a contentvalidR extension: it
  applies the model Baghestani et al. (2019) give for the CVR to an item
  sort, and no publication was found that does. It decides nothing; see
  "Posterior probability, a package extension" in
  [`sort_validity()`](https://juhalt.github.io/contentvalidR/reference/sort_validity.md).

## Value

A data.frame with one row per item and columns `item`, `target`,
`n_total`, `n`, `n_missing`, `n_target`, `psa`, `psa_low`, and
`psa_high`. With `posterior = TRUE` it also holds `post_jeffreys` and
`post_uniform`, the posterior probability that more than half of judges
would assign the item to its target under each prior; `NA` where no
judge sorted the item. It prints as a formatted table in APA style; the
values themselves are unrounded, and
[`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html) returns
the plain data frame.

## References

Agresti, A., & Coull, B. A. (1998). Approximate is better than "exact"
for interval estimation of binomial proportions. *The American
Statistician, 52*(2), 119–126.
[doi:10.1080/00031305.1998.10480550](https://doi.org/10.1080/00031305.1998.10480550)

Anderson, J. C., & Gerbing, D. W. (1991). Predicting the performance of
measures in a confirmatory factor analysis with a pretest assessment of
their substantive validities. *Journal of Applied Psychology, 76*(5),
732–740.
[doi:10.1037/0021-9010.76.5.732](https://doi.org/10.1037/0021-9010.76.5.732)

Baghestani, A. R., Ahmadi, F., Tanha, A., & Meshkat, M. (2019). Bayesian
critical values for Lawshe's content validity ratio. *Measurement and
Evaluation in Counseling and Development, 52*(1), 69–73.
[doi:10.1080/07481756.2017.1308227](https://doi.org/10.1080/07481756.2017.1308227)

Brown, L. D., Cai, T. T., & DasGupta, A. (2001). Interval estimation for
a binomial proportion. *Statistical Science, 16*(2), 101–133.
[doi:10.1214/ss/1009213286](https://doi.org/10.1214/ss/1009213286)

Clopper, C. J., & Pearson, E. S. (1934). The use of confidence or
fiducial limits illustrated in the case of the binomial. *Biometrika,
26*(4), 404–413.
[doi:10.1093/biomet/26.4.404](https://doi.org/10.1093/biomet/26.4.404)

Newcombe, R. G. (1998). Two-sided confidence intervals for the single
proportion: Comparison of seven methods. *Statistics in Medicine,
17*(8), 857–872.
[doi:10.1002/(SICI)1097-0258(19980430)17:8\<857::AID-SIM777\>3.0.CO;2-E](https://doi.org/10.1002/%28SICI%291097-0258%2819980430%2917%3A8%3C857%3A%3AAID-SIM777%3E3.0.CO%3B2-E)

Wilson, E. B. (1927). Probable inference, the law of succession, and
statistical inference. *Journal of the American Statistical Association,
22*(158), 209–212.
[doi:10.1080/01621459.1927.10502953](https://doi.org/10.1080/01621459.1927.10502953)

## See also

[`cvi()`](https://juhalt.github.io/contentvalidR/reference/cvi.md) for
the same interval methods applied to I-CVI.

## Examples

``` r
df <- data.frame(
  item = rep(c("I1", "I2"), each = 4),
  rater = rep(1:4, 2),
  assigned_construct = c("A", "A", "A", "B", "B", "A", "B", "B"),
  target_construct = rep(c("A", "B"), each = 4)
)
compute_psa(df)
#> <contentvalid_psa> Proportion of substantive agreement (Psa)
#> Anderson and Gerbing (1991).
#> 
#>   Item  Target  Judges  Psa      95% CI
#>   I1    A          3/4  .75  [.30, .95]
#>   I2    B          3/4  .75  [.30, .95]
#> 
#> Judges: assignments to the target construct, out of the judges who sorted the
#> item.
#> 95% intervals for proportions: Wilson score (the default). Newcombe (1998)
#> compared seven methods and recommends score intervals over the Wald interval.
#> An interval reflects how few ratings an item received, not whether the right
#> people rated it.
#> 
#> See as.data.frame(x) for the unrounded values.
compute_psa(df, ci = "exact")
#> <contentvalid_psa> Proportion of substantive agreement (Psa)
#> Anderson and Gerbing (1991).
#> 
#>   Item  Target  Judges  Psa      95% CI
#>   I1    A          3/4  .75  [.19, .99]
#>   I2    B          3/4  .75  [.19, .99]
#> 
#> Judges: assignments to the target construct, out of the judges who sorted the
#> item.
#> 95% intervals for proportions: Clopper-Pearson exact. This is conservative:
#> Agresti and Coull (1998) show its coverage runs above the nominal level, so
#> intervals are wider than they need to be. An interval reflects how few ratings
#> an item received, not whether the right people rated it.
#> 
#> See as.data.frame(x) for the unrounded values.

# The posterior probability, a package extension, for comparison.
compute_psa(df, posterior = TRUE)
#> <contentvalid_psa> Proportion of substantive agreement (Psa)
#> Anderson and Gerbing (1991).
#> 
#>   Item  Target  Judges  Psa      95% CI  Posterior
#>   I1    A          3/4  .75  [.30, .95]       .840
#>   I2    B          3/4  .75  [.30, .95]       .840
#> 
#> Judges: assignments to the target construct, out of the judges who sorted the
#> item.
#> 95% intervals for proportions: Wilson score (the default). Newcombe (1998)
#> compared seven methods and recommends score intervals over the Wald interval.
#> An interval reflects how few ratings an item received, not whether the right
#> people rated it.
#> Posterior: the probability that more than half of judges would assign the item
#> to its target construct, from these assignments and the Jeffreys prior,
#> Beta(0.5, 0.5). This is a contentvalidR extension. It applies the model
#> Baghestani et al. (2019) give for the CVR to an item sort, and no publication
#> was found that does. Under the uniform prior, Beta(1, 1), the other prior they
#> use, it would move by at most .027 for these items.  The probability decides
#> nothing. The rule Baghestani et al. propose for the CVR, a probability above
#> .95, is more lenient than the exact test that sort_validity() decides with,
#> whose default p0 is also .5.
#> 
#> See as.data.frame(x) for the unrounded values.
```

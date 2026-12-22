# Lawshe's Content Validity Ratio (CVR)

Computes Lawshe's CVR and exact one-sided binomial inference following
the critical-value logic revisited by Ayre and Scally (2014). Input may
be either counts of experts marking each item essential or a
judge-by-item 0/1 matrix.

Lawshe (1975) published a table of critical values computed by a
colleague, Lowell Schipper, without saying how. Wilson et al. (2012)
read the step from .78 at nine experts to .75 at eight as an anomaly,
and found that the table matches a normal approximation at a two-tailed
.05 level rather than the one-tailed .05 it was labeled with. Ayre and
Scally (2014) then derived exact binomial values, which are the ones
used here, and showed that the step is not an anomaly: .78 is 8 of 9 and
.75 is 7 of 8, the counts the exact test also requires.

## Usage

``` r
cvr(
  essential,
  N = NULL,
  alpha = 0.05,
  na.rm = FALSE,
  item_names = NULL,
  posterior = FALSE
)
```

## Arguments

- essential:

  Numeric/integer vector of essential counts, or a matrix/data frame
  with judges in rows, items in columns, coded `1 = essential` and
  `0 = not essential`. In a judge-by-item table every column is an item;
  a column whose name looks like a rater ID (such as `expert` or
  `rater_id`) stops the function, so remove it, or rename an item that
  has such a name.

- N:

  Panel size. Required for count-vector input. May be a scalar or a
  vector matching `essential`. Ignored for matrix input, where effective
  N is calculated itemwise.

- alpha:

  One-sided exact alpha level. Default `.05`.

- na.rm:

  Logical; for matrix input, permit itemwise missing ratings.

- item_names:

  Optional item names for count-vector input. By default the names of
  `essential` are used when every count has a distinct, non-blank name,
  and `Item1`, `Item2`, and so on otherwise.

- posterior:

  Add the posterior probability that more than half of experts would
  call each item essential, under two priors. Default `FALSE`. It is
  shown beside the exact test and decides nothing; see "Posterior
  probability" below.

## Value

A data.frame containing item, `ne`, effective `N`, CVR, exact *p* value,
critical essential count/CVR, and `pass`. With very few experts no count
can reach `alpha` (4 of 4 gives *p* = .0625), so the critical count and
CVR are `NA` and `pass` is `FALSE`; the printout says so. With
`posterior = TRUE` it also holds `post_jeffreys` and `post_uniform`, the
posterior probability that more than half of experts would call the item
essential under the Jeffreys prior and under the uniform prior; both are
`NA` where no expert rated the item. It prints as a formatted table in
APA style; the values themselves are unrounded, and
[`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html) returns
the plain data frame.

## Posterior probability

With `posterior = TRUE`, each item gets the probability that more than
half of experts would call it essential, given the ratings. This is the
model of Baghestani et al. (2019). Call `p` the proportion of experts
who would call the item essential. Before the ratings, `p` follows a
beta prior. After `ne` of `N` experts call the item essential, it
follows Beta(`ne + a`, `N - ne + a`), and the probability is
`1 - pbeta(.5, ne + a, N - ne + a)`. `N` counts the experts who rated
the item, as everywhere in `cvr()`.

The paper uses two priors meant to carry no information about the item,
and both are reported. `post_jeffreys` uses the Jeffreys prior,
Beta(0.5, 0.5), and is the one printed. `post_uniform` uses the uniform
prior, Beta(1, 1). The printout says how far the probability moves from
one prior to the other. The move is largest for small panels: 3 of 3
gives .967 under the Jeffreys prior and .938 under the uniform prior, so
the prior alone moves the item across .95.

The probability decides nothing. The rule Baghestani et al. propose
passes an item when the probability is above .95. It is more lenient
than the exact test this package uses (Ayre & Scally, 2014). Under
either prior, the posterior probability that `p` is at most .5 is below
the exact *p* value for every count, so the rule is never stricter. For
panels of 5 to 40 experts, at alpha = .05, it needs one expert fewer
than the exact test at 16 panel sizes under the Jeffreys prior and at 14
under the uniform prior. It also passes 4 of 4 under either prior, and 3
of 3 under the Jeffreys prior, where the exact test needs at least 5
experts.

Their Table 1 has two errors, so the package computes every value and
copies none. The exact-binomial column is one expert too low at every
panel size: it gives the smallest `ne` with P(X \> `ne`) at or below
.05, where the test needs P(X \>= `ne`). At 5 experts it gives 4, but 4
of 5 has *p* = .1875. And at 28 experts the uniform-prior column gives
18, where the rule gives 19: 18 of 28 leaves a probability of .068 that
`p` is at most .5. Every other value in their two Bayesian columns
matches. With the exact column corrected, their statement that the
Bayesian values are equal to or greater than the exact ones is reversed.

## References

Ayre, C., & Scally, A. J. (2014). Critical values for Lawshe's content
validity ratio: Revisiting the original methods of calculation.
*Measurement and Evaluation in Counseling and Development, 47*(1),
79–86.
[doi:10.1177/0748175613513808](https://doi.org/10.1177/0748175613513808)

Baghestani, A. R., Ahmadi, F., Tanha, A., & Meshkat, M. (2019). Bayesian
critical values for Lawshe's content validity ratio. *Measurement and
Evaluation in Counseling and Development, 52*(1), 69–73.
[doi:10.1080/07481756.2017.1308227](https://doi.org/10.1080/07481756.2017.1308227)

Lawshe, C. H. (1975). A quantitative approach to content validity.
*Personnel Psychology, 28*(4), 563–575.
[doi:10.1111/j.1744-6570.1975.tb01393.x](https://doi.org/10.1111/j.1744-6570.1975.tb01393.x)

Wilson, F. R., Pan, W., & Schumsky, D. A. (2012). Recalculation of the
critical values for Lawshe's content validity ratio. *Measurement and
Evaluation in Counseling and Development, 45*(3), 197–210.
[doi:10.1177/0748175612440286](https://doi.org/10.1177/0748175612440286)

## Examples

``` r
cvr(essential = c(8, 10, 5), N = 12)
#> <contentvalid_cvr> Content validity ratio (CVR)
#> Lawshe (1975).
#> 
#>   Item   Essential   CVR     p  Needed  Meets
#>   Item1       8/12   .33  .194      10  no
#>   Item2      10/12   .67  .019      10  yes
#>   Item3       5/12  -.17  .806      10  no
#> 
#> Needed: essential ratings the exact one-sided binomial test requires at
#> alpha = .05 (Ayre & Scally, 2014).
#> 
#> See as.data.frame(x) for the unrounded values.

# The posterior probability beside the exact test, for comparison.
cvr(essential = c(3, 4, 9), N = c(3, 4, 10), posterior = TRUE)
#> <contentvalid_cvr> Content validity ratio (CVR)
#> Lawshe (1975).
#> 
#>   Item   Essential   CVR     p  Posterior  Needed  Meets
#>   Item1        3/3  1.00  .125       .967    none  --
#>   Item2        4/4  1.00  .063       .985    none  --
#>   Item3       9/10   .80  .011       .996       9  yes
#> 
#> Needed: essential ratings the exact one-sided binomial test requires at
#> alpha = .05 (Ayre & Scally, 2014).
#> With 4 or fewer experts, no count of essential ratings reaches alpha = .05, so
#> the test cannot be met at that panel size.
#> Posterior: the probability that more than half of experts would rate the item
#> essential, from these ratings and the Jeffreys prior, Beta(0.5, 0.5)
#> (Baghestani et al., 2019). Under the uniform prior, Beta(1, 1), the other
#> prior they use, it would move by at most .029 for these items. The probability
#> decides nothing. The rule Baghestani et al. propose, a probability above .95,
#> is more lenient than the exact test, so each decision stays with the test.
#> 
#> See as.data.frame(x) for the unrounded values.
```

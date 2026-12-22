# The posterior probability that more than half of a population of judges
# would give an item the answer counted: essential, for a CVR, or the target
# construct, for a Psa. The model is that of Baghestani et al. (2019): a
# Beta(a, a) prior on the proportion p, so the posterior after x of n is
# Beta(x + a, n - x + a), and Pr(p > .5 | x) = 1 - pbeta(.5, x + a, n - x + a).
# a = 0.5 is the Jeffreys prior and a = 1 the uniform prior, the two the paper
# uses. The upper tail is taken directly, so a probability near 0 keeps its
# precision, which 1 - pbeta() would lose. NA where no judge answered.
.posterior_above_half <- function(x, n, a) {
  x <- as.numeric(x)
  n <- as.numeric(n)
  out <- rep(NA_real_, length(x))
  ok <- !is.na(x) & !is.na(n) & n > 0
  out[ok] <- stats::pbeta(0.5, x[ok] + a, n[ok] - x[ok] + a,
                          lower.tail = FALSE)
  out
}

# The two columns a result gains with `posterior = TRUE`: the probability
# under each of the paper's priors.
.posterior_columns <- function(x, n) {
  list(post_jeffreys = .posterior_above_half(x, n, 0.5),
       post_uniform = .posterior_above_half(x, n, 1))
}

# Whether a result carries the posterior columns. A result made without the
# option, or saved before it existed, prints as it always has.
.has_posterior <- function(r) {
  all(c("post_jeffreys", "post_uniform") %in% names(r))
}

# The printed column: the Jeffreys value, as a probability to three decimals,
# so that .948 is not shown as the .95 of the published rule.
.fmt_posterior <- function(v) .fmt_p(v)

# How far the probability would move under the uniform prior: the largest
# absolute change over the items shown. NULL when no item has a probability.
.posterior_shift <- function(jeffreys, uniform) {
  d <- abs(as.numeric(uniform) - as.numeric(jeffreys))
  d <- d[!is.na(d)]
  if (!length(d)) return(NULL)
  m <- max(d)
  txt <- .fmt_p(m)
  amount <- if (startsWith(txt, "<")) {
    "by less than .001"
  } else if (length(d) == 1L) {
    paste("by", txt)
  } else {
    paste("by at most", txt)
  }
  paste0("Under the uniform prior, Beta(1, 1), the other prior they use, it ",
         "would move ", amount, if (length(d) > 1L) " for these items", ".")
}

# The note printed beneath a table that shows the posterior column. It names
# the prior and its source, says how far the other prior moves the answer,
# and says that the probability decides nothing. For a sort it says that the
# model is applied by this package, and which value the exact test uses:
# `p0` is the test's (NULL for compute_psa(), which has no test).
.posterior_note <- function(r, what = c("cvr", "psa"), p0 = NULL) {
  what <- match.arg(what)
  shift <- .posterior_shift(r$post_jeffreys, r$post_uniform)
  if (what == "cvr") {
    return(paste(
      "Posterior: the probability that more than half of experts would rate",
      "the item essential, from these ratings and the Jeffreys prior,",
      "Beta(0.5, 0.5) (Baghestani et al., 2019).", shift,
      "The probability decides nothing. The rule Baghestani et al. propose, a",
      "probability above .95, is more lenient than the exact test, so each",
      "decision stays with the test."
    ))
  }
  benchmark <- if (is.null(p0)) {
    NULL
  } else if (isTRUE(all.equal(p0, 0.5))) {
    "The .5 is also the p0 of the exact test."
  } else {
    paste0("The probability is for .5, while the exact test uses p0 = ",
           .fmt(p0, 2), ".")
  }
  paste(
    "Posterior: the probability that more than half of judges would assign",
    "the item to its target construct, from these assignments and the",
    "Jeffreys prior, Beta(0.5, 0.5). This is a contentvalidR extension. It",
    "applies the model Baghestani et al. (2019) give for the CVR to an item",
    "sort, and no publication was found that does.", shift, benchmark,
    "The probability decides nothing. The rule Baghestani et al. propose for",
    "the CVR, a probability above .95, is more lenient than the exact test",
    if (is.null(p0)) {
      "that sort_validity() decides with, whose default p0 is also .5."
    } else {
      "that decides here."
    }
  )
}

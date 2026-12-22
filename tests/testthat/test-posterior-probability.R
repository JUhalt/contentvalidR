# The posterior probability behind a CVR (Baghestani et al., 2019) and its
# application to a Psa, a contentvalidR extension (#127). Every expected value
# here comes from an independent calculation with pbeta() or pbinom(), never
# from the package's own helpers.

# Pr(p > .5 | x of n) under a Beta(a, a) prior, written out independently.
indep_post <- function(x, n, a) {
  n <- rep_len(n, length(x))
  out <- 1 - stats::pbeta(.5, x + a, n - x + a)
  out[n == 0] <- NA_real_
  out
}

# The exact one-sided test's critical count, written out independently.
indep_exact <- function(n) {
  for (x in 0:n) if (1 - stats::pbinom(x - 1, n, .5) <= .05) return(x)
  NA_integer_
}

# The first count whose posterior probability is above .95: the rule of
# Baghestani et al., Pr(p <= .5 | x) below .05.
indep_bayes <- function(n, a) {
  for (x in 0:n) if (stats::pbeta(.5, x + a, n - x + a) < .05) return(x)
  NA_integer_
}

# The same rule read from a probability column of the package.
first_above <- function(post) {
  hit <- which(post > .95)
  if (length(hit)) hit[1] - 1L else NA_integer_
}

flat_print <- function(x, ...) {
  gsub("[[:space:]]+", " ",
       paste(utils::capture.output(print(x, ...)), collapse = " "))
}

sort_data <- function() {
  data.frame(
    item = rep(c("A1", "A2", "A3", "A4"), each = 6),
    rater = rep(1:6, 4),
    target_construct = "A",
    assigned_construct = c(
      "A", "A", "A", "A", "A", "A",
      "A", "A", "A", "A", "A", "B",
      "A", "A", "A", "B", "B", NA,
      NA, NA, NA, NA, NA, NA
    ),
    stringsAsFactors = FALSE
  )
}

test_that("the option is off by default everywhere", {
  expect_false(formals(cvr)$posterior)
  expect_false(formals(expert_validity)$posterior)
  expect_false(formals(sort_validity)$posterior)
  expect_false(formals(compute_psa)$posterior)
  expect_false(any(c("post_jeffreys", "post_uniform") %in%
                     names(cvr(c(5, 9), N = 10))))
  expect_false(any(c("post_jeffreys", "post_uniform") %in%
                     names(sort_validity(sort_data())$results)))
})

test_that("the CVR probability matches pbeta() under both priors", {
  # Every count of every panel size from 1 to 40, in one call.
  n <- rep(1:40, 2:41)
  x <- unlist(lapply(1:40, function(k) 0:k))
  out <- cvr(essential = x, N = n, posterior = TRUE)
  expect_equal(out$post_jeffreys, indep_post(x, n, .5), tolerance = 1e-12)
  expect_equal(out$post_uniform, indep_post(x, n, 1), tolerance = 1e-12)
})

test_that("Table 1 of Baghestani et al. (2019) is reproduced, with its errors corrected", {
  # The two Bayesian columns of their Table 1 at the panel sizes it lists.
  # The expected values were computed with indep_bayes() and are checked
  # against it below, not copied from the paper. The paper's table has two
  # errors (#127): its exact-binomial column is one expert too low at every
  # size (it gives the smallest ne with P(X > ne) <= .05), and its
  # uniform-prior column gives 18 at N = 28, where the rule gives 19
  # (Pr(H0 | 18 of 28) = .068).
  sizes <- c(5:40, 50, 100, 200)
  jeffreys <- c(5, 5, 6, 7, 7, 8, 9, 9, 10, 11, 11, 12, 12, 13, 14, 14, 15, 15,
                16, 17, 17, 18, 18, 19, 19, 20, 21, 21, 22, 22, 23, 23, 24, 25,
                25, 26, 31, 59, 112)
  uniform <- c(5, 6, 6, 7, 8, 8, 9, 9, 10, 11, 11, 12, 12, 13, 14, 14, 15, 15,
               16, 17, 17, 18, 18, 19, 19, 20, 21, 21, 22, 22, 23, 23, 24, 25,
               25, 26, 31, 59, 112)
  expect_identical(as.numeric(vapply(sizes, indep_bayes, integer(1), a = .5)),
                   jeffreys)
  expect_identical(as.numeric(vapply(sizes, indep_bayes, integer(1), a = 1)),
                   uniform)

  got_j <- got_u <- numeric(length(sizes))
  for (i in seq_along(sizes)) {
    out <- cvr(essential = 0:sizes[i], N = sizes[i], posterior = TRUE)
    got_j[i] <- first_above(out$post_jeffreys)
    got_u[i] <- first_above(out$post_uniform)
  }
  expect_identical(got_j, jeffreys)
  expect_identical(got_u, uniform)

  # The columns as printed in the paper differ from the rule only at the
  # uniform prior and N = 28, as the help says.
  printed_uniform <- uniform
  printed_uniform[sizes == 28] <- 18
  expect_identical(which(got_u != printed_uniform), which(sizes == 28))
  expect_equal(stats::pbeta(.5, 18 + 1, 28 - 18 + 1), .068, tolerance = .0005)
  # The paper's exact column, as printed, is the package's critical count
  # less one at every size.
  printed_exact <- c(4, 5, 6, 6, 7, 8, 8, 9, 9, 10, 11, 11, 12, 12, 13, 14, 14,
                     15, 15, 16, 17, 17, 18, 18, 19, 19, 20, 21, 21, 22, 22, 23,
                     23, 24, 25, 25, 31, 58, 112)
  crit <- vapply(sizes, function(n) cvr(n, N = n)$critical_ne, integer(1))
  expect_identical(as.numeric(crit), printed_exact + 1)
  expect_identical(crit, vapply(sizes, indep_exact, integer(1)))
})

test_that("the leniency the help reports is what the two rules give", {
  sizes <- 3:40
  exact <- vapply(sizes, indep_exact, integer(1))
  for (a in c(.5, 1)) {
    bayes <- vapply(sizes, function(n) {
      first_above(cvr(essential = 0:n, N = n, posterior = TRUE)[[
        if (a == .5) "post_jeffreys" else "post_uniform"]])
    }, numeric(1))
    expect_identical(bayes, as.numeric(vapply(sizes, indep_bayes, integer(1),
                                              a = a)))
    both <- !is.na(exact) & !is.na(bayes)
    # Never stricter, and never more than one expert more lenient.
    expect_true(all((exact[both] - bayes[both]) %in% 0:1))
    # One expert fewer at 16 sizes from 5 to 40 under the Jeffreys prior,
    # and at 14 under the uniform prior.
    expect_identical(sum(exact[both] - bayes[both] == 1),
                     if (a == .5) 16L else 14L)
    # Panels the exact test cannot decide: 4 under either prior, and 3
    # under the Jeffreys prior.
    expect_identical(sizes[is.na(exact) & !is.na(bayes)],
                     if (a == .5) 3:4 else 4L)
  }
  expect_identical(min(sizes[!is.na(exact)]), 5L)
})

test_that("under either prior Pr(p <= .5) is below the exact p for every count", {
  # Compared on the log scale, from whichever tail is small, so that two
  # probabilities near 1 cannot tie in floating point.
  # Every count of every panel size from 1 to 200, as one table.
  grid <- do.call(rbind, lapply(1:200, function(n) data.frame(n = n, x = 0:n)))
  n <- grid$n
  x <- grid$x
  low <- x <= n / 2
  # Pr(p <= .5 | x) < P(X >= x), stated for the small tails: where x is low,
  # Pr(p > .5 | x) > P(X < x); where it is high, the tails themselves.
  post_up <- stats::pbeta(.5, x + .5, n - x + .5, lower.tail = FALSE,
                          log.p = TRUE)
  binom_lo <- stats::pbinom(x - 1, n, .5, log.p = TRUE)
  post_lo <- stats::pbeta(.5, x + .5, n - x + .5, log.p = TRUE)
  binom_up <- stats::pbinom(x - 1, n, .5, lower.tail = FALSE, log.p = TRUE)
  expect_true(all(post_up[low] > binom_lo[low]))
  expect_true(all(post_lo[!low] < binom_up[!low]))
  # Under the uniform prior it is the mid-p value.
  unif <- stats::pbeta(.5, x + 1, n - x + 1)
  exact_p <- stats::pbinom(x - 1, n, .5, lower.tail = FALSE)
  expect_equal(unif, exact_p - stats::dbinom(x, n, .5) / 2, tolerance = 1e-12)
})

test_that("the help's three-expert example is what the priors give", {
  out <- cvr(3, N = 3, posterior = TRUE)
  expect_equal(round(out$post_jeffreys, 3), .967)
  expect_equal(round(out$post_uniform, 3), .938)
})

test_that("edge cases: 0 of n, n of n, one expert, and no expert", {
  out <- cvr(essential = c(0, 7, 1, 0, 0), N = c(7, 7, 1, 1, 0),
             posterior = TRUE)
  expect_equal(out$post_jeffreys[1:4],
               indep_post(c(0, 7, 1, 0), c(7, 7, 1, 1), .5), tolerance = 1e-12)
  expect_equal(out$post_uniform[1:4],
               indep_post(c(0, 7, 1, 0), c(7, 7, 1, 1), 1), tolerance = 1e-12)
  # One expert: 1 of 1 leaves the probability at .75 under the uniform prior.
  expect_equal(out$post_uniform[3], .75, tolerance = 1e-12)
  expect_equal(out$post_jeffreys[3] + out$post_jeffreys[4], 1,
               tolerance = 1e-12)
  # No expert: no probability.
  expect_true(is.na(out$post_jeffreys[5]))
  expect_true(is.na(out$post_uniform[5]))
  # A probability near 0 keeps its precision, where 1 - pbeta() would lose
  # it: by symmetry, 0 of 200 above .5 is 200 of 200 below .5.
  none <- cvr(0, N = 200, posterior = TRUE)
  expect_gt(none$post_jeffreys, 0)
  expect_equal(none$post_jeffreys, stats::pbeta(.5, 200.5, .5))
  expect_equal(none$post_uniform, stats::pbeta(.5, 201, 1))
  expect_equal(none$post_uniform, .5^201)
})

test_that("missing ratings use each item's effective panel", {
  m <- cbind(I1 = c(1, 1, 1, NA, 1, 0),
             I2 = c(1, 1, 1, 1, 1, 1),
             I3 = c(NA, NA, NA, NA, NA, NA))
  out <- cvr(m, na.rm = TRUE, posterior = TRUE)
  expect_identical(out$N, c(5L, 6L, 0L))
  expect_equal(out$post_jeffreys[1:2], indep_post(c(4, 6), c(5, 6), .5),
               tolerance = 1e-12)
  expect_equal(out$post_uniform[1:2], indep_post(c(4, 6), c(5, 6), 1),
               tolerance = 1e-12)
  expect_true(all(is.na(c(out$post_jeffreys[3], out$post_uniform[3]))))

  fit <- expert_validity(m, mode = "essentiality", na.rm = TRUE,
                         posterior = TRUE)
  expect_equal(fit$results$post_jeffreys, out$post_jeffreys)
  expect_equal(fit$results$post_uniform, out$post_uniform)

  ps <- compute_psa(sort_data(), posterior = TRUE)
  expect_identical(ps$n, c(6L, 6L, 5L, 0L))
  expect_equal(ps$post_jeffreys[1:3], indep_post(c(6, 5, 3), c(6, 6, 5), .5),
               tolerance = 1e-12)
  expect_equal(ps$post_uniform[1:3], indep_post(c(6, 5, 3), c(6, 6, 5), 1),
               tolerance = 1e-12)
  expect_true(all(is.na(c(ps$post_jeffreys[4], ps$post_uniform[4]))))
})

test_that("without the option every result is what it was", {
  cv <- cvr(c(8, 10, 5), N = 12)
  expect_identical(names(cv), c("item", "ne", "N", "cvr", "p_value",
                                "critical_ne", "critical_cvr", "pass"))
  expect_identical(cv, cvr(c(8, 10, 5), N = 12, posterior = FALSE))
  on <- cvr(c(8, 10, 5), N = 12, posterior = TRUE)
  off <- on
  off$post_jeffreys <- NULL
  off$post_uniform <- NULL
  expect_identical(off, cv)

  ps <- compute_psa(sort_data())
  expect_identical(names(ps), c("item", "target", "n_total", "n", "n_missing",
                                "n_target", "psa", "psa_low", "psa_high"))
  ps_on <- compute_psa(sort_data(), posterior = TRUE)
  ps_on$post_jeffreys <- NULL
  ps_on$post_uniform <- NULL
  expect_identical(ps_on, ps)

  ess <- expert_validity(c(12, 10, 8, 6), mode = "essentiality", N = 12)
  ess_on <- expert_validity(c(12, 10, 8, 6), mode = "essentiality", N = 12,
                            posterior = TRUE)
  stripped <- ess_on
  stripped$results$post_jeffreys <- NULL
  stripped$results$post_uniform <- NULL
  expect_identical(stripped, ess)

  srt <- sort_validity(sort_data())
  srt_on <- sort_validity(sort_data(), posterior = TRUE)
  stripped <- srt_on
  stripped$results$post_jeffreys <- NULL
  stripped$results$post_uniform <- NULL
  expect_identical(stripped, srt)
  # Beside the test, before the decision columns.
  expect_identical(match(c("post_jeffreys", "post_uniform"),
                         names(srt_on$results)),
                   match("passes_chance", names(srt_on$results)) + 1:2)
})

test_that("decisions are the same with the option on", {
  counts <- c(3, 4, 5, 6, 7, 9, 10)
  sizes <- c(3, 4, 5, 7, 8, 10, 12)
  off <- expert_validity(counts, mode = "essentiality", N = sizes)
  on <- expert_validity(counts, mode = "essentiality", N = sizes,
                        posterior = TRUE)
  for (col in c("pass", "critical_ne", "recommendation", "status")) {
    expect_identical(on$results[[col]], off$results[[col]], info = col)
  }
  expect_identical(on$scale_summary, off$scale_summary)
  # The posterior rule would pass 3 of 3, 4 of 4 and 6 of 7, which the exact
  # test leaves undecided or under review; the decisions stay the test's.
  lenient <- on$results$post_jeffreys > .95 & !on$results$pass
  expect_identical(on$results$item[lenient], c("Item1", "Item2", "Item4"))

  s_off <- sort_validity(sort_data())
  s_on <- sort_validity(sort_data(), posterior = TRUE)
  for (col in c("passes_chance", "critical_n_target", "recommendation",
                "status")) {
    expect_identical(s_on$results[[col]], s_off$results[[col]], info = col)
  }
  expect_identical(s_on$scale_summary, s_off$scale_summary)
})

test_that("the Psa probability is always for .5, whatever p0", {
  at_half <- sort_validity(sort_data(), posterior = TRUE)
  at_75 <- sort_validity(sort_data(), posterior = TRUE, p0 = .75)
  expect_identical(at_75$results$post_jeffreys, at_half$results$post_jeffreys)
  expect_identical(at_75$results$post_uniform, at_half$results$post_uniform)
  expect_equal(at_half$results$post_jeffreys,
               indep_post(c(6, 5, 3, 0), c(6, 6, 5, 0), .5), tolerance = 1e-12)
  expect_equal(at_half$results$post_jeffreys,
               compute_psa(sort_data(), posterior = TRUE)$post_jeffreys)
})

test_that("the handoff is the same with and without the option", {
  ess <- expert_validity(c(12, 10, 8, 6), mode = "essentiality", N = 12)
  ess_on <- expert_validity(c(12, 10, 8, 6), mode = "essentiality", N = 12,
                            posterior = TRUE)
  h_off <- content_handoff(ess, keep = c("Supported", "Review"))
  h_on <- content_handoff(ess_on, keep = c("Supported", "Review"))
  expect_identical(h_on, h_off)
  expect_identical(serialize(h_on, NULL), serialize(h_off, NULL))

  srt <- sort_validity(sort_data())
  srt_on <- sort_validity(sort_data(), posterior = TRUE)
  h_off <- content_handoff(srt, keep = c("Supported", "Review"))
  h_on <- content_handoff(srt_on, keep = c("Supported", "Review"))
  expect_identical(h_on, h_off)
  expect_identical(serialize(h_on, NULL), serialize(h_off, NULL))
})

test_that("the APA report is unchanged by the option", {
  ess <- expert_validity(c(12, 10, 8, 6), mode = "essentiality", N = 12)
  ess_on <- expert_validity(c(12, 10, 8, 6), mode = "essentiality", N = 12,
                            posterior = TRUE)
  expect_identical(content_report(ess_on), content_report(ess))
  srt <- sort_validity(sort_data())
  srt_on <- sort_validity(sort_data(), posterior = TRUE)
  expect_identical(content_report(srt_on), content_report(srt))
})

test_that("as.data.frame() carries the probabilities", {
  cv <- as.data.frame(cvr(c(8, 10), N = 12, posterior = TRUE))
  expect_true(all(c("post_jeffreys", "post_uniform") %in% names(cv)))
  ps <- as.data.frame(compute_psa(sort_data(), posterior = TRUE))
  expect_true(all(c("post_jeffreys", "post_uniform") %in% names(ps)))
  fit <- expert_validity(c(12, 10), mode = "essentiality", N = 12,
                         posterior = TRUE)
  df <- as.data.frame(fit)
  expect_equal(df$post_jeffreys, fit$results$post_jeffreys)
  sfit <- sort_validity(sort_data(), posterior = TRUE)
  expect_equal(as.data.frame(sfit)$post_uniform, sfit$results$post_uniform)
})

test_that("the printouts name both priors, the source, and that nothing is decided", {
  for (x in list(cvr(c(3, 9), N = c(3, 10), posterior = TRUE),
                 expert_validity(c(3, 9), mode = "essentiality",
                                 N = c(3, 10), posterior = TRUE))) {
    out <- flat_print(x)
    expect_match(out, "Posterior", fixed = TRUE)
    expect_match(out, "Jeffreys prior, Beta(0.5, 0.5)", fixed = TRUE)
    expect_match(out, "uniform prior, Beta(1, 1)", fixed = TRUE)
    expect_match(out, "Baghestani et al., 2019", fixed = TRUE)
    expect_match(out, "decides nothing", fixed = TRUE)
    expect_match(out, "more lenient than the exact test", fixed = TRUE)
    # The largest move between the priors: .967 against .938 at 3 of 3.
    r <- if (inherits(x, "contentvalid_workflow")) x$results else x
    shift <- max(abs(r$post_uniform - r$post_jeffreys))
    expect_match(out, paste("by at most", sub("^0", "", sprintf("%.3f", shift))),
                 fixed = TRUE)
    # The Jeffreys value is printed to three decimals.
    expect_match(out, ".967", fixed = TRUE)
  }
  for (x in list(compute_psa(sort_data(), posterior = TRUE),
                 sort_validity(sort_data(), posterior = TRUE))) {
    out <- flat_print(x)
    expect_match(out, "Jeffreys prior, Beta(0.5, 0.5)", fixed = TRUE)
    expect_match(out, "uniform prior, Beta(1, 1)", fixed = TRUE)
    expect_match(out, "This is a contentvalidR extension", fixed = TRUE)
    expect_match(out, "no publication was found that does", fixed = TRUE)
    expect_match(out, "decides nothing", fixed = TRUE)
  }
  expect_match(flat_print(sort_validity(sort_data(), posterior = TRUE)),
               "The .5 is also the p0 of the exact test.", fixed = TRUE)
  expect_match(flat_print(sort_validity(sort_data(), posterior = TRUE,
                                        p0 = .75)),
               "The probability is for .5, while the exact test uses p0 = .75.",
               fixed = TRUE)
  # The key explains the column.
  expect_match(flat_print(sort_validity(sort_data(), posterior = TRUE)),
               "Posterior -- Posterior probability that most judges would",
               fixed = TRUE)
  expect_match(flat_print(expert_validity(c(3, 9), mode = "essentiality",
                                          N = c(3, 10), posterior = TRUE)),
               "Posterior -- Posterior probability that most experts would",
               fixed = TRUE)
})

test_that("without the option nothing about the posterior is printed", {
  for (x in list(cvr(c(3, 9), N = c(3, 10)),
                 expert_validity(c(3, 9), mode = "essentiality", N = c(3, 10)),
                 compute_psa(sort_data()),
                 sort_validity(sort_data()))) {
    out <- flat_print(x)
    expect_false(grepl("Posterior", out, fixed = TRUE))
    expect_false(grepl("Baghestani", out, fixed = TRUE))
  }
})

test_that("the posterior column survives a narrow console", {
  withr::local_options(width = 50)
  out <- flat_print(sort_validity(sort_data(), posterior = TRUE))
  expect_match(out, "Posterior", fixed = TRUE)
  expect_match(out, "decides nothing", fixed = TRUE)
})

test_that("the option is checked, and refused where no probability exists", {
  expect_error(cvr(5, N = 6, posterior = NA), "`posterior` must be TRUE or FALSE")
  expect_error(compute_psa(sort_data(), posterior = "yes"),
               "`posterior` must be TRUE or FALSE")
  expect_error(sort_validity(sort_data(), posterior = c(TRUE, FALSE)),
               "`posterior` must be TRUE or FALSE")
  rel <- matrix(c(4, 3, 4, 4, 3, 2), 3, dimnames = list(NULL, c("I1", "I2")))
  expect_error(expert_validity(rel, mode = "relevance", posterior = TRUE),
               "needs mode = \"essentiality\"", fixed = TRUE)
  # FALSE is accepted in every mode.
  expect_s3_class(expert_validity(rel, mode = "relevance", agreement = "none",
                                  posterior = FALSE),
                  "contentvalid_expert")
})

test_that("the glossary defines both probabilities and labels the extension", {
  g <- contentvalid_glossary()
  cvr_row <- g[g$term == "posterior_cvr", ]
  psa_row <- g[g$term == "posterior_psa", ]
  expect_identical(cvr_row$workflow, "expert-panel")
  expect_identical(psa_row$workflow, "item-sort")
  for (row in list(cvr_row, psa_row)) {
    expect_match(row$definition, "Beta(0.5, 0.5)", fixed = TRUE)
    expect_match(row$definition, "Beta(1, 1)", fixed = TRUE)
    expect_match(row$definition, "decides nothing", fixed = TRUE)
  }
  expect_match(psa_row$definition, "contentvalidR extension", fixed = TRUE)
})

test_that("the prior-sensitivity sentence covers its three wordings", {
  shift <- contentvalidR:::.posterior_shift
  # No item has a probability (every panel empty): no sentence.
  expect_null(shift(c(NA_real_, NA_real_), c(NA_real_, NA_real_)))
  # One item: "by", not "by at most", and no "for these items".
  one <- shift(0.90, 0.85)
  expect_match(one, "would move by .050.", fixed = TRUE)
  expect_no_match(one, "at most|these items")
  # Several items: the largest change.
  several <- shift(c(0.90, 0.60), c(0.85, 0.58))
  expect_match(several, "by at most .050 for these items.", fixed = TRUE)
  # A change below .001 is not printed as "<.001".
  tiny <- shift(c(0.9999991, 0.9999995), c(0.9999990, 0.9999994))
  expect_match(tiny, "by less than .001", fixed = TRUE)
  expect_no_match(tiny, "<", fixed = TRUE)
})

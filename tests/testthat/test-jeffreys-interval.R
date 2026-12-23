# The Jeffreys interval, an optional Bayesian interval for Psa and I-CVI
# (#127). Brown, Cai, and DasGupta (2001, Section 3.1.3, Equations 6 to 8)
# define it as the equal-tailed interval of the Beta(x + 1/2, n - x + 1/2)
# posterior, with the lower limit 0 when x = 0 and the upper limit 1 when
# x = n. Their Section 4.1.2 modifies it near the ends; that version is not
# offered.

jf_cases <- rbind(expand.grid(x = 0:6, n = 6), expand.grid(x = 0:10, n = 10))

test_that("Jeffreys limits are the Beta(x + .5, n - x + .5) quantiles", {
  for (a in c(0.10, 0.05, 0.01)) {
    ci <- contentvalidR:::.proportion_ci(jf_cases$x, jf_cases$n, "jeffreys",
                                         alpha = a)
    x <- jf_cases$x
    n <- jf_cases$n
    low <- ifelse(x == 0, 0, stats::qbeta(a / 2, x + .5, n - x + .5))
    high <- ifelse(x == n, 1, stats::qbeta(1 - a / 2, x + .5, n - x + .5))
    expect_equal(ci$low, low, tolerance = 1e-12)
    expect_equal(ci$high, high, tolerance = 1e-12)
  }
  # 7 of 10 at 95%: the .025 and .975 quantiles of Beta(7.5, 3.5) are
  # .3942 and .9073 to four places.
  ci <- contentvalidR:::.proportion_ci(7, 10, "jeffreys")
  expect_equal(round(c(ci$low, ci$high), 4), c(0.3942, 0.9073))
})

test_that("Jeffreys limits match Table 5 of Brown et al. (2001)", {
  # 95% limits printed to three places in their Table 5, page 109. All 252
  # rows of the table (n = 7 to 30) agree with these limits to within .00055;
  # where the third place differs, the exact limit lies within .00005 of a
  # rounding boundary. These rows agree to three places.
  tab <- data.frame(
    x =    c(0,     3,     0,     5,     13,    1),
    n =    c(10,    10,    20,    20,    30,    7),
    low =  c(0,     0.093, 0,     0.102, 0.269, 0.016),
    high = c(0.217, 0.606, 0.117, 0.464, 0.610, 0.501)
  )
  ci <- contentvalidR:::.proportion_ci(tab$x, tab$n, "jeffreys")
  expect_equal(round(ci$low, 3), tab$low)
  expect_equal(round(ci$high, 3), tab$high)
})

test_that("Jeffreys intervals stay in [0, 1] and contain the estimate", {
  ci <- contentvalidR:::.proportion_ci(jf_cases$x, jf_cases$n, "jeffreys")
  p <- jf_cases$x / jf_cases$n
  expect_true(all(ci$low >= 0 & ci$high <= 1 & ci$low <= p & p <= ci$high))
  expect_equal(ci$low[jf_cases$x == 0], rep(0, 2))
  expect_equal(ci$high[jf_cases$x == jf_cases$n], rep(1, 2))
})

test_that("the note names the prior, the source, and the sensitivity", {
  note <- contentvalidR:::.proportion_ci_note("jeffreys", 0.05, c(3, 5), c(6, 6))
  expect_match(note, "Beta(0.5, 0.5)", fixed = TRUE)
  expect_match(note, "Brown et al. (2001)", fixed = TRUE)
  expect_match(note, "40 or fewer", fixed = TRUE)
  expect_match(note, "uniform prior, Beta(1, 1)", fixed = TRUE)
  # The largest shift, computed independently.
  x <- c(3, 5); n <- c(6, 6)
  lim <- function(a) {
    list(low = ifelse(x == 0, 0, stats::qbeta(.025, x + a, n - x + a)),
         high = ifelse(x == n, 1, stats::qbeta(.975, x + a, n - x + a)))
  }
  shift <- max(abs(unlist(lim(.5)) - unlist(lim(1))))
  expect_match(note, contentvalidR:::.fmt(shift, 2), fixed = TRUE)
  # Without counts there is no sensitivity sentence, and no other method
  # gains one.
  expect_no_match(contentvalidR:::.proportion_ci_note("jeffreys", 0.05),
                  "uniform prior")
  expect_no_match(contentvalidR:::.proportion_ci_note("wilson", 0.05, x, n),
                  "uniform prior")
})

test_that("every workflow offers Jeffreys, never as the default", {
  M <- matrix(c(1, 1, 1, 1, 1, 1, 1, 0, 1, 1, 0, 0), nrow = 4,
              dimnames = list(NULL, c("Item1", "Item2", "Item3")))
  expect_identical(cvi(M)$ci, "wilson")
  fit <- cvi(M, ci = "jeffreys")
  ref <- contentvalidR:::.proportion_ci(fit$item_level$A, fit$item_level$N,
                                        "jeffreys")
  expect_equal(fit$item_level$I_CVI_low, ref$low)
  out <- paste(utils::capture.output(print(fit)), collapse = " ")
  expect_match(out, "Jeffreys prior")
  expect_match(out, "uniform prior")

  d <- data.frame(item = rep(c("A1", "B1"), each = 10), rater = rep(1:10, 2),
                  assigned_construct = c(rep("A", 9), "B", rep("B", 6),
                                         rep("A", 4)),
                  target_construct = rep(c("A", "B"), each = 10))
  sv <- sort_validity(d, proportion_ci = "jeffreys")
  ref <- contentvalidR:::.proportion_ci(c(9, 6), c(10, 10), "jeffreys")
  expect_equal(sv$results$psa_low[order(sv$results$item)], ref$low)
  expect_match(paste(utils::capture.output(print(sv)), collapse = " "),
               "Jeffreys prior")
  ps <- compute_psa(d, ci = "jeffreys")
  expect_match(paste(utils::capture.output(print(ps)), collapse = " "),
               "uniform prior")

  x <- cbind(Clear = c(4, 4, 4, 4, 4, 4), Mixed = c(4, 3, 3, 2, 3, 2))
  ev <- expert_validity(x, mode = "relevance", lo = 1, hi = 4,
                        proportion_ci = "jeffreys")
  expect_match(paste(utils::capture.output(print(ev)), collapse = " "),
               "Jeffreys prior")
})

test_that("Jeffreys changes no decision and reaches the handoff by name", {
  d <- read.csv(system.file("extdata", "sort_example.csv",
                            package = "contentvalidR"))
  w <- sort_validity(d)
  j <- sort_validity(d, proportion_ci = "jeffreys")
  expect_identical(j$results$decision, w$results$decision)
  expect_identical(j$results$psa, w$results$psa)
  st <- content_handoff(j)$item_statistics
  expect_true(all(st$interval_method[st$statistic == "Psa"] == "Jeffreys"))
})

test_that("Jeffreys handles one judge and missing ratings", {
  ci <- contentvalidR:::.proportion_ci(c(0, 1), c(1, 1), "jeffreys")
  expect_equal(ci$low, c(0, stats::qbeta(.025, 1.5, .5)))
  expect_equal(ci$high, c(stats::qbeta(.975, .5, 1.5), 1))

  # A missing rating lowers the item's count of judges, and the interval
  # uses the judges who rated it.
  M <- cbind(Item1 = c(1, 1, 1, NA, 1), Item2 = c(1, 0, 1, 1, 0))
  fit <- cvi(M, ci = "jeffreys", na.rm = TRUE)
  ref <- contentvalidR:::.proportion_ci(c(4, 3), c(4, 5), "jeffreys")
  expect_equal(fit$item_level$I_CVI_low, ref$low)
  expect_equal(fit$item_level$I_CVI_high, ref$high)
})

test_that("the sensitivity sentence handles no counts and a negligible shift", {
  sens <- contentvalidR:::.jeffreys_sensitivity
  # No item has a judge: no sentence.
  expect_null(sens(c(NA, 3), c(NA, 0), 0.05))
  # Many judges: the prior hardly matters, and the sentence says so.
  big <- sens(500, 1000, 0.05)
  expect_match(big, "every limit would move by less than .01.", fixed = TRUE)
  j <- contentvalidR:::.beta_limits(500, 1000, 0.5, 0.05)
  u <- contentvalidR:::.beta_limits(500, 1000, 1, 0.05)
  expect_lt(max(abs(c(j$low - u$low, j$high - u$high))), 0.005)
})

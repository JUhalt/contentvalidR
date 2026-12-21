# Two changes announced in 1.1.0 and made in 1.2.0 (#111): `benchmark_set`
# holds the short code in both workflows, and tied competitors in an item sort
# are joined by " / ". The label stays available as `benchmark_label`.

ann_ext <- function(f) {
  read.csv(system.file("extdata", f, package = "contentvalidR"),
           stringsAsFactors = FALSE)
}

test_that("both workflows hold the code and the label under the same names", {
  sort_fit <- sort_validity(ann_ext("sort_example.csv"))
  rating_fit <- rating_validity(ann_ext("rating_example.csv"))
  label <- "Overall (not correlation-normed)"
  for (sc in list(sort_fit$scale_summary, rating_fit$scale_summary)) {
    expect_identical(unique(sc$benchmark_set), "overall")
    expect_identical(unique(sc$benchmark_label), label)
  }
  # The printout still shows the label, as before.
  out <- paste(utils::capture.output(print(sort_fit)), collapse = " ")
  expect_match(out, paste("Benchmark set:", label), fixed = TRUE)
})

test_that("code and label follow the focal-orbiting correlation", {
  for (r in c(.20, .40, .60)) {
    want <- colquitt_benchmarks("psa", orbiting_r = r)
    sorts <- ann_ext("sort_example.csv")
    ratings <- ann_ext("rating_example.csv")
    # With several targets, the correlations are named by target.
    by_target <- function(x) {
      stats::setNames(rep(r, length(unique(x))), unique(x))
    }
    a <- sort_validity(sorts, orbiting_r = by_target(sorts$target_construct))
    b <- rating_validity(ratings,
                         orbiting_r = by_target(ratings$target_construct))
    for (sc in list(a$scale_summary, b$scale_summary)) {
      expect_identical(unique(sc$benchmark_set), want$benchmark_set[1])
      expect_identical(unique(sc$benchmark_label), want$benchmark_label[1])
    }
  }
})

test_that("tied competitors in a sort are joined by ' / ', alphabetically", {
  d <- data.frame(item = "A1", rater = 1:6,
                  assigned_construct = c("A", "A", "C", "C", "B", "B"),
                  target_construct = "A")
  expect_identical(sort_validity(d)$results$competitor, "B / C")
  expect_identical(compute_csv(d)$competitor, "B / C")
})

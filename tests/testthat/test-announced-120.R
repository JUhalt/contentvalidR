# What 1.1.0 announces for 1.2.0 (#111): the notice stands on the help page,
# the replacement is there to use, and the old value has not moved yet.

ann_ext <- function(f) {
  read.csv(system.file("extdata", f, package = "contentvalidR"),
           stringsAsFactors = FALSE)
}

test_that("both workflows give the benchmark set's label under one name", {
  sort_fit <- sort_validity(ann_ext("sort_example.csv"))
  rating_fit <- rating_validity(ann_ext("rating_example.csv"))
  label <- "Overall (not correlation-normed)"
  expect_identical(unique(sort_fit$scale_summary$benchmark_label), label)
  expect_identical(unique(rating_fit$scale_summary$benchmark_label), label)

  # The announced change has not been made yet.
  expect_identical(unique(sort_fit$scale_summary$benchmark_set), label)
  expect_identical(unique(rating_fit$scale_summary$benchmark_set), "overall")
})

test_that("the label follows the focal-orbiting correlation", {
  for (r in c(.20, .40, .60)) {
    label <- colquitt_benchmarks("psa", orbiting_r = r)$benchmark_label[1]
    sorts <- ann_ext("sort_example.csv")
    ratings <- ann_ext("rating_example.csv")
    # With several targets, the correlations are named by target.
    by_target <- function(x) {
      stats::setNames(rep(r, length(unique(x))), unique(x))
    }
    a <- sort_validity(sorts, orbiting_r = by_target(sorts$target_construct))
    b <- rating_validity(ratings,
                         orbiting_r = by_target(ratings$target_construct))
    expect_identical(unique(a$scale_summary$benchmark_label), label)
    expect_identical(unique(b$scale_summary$benchmark_label), label)
  }
})

test_that("tied competitors in a sort keep their separator until 1.2.0", {
  d <- data.frame(item = "A1", rater = 1:6,
                  assigned_construct = c("A", "A", "B", "B", "C", "C"),
                  target_construct = "A")
  expect_identical(sort_validity(d)$results$competitor, "B; C")
})

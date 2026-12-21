# Tied competitors are listed alphabetically whatever the order of the rows
# (#117). The data put the constructs in the order D, C, B, A, so a list in row
# order would read "C / B".

tie_ratings <- function() {
  d <- data.frame(
    item = "I1",
    rater = rep(paste0("r", 1:6), times = 4),
    construct = rep(c("D", "C", "B", "A"), each = 6),
    rating = c(1, 1, 2, 1, 1, 1,  3, 2, 2, 1, 2, 3,
               2, 3, 1, 2, 3, 2,  5, 4, 5, 5, 4, 5),
    stringsAsFactors = FALSE
  )
  d$target_construct <- "A"
  d
}

test_that("htd() and rating_validity() list tied competitors alphabetically", {
  d <- tie_ratings()
  expect_identical(htd(d)$strongest_competitor, "B / C")
  fit <- rating_validity(d)
  expect_identical(fit$results$strongest_competitor, "B / C")
  back <- rating_validity(d[rev(seq_len(nrow(d))), ])
  expect_identical(back$results$strongest_competitor, "B / C")
  expect_identical(back$results$interpretation, fit$results$interpretation)
})

test_that("congruence mode lists tied competitors alphabetically", {
  d <- tie_ratings()
  x <- data.frame(judge = d$rater, item = d$item, objective = d$construct,
                  target_objective = "A",
                  score = c(-1, -1, -1, -1, -1, -1,  0, 1, 0, -1, 0, 0,
                            1, 0, -1, 0, 0, 0,  1, 1, 1, 1, 1, 0),
                  stringsAsFactors = FALSE)
  fit <- expert_validity(x, mode = "congruence")
  expect_identical(fit$results$strongest_competitor, "B, C")
  back <- expert_validity(x[rev(seq_len(nrow(x))), ], mode = "congruence")
  expect_identical(back$results$interpretation, fit$results$interpretation)
})

test_that("a handoff note lists contrasts without a p value alphabetically", {
  # Every judge rated the target and both B and C the same, so neither
  # contrast has a p value, and D keeps the omnibus test significant.
  d <- tie_ratings()
  same <- c(5, 4, 5, 5, 4, 5)
  d$rating <- c(1, 1, 2, 1, 1, 1, same, same, same)
  fit <- rating_validity(d)
  note <- content_handoff(fit, keep = "Review")$item_statistics$note
  expect_true(any(grepl("the intended construct and B, C the same", note,
                        fixed = TRUE)))
})

# The narrow-console rule contentvalidR and nomologR share (#111). The rule
# itself is written above .print_table() in R/format_apa.R; each test names
# the step it checks.

print_at <- function(width, expr) {
  old <- options(width = width)
  on.exit(options(old), add = TRUE)
  utils::capture.output(expr)
}

# The printed lines as one string, for text that may wrap.
as_text <- function(out) gsub(" +", " ", paste(trimws(out), collapse = " "))

test_that("a table with no rows prints nothing (step 1)", {
  tab <- data.frame(item = character(0), decision = character(0))
  out <- print_at(80, shown <- contentvalidR:::.print_table(tab))
  expect_identical(out, character(0))
  expect_identical(shown, character(0))
})

test_that("an empty column is kept only when it is marked kept-when-empty (step 2)", {
  tab <- data.frame(item = c("A1", "A2"), estimate = c(".81", ".77"),
                    `I-CVI` = c("--", "--"), p = c("--", "--"),
                    check.names = FALSE, stringsAsFactors = FALSE)
  # I-CVI is kept for width here, but nothing marks it kept-when-empty.
  out <- print_at(80, shown <- contentvalidR:::.print_table(
    tab, keep = c(contentvalidR:::.table_keep, "I-CVI")))
  expect_identical(shown, c("item", "estimate", "p"))
  # A decisive test's "--" is explained by a note, so p stays by default.
  expect_true(any(grepl("^  Item +Estimate +p$", out)))
  out <- print_at(80, shown <- contentvalidR:::.print_table(
    tab, keep_empty = "I-CVI"))
  expect_identical(shown, c("item", "estimate", "I-CVI"))
})

test_that("gaps widen back to two spaces once a drop makes the table fit (step 4)", {
  tab <- data.frame(item = c("A1", "A2"), decision = c("Retain", "Review"),
                    estimate = c(".81", ".77"),
                    `a long column heading` = c("x", "y"),
                    check.names = FALSE, stringsAsFactors = FALSE)
  out <- print_at(40, contentvalidR:::.print_table(tab))
  expect_match(as_text(out), "Not shown for width: A long column heading.",
               fixed = TRUE)
  # The name is never broken across lines (step 7).
  expect_true(any(grepl("A long column heading.", out, fixed = TRUE)))
  # Item, Decision and Estimate fit at two spaces, so they get them.
  expect_true(any(grepl("^  Item  Decision  Estimate$", out)))
  # Without the drop the table would not fit even at one space.
  expect_gt(2 + sum(nchar(c("Item", "Decision", "Estimate",
                            "A long column heading"))) + 3, 40)
})

test_that("keep names printed headings, in any case (step 4)", {
  tab <- data.frame(item = c("A1", "A2"), `Round 1` = c("Retain", "Review"),
                    extra = c("aaaaaaaaaaaaaaaaaaaa", "bbbbbbbbbbbbbbbbbbbb"),
                    check.names = FALSE, stringsAsFactors = FALSE)
  out <- print_at(30, shown <- contentvalidR:::.print_table(
    tab, keep = "round 1", as_is = "Round 1"))
  expect_identical(shown, c("item", "Round 1"))
  expect_match(as_text(out), "Not shown for width: Extra.", fixed = TRUE)
})

test_that("the I-CVI table keeps the statistic it reports (step 5)", {
  M <- matrix(c(1, 1, 1, 1, 1, 1, 1, 0, 1, 1, 0, 0), nrow = 4,
              dimnames = list(NULL, c("A_long_item_name", "Item2", "Item3")))
  out <- print_at(30, print(cvi(M)))
  heading <- out[grepl("^  Item ", out)][1]
  expect_match(heading, "I-CVI", fixed = TRUE)
})

test_that("a two-by-two table never loses a column (step 5)", {
  pred <- c(TRUE, TRUE, FALSE, FALSE, TRUE, FALSE)
  act <- c(TRUE, FALSE, FALSE, TRUE, TRUE, FALSE)
  for (w in c(30L, 40L, 50L)) {
    out <- print_at(w, print(reproducibility_phi(pred, act)))
    expect_false(any(grepl("Not shown for width", out, fixed = TRUE)),
                 info = paste("width", w))
  }
})

test_that("earlier rules keep what their verdicts are read from (step 5)", {
  d <- read.csv(system.file("extdata", "expert_essentiality_example.csv",
                            package = "contentvalidR"))[, -1]
  fit <- expert_validity(d, mode = "essentiality")
  for (w in c(50L, 60L)) {
    out <- print_at(w, print(fit, legacy = TRUE))
    i <- grep("Lawshe (1975)", out, fixed = TRUE)[1]
    expect_match(out[i], "CVR", fixed = TRUE, info = paste("width", w))
  }
})

test_that("the domain flags keep the count and the shares they read (step 5)", {
  items <- data.frame(item = paste0("I", 1:7),
                      cell = c(rep("Knowledge of the domain", 4),
                               rep("Application in practice", 2),
                               "Evaluation of evidence"),
                      stringsAsFactors = FALSE)
  fit <- domain_validity(items)
  out <- print_at(40, print(fit))
  heading <- out[grepl("^  Cell ", out)][1]
  for (h in c("Items", "Share", "Expected")) {
    expect_match(heading, h, fixed = TRUE, info = h)
  }
})

test_that("the items that change without a judge print as sentences when the table would not fit (step 6)", {
  items <- data.frame(item = c("Item1", "Item2"), fragile = c(TRUE, TRUE),
                      n_raters = c(6L, 6L),
                      n_relevant = c(5L, 4L),
                      status_full_panel = c("Supported", "Supported"),
                      changes_without = c("Judge A, Judge D", "Judge B"),
                      stringsAsFactors = FALSE)
  wide <- print_at(80, contentvalidR:::.print_fragile_items(items))
  expect_true(any(grepl("^  Item +Relevant +Status +Changes without$", wide)))
  narrow <- print_at(30, contentvalidR:::.print_fragile_items(items))
  # The judges are the point of the table: no column is dropped, and each
  # item becomes a sentence instead.
  expect_false(any(grepl("Not shown for width", narrow, fixed = TRUE)))
  expect_match(as_text(narrow),
               "Item2: 4 of 6 relevant (Supported); changes without Judge B.",
               fixed = TRUE)
})

test_that(".fits_console measures the tightest spacing", {
  tab <- data.frame(a = "1234567890", b = "1234567890",
                    stringsAsFactors = FALSE)
  # 2 + 10 + 1 + 10 = 23 columns.
  old <- options(width = 23)
  on.exit(options(old), add = TRUE)
  expect_true(contentvalidR:::.fits_console(tab))
  options(width = 22)
  expect_false(contentvalidR:::.fits_console(tab))
})

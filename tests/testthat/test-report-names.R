# A name in the note of an APA table reads as the user gave it (#121). The note
# names items in three sentences; its numbers still take the minus sign.

minus <- intToUtf8(0x2212L)
names_given <- c("-1", "Site -2", "*V*", "A--3", "p")

note_of <- function(fit) attr(content_report(fit), "note")
md_of <- function(fit) {
  # Markdown wraps the note, so it is read as one line.
  md <- as.vector(unclass(content_report(fit, format = "markdown")))
  gsub(" +", " ", paste(md, collapse = " "))
}
no_marks <- function(x) {
  !any(grepl(intToUtf8(0xE000L), x, fixed = TRUE) |
         grepl(intToUtf8(0xE001L), x, fixed = TRUE))
}

test_that("the minus sign goes to numbers only, whatever the alphabet", {
  keep <- c("Caf\u00e9-1", "\u5b66\u6821-3", "(A)-1", "50%-60%", "1/-1",
            "Tucker-Lewis", "1-2", "pp. 6-47", "--")
  expect_identical(contentvalidR:::.apa_minus(keep), keep)
  expect_identical(contentvalidR:::.apa_minus(c("-1", "[-.15, -2]", "(-1 to 1)")),
                   paste0(c("", "[", "("), minus,
                          c("1", paste0(".15, ", minus, "2]"), "1 to 1)")))
})

test_that("a note on intervals that include p0 keeps the item names", {
  # 13 of 18: the exact test retains the item, and its interval reaches .49.
  d <- expand.grid(rater = 1:18, item = names_given, stringsAsFactors = FALSE)
  d$target_construct <- "A"
  d$assigned_construct <- ifelse(d$rater <= 13, "A", "B")
  fit <- sort_validity(d)
  expect_match(note_of(fit), "-1, Site -2, *V*, A--3, p are retained although",
               fixed = TRUE)
  expect_match(md_of(fit),
               "-1, Site -2, \\*V\\*, A--3, p are retained although", fixed = TRUE)
  expect_true(no_marks(c(note_of(fit), md_of(fit))))
})

test_that("a Delphi note keeps the item names", {
  d <- expand.grid(expert = paste0("e", 1:8), item = names_given, round = 1:2,
                   stringsAsFactors = FALSE)
  d$rating <- 4
  d$rating[d$round == 1 & d$expert %in% c("e1", "e2")] <- 3
  # Two items lose an expert in round 1, so they rest on fewer pairs.
  gone <- d$round == 1 & d$expert == "e8" & d$item %in% c("-1", "Site -2")
  fit <- delphi_validity(d[!gone, ], lo = 1, hi = 4, B = 20, seed = 1,
                         agree_cut = 3)
  expect_match(note_of(fit), "7 for -1 and Site -2", fixed = TRUE)
  expect_match(md_of(fit), "7 for -1 and Site -2", fixed = TRUE)
  expect_true(no_marks(c(note_of(fit), md_of(fit))))
})

test_that("a note on intervals without width keeps the item names", {
  raw <- contentvalidR:::.report_note(
    structure(list(settings = list(alpha = 0.05, stability = "kappa",
                                   kappa_weights = "quadratic")),
              class = "contentvalid_delphi"),
    c("item", "kappa", "95% CI"),
    flat = contentvalidR:::.mark_label(c("-1", "p")))
  out <- contentvalidR:::.around_labels(raw, words = contentvalidR:::.apa_minus)
  expect_match(out, "equal limits (-1, p) has no width", fixed = TRUE)
  expect_true(no_marks(out))
})

test_that("numbers in a note still take the minus sign", {
  x <- contentvalidR:::.around_labels(
    paste0("From -1 to 1 for ", contentvalidR:::.mark_label("-1"), ", or -.5."),
    words = contentvalidR:::.apa_minus)
  expect_identical(x, paste0("From ", minus, "1 to 1 for -1, or ", minus, ".5."))
  expect_identical(contentvalidR:::.around_labels(character(0)), character(0))
  expect_identical(contentvalidR:::.mark_label(character(0)), character(0))
})

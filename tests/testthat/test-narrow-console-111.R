# Tables in a narrow console: four faults the nomologR maintainers found when
# they compared the two printers (#111).

colliding_names <- function() {
  data.frame(item = c("Clarity of the first wording option in the stem",
                      "Clarity of the second wording option in the stem",
                      "Clarity of the third wording option in the stem"),
             estimate = c(".81", ".77", ".93"),
             decision = c("Retain", "Revise", "Retain"),
             stringsAsFactors = FALSE)
}

test_that("names that would read alike are not shortened, and no line says so", {
  tab <- colliding_names()
  for (w in c(30L, 40L)) {
    old <- options(width = w)
    out <- utils::capture.output(contentvalidR:::.print_table(tab))
    options(old)
    expect_false(any(grepl("Long names are shortened", out, fixed = TRUE)))
    # Each name is printed in full, so the rows stay apart.
    for (nm in tab$item) expect_true(any(grepl(nm, out, fixed = TRUE)))
  }
})

test_that("names are not shortened when the table would still not fit", {
  # At the 12-column floor the decision columns alone are too wide.
  tab <- data.frame(item = c("Alpha beta gamma delta epsilon", "Zeta eta"),
                    decision = c("Retain", "Revise"),
                    `contrast p` = c("< .001", ".132"),
                    `omnibus p` = c("< .001", ".132"),
                    check.names = FALSE, stringsAsFactors = FALSE)
  old <- options(width = 30)
  on.exit(options(old), add = TRUE)
  out <- utils::capture.output(contentvalidR:::.print_table(tab))
  expect_false(any(grepl("Long names are shortened", out, fixed = TRUE)))
  expect_true(any(grepl("Alpha beta gamma delta epsilon", out, fixed = TRUE)))
})

test_that("names that can be shortened to fit still are, and the line says so", {
  tab <- colliding_names()[, c("item", "decision")]
  tab$item <- c("Alpha clarity of the wording in the stem",
                "Beta relevance of the wording to the domain",
                "Gamma fit of the wording with the audience")
  old <- options(width = 40)
  on.exit(options(old), add = TRUE)
  out <- utils::capture.output(contentvalidR:::.print_table(tab))
  expect_lte(max(nchar(out, type = "width")), 40L)
  expect_true(any(grepl("Long names are shortened", out, fixed = TRUE)))
})

test_that(".shorten_middle counts console columns, not characters", {
  skip_if_not(isTRUE(l10n_info()[["UTF-8"]]))
  cjk <- c(paste0("\u5185\u5bb9\u59a5\u5f53\u6027\u306e\u8a55\u4fa1",
                  "\u306b\u95a2\u3059\u308b\u9805\u76ee\u4e00"),
           paste0("\u5c3a\u5ea6\u306e\u660e\u77ad\u3055\u306b\u3064",
                  "\u3044\u3066\u5c0b\u306d\u308b\u8cea\u554f\u4e8c"))
  s <- contentvalidR:::.shorten_middle(cjk, 12)
  expect_true(all(nchar(s, type = "width") <= 12L))
  expect_true(all(startsWith(s, substr(cjk, 1L, 2L))))
  expect_true(all(endsWith(s, substring(cjk, nchar(cjk)))))
  # ASCII names shorten as before.
  expect_identical(contentvalidR:::.shorten_middle("Alpha beta gamma delta", 12),
                   "Alpha...elta")
  tab <- data.frame(item = cjk, decision = c("Retain", "Revise"),
                    stringsAsFactors = FALSE)
  old <- options(width = 30)
  on.exit(options(old), add = TRUE)
  out <- utils::capture.output(contentvalidR:::.print_table(tab))
  expect_lte(max(nchar(out, type = "width")), 30L)
  expect_true(any(grepl("Long names are shortened", out, fixed = TRUE)))
})

test_that("the call a note points to is not split across lines", {
  tab <- data.frame(item = c("A", "B"), a = c("1.00", "2.00"),
                    bbbbbbbbbbbb = c("3.00", "4.00"),
                    cccccccccccc = c("5.00", "6.00"),
                    decision = c("Retain", "Revise"), stringsAsFactors = FALSE)
  call <- 'as.data.frame(x, component = "items")'
  for (w in 30:60) {
    old <- options(width = w)
    out <- utils::capture.output(contentvalidR:::.print_table(tab, more = call))
    options(old)
    if (!any(grepl("Not shown for width", out, fixed = TRUE))) next
    # Output is plain ASCII: the no-break spaces are turned back.
    expect_false(any(grepl("[^ -~]", out, useBytes = TRUE)))
    if (nchar(call) <= min(w, 80L) - 1L - 2L) {
      expect_true(any(grepl(call, out, fixed = TRUE)), info = paste("width", w))
    } else {
      # Too long to bind: wrapping it beats running past the console.
      expect_lte(max(nchar(out, type = "width")), w)
    }
  }
})

test_that(".bind_call binds calls, not prose, and only calls that fit", {
  nb <- "\u00a0"
  expect_identical(contentvalidR:::.bind_call('nomo_table(x, "items")'),
                   paste0("nomo_table(x,", nb, '"items")'))
  prose <- "x$table (one row per panel size and rate)"
  expect_identical(contentvalidR:::.bind_call(prose), prose)
  long <- 'as.data.frame(x, component = "scale_summary")'
  expect_identical(contentvalidR:::.bind_call(long, room = 20), long)
})

# Printed numbers follow the APA Publication Manual (7th ed., Section 6.36).
#
# * A statistic that cannot exceed 1 in absolute value is printed without a
#   leading zero: proportions, correlations, agreement coefficients, and p
#   values (.83, -.43). One that can exceed 1 keeps it: F, chi-square, mean
#   ratings, severities, logits (0.57).
# * Two decimals by default, which Section 6.36 recommends for proportions,
#   correlations, and test statistics.
# * p values are exact to three decimals, and below .001 are printed as < .001,
#   never as 0.000.
# * Intervals are printed as [LL, UL], with the level in the column heading
#   (Section 6.43).
#
# Only what is printed is formatted. Results objects keep full precision.
#
# The style is shared with nomologR (JUhalt/nomologR#144): rounding half away
# from zero, so .625 prints .63; "--" for a missing value; "p > .999" rather
# than 1.000.

# The missing marker in printed numbers and tables.
.missing_mark <- "--"

# Rounds half away from zero for display, so exact ties do not round to even
# (R's own rule, under which 5 of 8 prints .62 and 3 of 8 prints .38). The
# 1e-9 absorbs the binary error that leaves .625 a hair below its tie.
.half_up <- function(x, digits) {
  s <- 10^digits
  out <- sign(x) * floor(abs(x) * s + 0.5 + 1e-9) / s
  out[!is.na(out) & out == 0] <- 0
  out
}

.fmt <- function(x, digits = 2, bounded = TRUE) {
  x <- as.numeric(x)
  finite <- is.finite(x)
  x[finite] <- .half_up(x[finite], digits)
  out <- formatC(x, format = "f", digits = digits)
  if (bounded) out <- sub("^(-?)0\\.", "\\1.", out)
  # A value that rounds to zero keeps no sign: -.00 reads as a real negative.
  zero <- formatC(0, format = "f", digits = digits)
  if (bounded) zero <- sub("^0\\.", ".", zero)
  out[out == paste0("-", zero)] <- zero
  out[is.na(x)] <- .missing_mark
  out
}

# A p value to three decimals, "< .001" below that, and "> .999" where three
# decimals would print 1.000 (APA 7, Section 6.36). In a cell of an APA table
# (`table = TRUE`) the bound is written as APA's sample tables write it,
# "<.001" and ">.999"; sentences, notes and the console keep the spaces.
.fmt_p <- function(p, table = FALSE) {
  p <- as.numeric(p)
  out <- .fmt(p, digits = 3, bounded = TRUE)
  sp <- if (isTRUE(table)) "" else " "
  out[!is.na(p) & p < .001] <- paste0("<", sp, ".001")
  out[!is.na(p) & out == "1.000"] <- paste0(">", sp, ".999")
  out
}

# The minus sign of an APA table. APA sets a negative number with a true
# minus sign (U+2212), not the hyphen. It is used only where a table is
# written for a manuscript: the cells and the note of content_report()'s
# APA table and its Markdown. The console printouts, the numbers in results
# and stored text, and the handoff keep the ASCII hyphen, so nothing a
# reader or downstream code parses depends on the locale. A hyphen becomes
# the minus only where it starts a number: not after a letter or digit of any
# alphabet, a point, a closing bracket, a percent sign or a slash
# ("Hinkin-Tracey", "A-1", "50%-60%"), and not in the missing mark "--".
.apa_minus <- function(x) {
  if (!length(x)) return(x)
  gsub("(?<![\\p{L}\\p{N}_.)%/-])-(?=[.0-9])", .minus_sign, x, perl = TRUE)
}

# The names a user gave, inside a sentence the package wrote. A name is
# marked, with two private-use characters, while the sentence is built;
# .around_labels() then applies one function to the package's words and
# another to the names, and drops the marks. So an item called "-1" keeps
# its hyphen in a note whose numbers take the minus sign.
.label_open <- intToUtf8(0xE000L)
.label_close <- intToUtf8(0xE001L)

.mark_label <- function(x) {
  if (!length(x)) return(x)
  paste0(.label_open, x, .label_close)
}

.around_labels <- function(x, words = identity, labels = identity) {
  if (!length(x)) return(x)
  vapply(strsplit(x, .label_open, fixed = TRUE), function(part) {
    # Every part but the first opens with a name, which ends at the mark.
    rest <- part[-1L]
    end <- regexpr(.label_close, rest, fixed = TRUE)
    paste0(words(part[1L]),
           paste0(labels(substr(rest, 1L, end - 1L)),
                  words(substring(rest, end + 1L)), collapse = ""))
  }, character(1))
}

# U+2212, built from its code point so that the source stays ASCII.
.minus_sign <- intToUtf8(0x2212L)

# The APA minus back to the hyphen where it cannot be shown: a session whose
# locale is not UTF-8, or a document being knitted to PDF through LaTeX,
# whose default engine stops at the character ("Unicode character not set
# up for use with LaTeX"). The object keeps the minus; only what is printed
# changes.
.console_minus <- function(x) {
  if (!length(x) || (.utf8_output() && !.latex_knit())) return(x)
  gsub(.minus_sign, "-", x, fixed = TRUE)
}

# The Markdown lines as printed. Knitted to PDF in a chunk whose results go
# into the document as Markdown, the minus becomes LaTeX's own, $-$, which
# pandoc passes to LaTeX as math; elsewhere it is printed as the console
# shows it.
.markdown_minus <- function(x) {
  if (length(x) && .latex_knit() && .asis_chunk()) {
    return(gsub(.minus_sign, "$-$", x, fixed = TRUE))
  }
  .console_minus(x)
}

# Whether the session can print characters beyond ASCII: a UTF-8 locale.
# A function of its own so that tests can stand in for another locale.
.utf8_output <- function() isTRUE(l10n_info()[["UTF-8"]])

# Whether knitr is knitting a document to LaTeX (PDF output) right now.
.latex_knit <- function() {
  isTRUE(getOption("knitr.in.progress")) &&
    requireNamespace("knitr", quietly = TRUE) &&
    isTRUE(knitr::is_latex_output())
}

# Whether the chunk being knitted writes its results into the document as
# Markdown (results = "asis").
.asis_chunk <- function() {
  requireNamespace("knitr", quietly = TRUE) &&
    identical(knitr::opts_current$get("results"), "asis")
}

# An alpha level keeps the digits it was given, with at least two: .05, .10,
# .025, .001. Rounding to two decimals would print .001 as .00. A computed
# level such as .05 / 3 is shown to three significant digits (.0167). The
# text never depends on the session's `digits` or `OutDec` options, because
# it also goes into the handoff.
.fmt_alpha <- function(alpha) {
  alpha <- as.numeric(alpha)
  out <- vapply(alpha, function(a) {
    if (is.na(a)) return(.missing_mark)
    a <- signif(a, 3)
    given <- format(a, digits = 15, scientific = FALSE, drop0trailing = TRUE,
                    decimal.mark = ".")
    decimals <- if (grepl(".", given, fixed = TRUE)) {
      nchar(sub("^[^.]*\\.", "", given))
    } else {
      0L
    }
    formatC(a, format = "f", digits = max(2L, decimals), decimal.mark = ".")
  }, character(1))
  sub("^0\\.", ".", out)
}

# "p = .021", "p < .001" when it is that small, or "p > .999".
.p_phrase <- function(p) {
  txt <- .fmt_p(p)
  ifelse(startsWith(txt, "<") | startsWith(txt, ">"), paste("p", txt),
         paste("p =", txt))
}

.fmt_ci <- function(lo, hi, digits = 2, bounded = TRUE) {
  out <- sprintf("[%s, %s]", .fmt(lo, digits, bounded), .fmt(hi, digits, bounded))
  out[is.na(lo) | is.na(hi)] <- .missing_mark
  out
}

# A value printed beside its cut. Two decimals can make a value just below the
# cut print as the cut itself ("Phi = .80, below the .80"), so such a value
# gets a third decimal.
.fmt_beside_cut <- function(x, cut, digits = 2L) {
  if (!is.na(x) && x < cut && .fmt(x, digits) == .fmt(cut, digits)) {
    return(.fmt(x, digits + 1L))
  }
  .fmt(x, digits)
}

# The heading for an interval column, such as "95% CI".
.ci_label <- function(alpha) {
  paste0(format(100 * (1 - alpha)), "% CI")
}

# Prints a table of already-formatted text in the style shared with
# nomologR, under the narrow-console rule the two packages agreed (#111):
#
# 1. Layout. Indented two spaces, columns two spaces apart, text left-aligned
#    and numbers right-aligned. Intervals ("[.12, .34]"), counts ("18/20"),
#    percentages and "< .001" are numbers. Headings are in sentence case; a
#    symbol lowercase by convention (p, n, df, r) keeps its case, and a
#    heading that is data, such as an item ID, is printed as given (`as_is`).
#    Two columns may share a heading, such as "95% CI" after each of two
#    estimates. A table with no rows prints nothing: the caller says why.
# 2. Empty columns. A column whose every cell is blank or the missing mark is
#    dropped, except the stub and the columns in `keep_empty`: the decisive
#    tests whose "--" a note explains.
# 3. Width. The console's width, getOption("width"), with no floor.
# 4. A table wider than the console tightens its gaps to one space, then
#    drops columns from the right, never the stub or a `keep` column (matched
#    to the printed heading in any case), and widens its gaps again if what
#    is left fits with them.
# 5. `keep` holds what a reader needs to check the decision: the decision or
#    status, and what it is read from, whether its test (with the statistic
#    and df an APA results table reports beside a p, so that a p never stands
#    without its test) or its count and the criterion the count is compared
#    with. A decision that names what it was read from, as the evidence
#    table's "Held back: 2" does, needs nothing more. A table that makes no
#    decision keeps the statistic it reports.
# 6. Still too wide with nothing left to drop: the stub's names are shortened
#    in the middle, keeping their start and end, to no fewer than 12 columns,
#    but only if the table then fits and the names stay distinct; otherwise
#    they print in full and the lines wrap. A table may use its own fallback
#    instead: the evidence table numbers its stages, a cross-tabulation names
#    its column variable once (.print_cross_tab()), and the items that change
#    without one judge become sentences.
# 7. The note: "Not shown for width: A, B. See <call> for every column.", a
#    column that shares its heading named after the one it follows ("95% CI
#    for V"). Each name, and the call (`more`), is kept on one line when it
#    fits on one.
#
# Returns the headings it printed, invisibly, so a key can leave out a
# column that was not shown.
.print_table <- function(tab, keep = .table_keep, more = "as.data.frame(x)",
                         indent = 2L, gap = 2L, as_is = character(0),
                         keep_empty = .table_keep) {
  tab <- as.data.frame(tab, stringsAsFactors = FALSE, check.names = FALSE)
  if (!ncol(tab) || !nrow(tab)) return(invisible(character(0)))
  heads <- names(tab)
  # A heading that is data, such as an item ID or a round label, is printed
  # as given (`as_is`); `keep` and `keep_empty` name printed headings.
  shown <- ifelse(heads %in% as_is, heads, .sentence_case(heads))
  in_list <- function(h, list) tolower(h) %in% tolower(list)
  cells <- lapply(tab, function(v) {
    v <- as.character(v)
    v[is.na(v)] <- .missing_mark
    v
  })
  # Empty everywhere: nothing a reader can use. The stub stays, and so does
  # a decisive test whose "--" the notes explain.
  empty <- vapply(cells, function(v) all(v %in% c("", .missing_mark)),
                  logical(1))
  empty[1L] <- FALSE
  empty[in_list(shown, keep_empty)] <- FALSE
  cells <- cells[!empty]
  heads <- heads[!empty]
  shown <- shown[!empty]
  kept <- in_list(shown, keep)
  right <- vapply(cells, .looks_numeric, logical(1))
  # Every column has a cell: a table with no rows has already returned.
  width_of <- function(v) max(nchar(v, type = "width"))
  widths <- pmax(nchar(shown, type = "width"), vapply(cells, width_of, 0L))
  room <- getOption("width", 80L)
  usual_gap <- gap
  total <- function(g = gap) indent + sum(widths) + g * (length(widths) - 1L)
  # Tighter columns before fewer columns.
  if (total() > room && gap > 1L) gap <- 1L
  # A column left out is named by its heading, or, where two share one,
  # after the estimate it follows ("95% CI for V, 95% CI for I-CVI").
  named <- shown
  shared <- which(shown %in% shown[duplicated(shown)] & seq_along(shown) > 1L)
  named[shared] <- paste(shown[shared], "for", shown[shared - 1L])
  dropped <- character(0)
  while (total() > room) {
    can_go <- which(seq_along(shown) > 1L & !kept)
    if (!length(can_go)) break
    j <- max(can_go)
    dropped <- c(named[j], dropped)
    cells <- cells[-j]
    heads <- heads[-j]
    shown <- shown[-j]
    named <- named[-j]
    kept <- kept[-j]
    right <- right[-j]
    widths <- widths[-j]
  }
  # The columns left may fit with the usual gaps again.
  if (length(dropped) && total(usual_gap) <= room) gap <- usual_gap
  # Nothing left to drop and still too wide (long item names beside the
  # columns a decision rests on): the names are shortened in the middle,
  # keeping their start and end, to no fewer than 12 columns. They are
  # shortened only when that makes the table fit and the names stay
  # distinct; otherwise they are printed in full, since a line still too
  # wide wraps on the console all the same (#111).
  shortened <- FALSE
  if (total() > room && widths[1] > 12L) {
    names_now <- cells[[1]]
    short <- .shorten_middle(names_now, max(12L, widths[1] - (total() - room)))
    short_width <- max(nchar(c(shown[1], short), type = "width"))
    fits <- total() - widths[1] + short_width <= room
    if (fits && !anyDuplicated(short) && !identical(short, names_now)) {
      cells[[1]] <- short
      widths[1] <- short_width
      shortened <- TRUE
    }
  }
  pad <- function(v, w, r) {
    sp <- strrep(" ", pmax(0L, w - nchar(v, type = "width")))
    if (r) paste0(sp, v) else paste0(v, sp)
  }
  line <- function(parts) {
    sub("[[:space:]]+$", "", paste0(strrep(" ", indent),
                                    paste(parts, collapse = strrep(" ", gap))))
  }
  out <- line(mapply(pad, shown, widths, right))
  n <- length(cells[[1L]])
  for (i in seq_len(n)) {
    out <- c(out, line(mapply(function(v, w, r) pad(v[i], w, r), cells, widths,
                              right)))
  }
  cat(out, sep = "\n")
  # The call a note points to is not split across lines when it fits on one
  # (#111).
  more <- .bind_call(more, room = .say_width() - indent)
  if (length(dropped)) {
    # So is each name it gives, such as "95% CI for V".
    fits <- nchar(dropped, type = "width") <= .say_width() - indent
    dropped[fits] <- gsub(" ", .nbsp, dropped[fits], fixed = TRUE)
    .say(paste0("Not shown for width: ", paste(dropped, collapse = ", "),
                ". See ", more, " for every column."), indent = indent,
         exdent = indent)
  }
  if (shortened) {
    .say(paste0("Long names are shortened in the middle to fit. See ", more,
                " for them in full."), indent = indent, exdent = indent)
  }
  invisible(heads)
}

# Whether a table fits the console at the tightest spacing .print_table()
# uses before it leaves a column out: indented two, columns one space apart.
# A table with its own fallback (rule 6 above) asks this first.
.fits_console <- function(tab, indent = 2L) {
  width <- vapply(seq_along(tab), function(j) {
    max(nchar(c(names(tab)[j], as.character(tab[[j]])), type = "width"))
  }, numeric(1))
  indent + sum(width) + length(width) - 1 <= getOption("width", 80L)
}

.table_keep <- c("decision", "status", "result", "p", "omnibus p",
                 "contrast p", "F test", "met", "meets")

# Text no wider than `w` console columns: a longer string keeps its start
# and end, joined by "...", so names that share an opening stay apart.
# Widths are display columns, so a wide (CJK) character counts as two.
.shorten_middle <- function(x, w) {
  x <- as.character(x)
  long <- !is.na(x) & nchar(x, type = "width") > w
  keep <- max(2L, w - 3L)
  head <- ceiling(keep / 2)
  tail <- keep - head
  x[long] <- vapply(x[long], function(s) {
    ch <- strsplit(s, "", fixed = TRUE)[[1]]
    cw <- nchar(ch, type = "width")
    n_head <- sum(cumsum(cw) <= head)
    n_tail <- sum(cumsum(rev(cw)) <= tail)
    paste0(paste(ch[seq_len(n_head)], collapse = ""), "...",
           paste(ch[length(ch) - rev(seq_len(n_tail)) + 1L], collapse = ""))
  }, character(1), USE.NAMES = FALSE)
  x
}

# The R calls in a pointer such as 'as.data.frame(x, component = "items")'
# with their spaces made no-break, so that .say() never wraps inside one.
# A parenthesis after a space, as in "x$table (one row per panel size)", is
# prose and may wrap. A call wider than `room`, the line's width, is left
# free to wrap, since bound it would run past the console.
.bind_call <- function(x, room = Inf) {
  calls <- gregexpr("[A-Za-z.][A-Za-z0-9._$]*\\([^()]*\\)", x)
  regmatches(x, calls) <- lapply(regmatches(x, calls), function(m) {
    fits <- nchar(m, type = "width") <= room
    m[fits] <- gsub(" ", .nbsp, m[fits], fixed = TRUE)
    m
  })
  x
}

# A percentage: whole numbers when the base is under 100, one decimal
# otherwise, rounded half up, with the missing marker for NA.
.fmt_pct <- function(p, base) {
  if (!length(p)) return(character(0))
  digits <- if (isTRUE(base >= 100)) 1L else 0L
  out <- paste0(formatC(.half_up(100 * as.numeric(p), digits), format = "f",
                        digits = digits), "%")
  out[is.na(p)] <- .missing_mark
  out
}

# A contingency table as a printable frame: the row variable's categories in
# the stub, one column per category of the column variable, headed with its
# name ("Actual: Retain").
.table_frame <- function(tab, prefix = TRUE) {
  tab <- as.table(tab)
  dn <- dimnames(tab)
  vars <- names(dn)
  if (is.null(vars)) vars <- c("", "")
  out <- data.frame(stub = dn[[1]], stringsAsFactors = FALSE)
  names(out) <- if (nzchar(vars[1])) vars[1] else " "
  for (j in seq_along(dn[[2]])) {
    head <- if (prefix && nzchar(vars[2])) paste0(vars[2], ": ", dn[[2]][j]) else dn[[2]][j]
    out[[head]] <- format(as.vector(tab[, j]), trim = TRUE)
  }
  out
}

# Prints a contingency table. Every cell is the result, so no column is
# dropped for width (#111). Its own fallback (rule 6 above .print_table()):
# when columns headed "Actual: Retain" do not fit, they are headed by the
# category alone, and a line above the table names the column variable once.
.print_cross_tab <- function(tab) {
  frame <- .table_frame(tab)
  var <- names(dimnames(as.table(tab)))[2]
  if (!.fits_console(frame) && length(var) && !is.na(var) && nzchar(var)) {
    frame <- .table_frame(tab, prefix = FALSE)
    cat("  Columns: ", .sentence_case(var), "\n", sep = "")
  }
  .print_table(frame, keep = names(frame))
}

# A heading in sentence case: "item" becomes "Item", "mean Psa" becomes
# "Mean Psa". Statistical symbols that are lowercase by convention stay so.
.sentence_case <- function(h) {
  keep_lower <- c("p", "n", "df", "r")
  fix <- grepl("^[a-z]", h) & !(h %in% keep_lower)
  h[fix] <- paste0(toupper(substr(h[fix], 1L, 1L)), substring(h[fix], 2L))
  h
}

# Whether a column of formatted text holds numbers, to be right-aligned:
# estimates, intervals, counts such as "18/20", percentages, "< .001" and the
# APA table's "<.001". A number may start with the hyphen or the APA minus.
# The missing marker (an em dash in Markdown) and "none" do not decide it.
.looks_numeric <- function(v) {
  v <- v[!(v %in% c("", .missing_mark, "\u2014", "none", "NA"))]
  if (!length(v)) return(TRUE)
  num <- "^([<>] ?)?(-|\u2212)?([0-9]+([.][0-9]+)?|[.][0-9]+)%?$"
  all(grepl(num, v) | grepl("^\\[.*\\]$", v) | grepl("^[0-9]+/[0-9]+$", v) |
        v %in% c("Inf", "-Inf"))
}

# Sections. A section is a blank line, a sentence-case title with no colon,
# and content indented two spaces. .section() starts one, so that the prose
# .say() prints under it is indented like its tables; .end_section() returns
# to the margin for a printout's closing paragraph, and every header starts
# at the margin.
.cv_print <- new.env(parent = emptyenv())
.cv_print$indent <- 0L

.section <- function(title) {
  cat("\n", title, "\n", sep = "")
  .cv_print$indent <- 2L
  invisible(NULL)
}

.end_section <- function() {
  .cv_print$indent <- 0L
  invisible(NULL)
}

# A printout's last lines, at the margin: a closing caveat and, after a blank
# line, the pointer to what else the object holds ("See summary(x) for ...").
.closing <- function(caveat = NULL, pointer = NULL, width = NULL) {
  .end_section()
  if (length(caveat)) {
    cat("\n")
    .say(paste(caveat, collapse = " "), width = width)
  }
  if (length(pointer)) {
    cat("\n")
    .say(pointer, width = width)
  }
  invisible(NULL)
}

# Wraps a sentence or paragraph to the console, never wider than 79 columns
# (min(width, 80) - 1). A test statistic, a sample size or an interval is
# never broken across lines: "p < .001", "N = 473", "[.65, .99]", "F(2, 14)
# = 3.21". Inside a section the default indent is the section's.
.say <- function(..., indent = NULL, exdent = NULL, width = NULL) {
  if (is.null(indent)) indent <- .cv_print$indent
  if (is.null(exdent)) exdent <- indent
  if (is.null(width)) width <- .say_width()
  txt <- .bind_phrases(paste(...))
  out <- strwrap(txt, width = width, indent = indent, exdent = exdent)
  cat(gsub(.nbsp, " ", out, fixed = TRUE), sep = "\n")
  invisible(NULL)
}

.say_width <- function() min(getOption("width", 80L), 80L) - 1L

.nbsp <- "\u00a0"

# Joins the parts of a phrase that must stay on one line with no-break
# spaces, which strwrap() does not split at; .say() turns them back.
.bind_phrases <- function(x) {
  # "p < .001", "N = 473", "Phi >= .80", "CI = confidence": a name, its
  # relation and the next word.
  rel <- "([<>]=?|!?=)"
  x <- gsub(paste0("\\b([A-Za-z][A-Za-z0-9-]*) ", rel, " "),
            paste0("\\1", .nbsp, "\\2", .nbsp), x, perl = TRUE)
  # "F(2, 14) = 3.21": a test statistic and its value.
  x <- gsub(paste0("\\) ", rel, " "), paste0(")", .nbsp, "\\1", .nbsp), x,
            perl = TRUE)
  # "[.65, .99]" and "F(2, 14)" or "chi-square(1, N = 40)"
  x <- gsub("\\[([^]\\[]*), ([^]\\[]*)\\]", paste0("[\\1,", .nbsp, "\\2]"),
            x, perl = TRUE)
  x <- gsub("\\(([0-9.]+), ", paste0("(\\1,", .nbsp), x, perl = TRUE)
  # "F test", "contrast p", "omnibus p": two-word terms a note defines.
  # Split, the second word would read as the term ("test = within-judge").
  x <- gsub("\\b(F|[Cc]ontrast|[Oo]mnibus) (test|p)\\b",
            paste0("\\1", .nbsp, "\\2"), x, perl = TRUE)
  x
}

# The first line of every printout: the object's class in angle brackets,
# then a plain-language title, on one line with no rule beneath it. A
# summary's tag ends in "summary": "<contentvalid_sort summary> Item-sort
# analysis". The form is shared with nomologR.
.print_header <- function(x, title) {
  cls <- class(x)[1]
  tag <- if (startsWith(cls, "summary.")) {
    paste(sub("^summary\\.", "", cls), "summary")
  } else {
    cls
  }
  .end_section()
  cat("<", tag, "> ", title, "\n", sep = "")
  invisible(NULL)
}

# A count with its noun in the right number: "1 item", "3 items".
.n_noun <- function(n, noun, plural = paste0(noun, "s")) {
  paste(n, ifelse(n == 1, noun, plural))
}

# The two degrees of freedom of an F test as APA writes them: whole numbers
# without decimals, "F(2, 15)", and corrected ones with them, "F(1.89,
# 20.84)". The pair is decided together, so a correction that happens to
# leave one of the two whole still prints both to the same precision:
# "F(1.39, 32.00)", never "F(1.39, 32)".
.fmt_df <- function(df1, df2, digits = 2) {
  is_whole <- function(v) is.na(v) | abs(v - round(v)) < 1e-8
  whole <- is_whole(df1) & is_whole(df2)
  one <- function(v) {
    out <- .fmt(v, digits, bounded = FALSE)
    w <- whole & !is.na(v)
    out[w] <- format(round(v[w]), trim = TRUE, scientific = FALSE)
    out
  }
  paste0(one(df1), ", ", one(df2))
}

# An F test as text: "F(2, 15) = 4.21". `Inf` is written without padding.
.fmt_f_test <- function(f, df1, df2, digits = 2) {
  value <- ifelse(is.infinite(f), "Inf", .fmt(f, digits, bounded = FALSE))
  sprintf("F(%s) = %s", .fmt_df(df1, df2, digits), value)
}

# Scale points as text, written alike: "1" and "4", or "0.333" and "1.333" on
# a scale with fractional points, never seven digits on one and six on another.
.fmt_scale <- function(x) {
  format(x, digits = 3, drop0trailing = TRUE, trim = TRUE)
}

# "4 or fewer experts": a panel too small for any count to reach alpha stays
# too small at every smaller size.
.or_fewer <- function(n, noun) {
  if (n <= 1L) paste("1", noun) else paste0(n, " or fewer ", noun, "s")
}

# Prints each distinct text once, led by every label it applies to, so an
# explanation shared by five items is read once rather than five times.
.say_grouped <- function(labels, texts, indent = NULL, exdent = NULL) {
  if (is.null(indent)) indent <- .cv_print$indent
  if (is.null(exdent)) exdent <- indent + 2L
  keep <- !is.na(texts) & nzchar(texts)
  for (txt in unique(texts[keep])) {
    .say(paste0(paste(labels[keep & texts == txt], collapse = ", "), ": ", txt),
         indent = indent, exdent = exdent)
  }
  invisible(NULL)
}

# The bullets of a "Flagged" section, shared with nomologR: one per unit,
# "- B2 (Review): A complete sentence.", units with the same decision and
# the same explanation grouped ("- B2, C2 (Review): ..."), review before
# no decision.
.say_flagged <- function(labels, decisions, texts) {
  indent <- .cv_print$indent
  texts <- ifelse(is.na(texts) | !nzchar(texts), "", texts)
  texts <- ifelse(nzchar(texts) & !grepl("[.!?]$", texts), paste0(texts, "."),
                  texts)
  key <- paste(decisions, texts, sep = "\r")
  order <- unique(key[order(decisions != "Review")])
  for (k in order) {
    same <- key == k
    .say(paste0("- ", paste(labels[same], collapse = ", "), " (",
                decisions[same][1], ")",
                if (nzchar(texts[same][1])) paste0(": ", texts[same][1])),
         indent = indent, exdent = indent + 2L)
  }
  invisible(NULL)
}

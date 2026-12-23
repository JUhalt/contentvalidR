# Earlier published methods, computed beside the current ones for teaching,
# the way a methods text reports eta-squared next to omega-squared. None of
# them decides anything: each workflow's own rule does. Every rule here is
# taken from its source as published, without extension, and is checked
# against the source's own worked values in test-earlier-methods.R.

# Lawshe (1975, Table 1): minimum CVR by panel size, labeled a one-tailed test
# at .05 and computed by Schipper. A unanimous panel's CVR of 1 is listed as
# .99. Panel sizes the table does not list have no minimum.
.lawshe_minimum_cvr <- c(`5` = .99, `6` = .99, `7` = .99, `8` = .75, `9` = .78,
                         `10` = .62, `11` = .59, `12` = .56, `13` = .54,
                         `14` = .51, `15` = .49, `20` = .42, `25` = .37,
                         `30` = .33, `35` = .31, `40` = .29)

.lawshe_minimum <- function(N) unname(.lawshe_minimum_cvr[as.character(N)])

# The fewest essential ratings that meet each tabled minimum. Up to nine
# panelists the tabled value is a reachable CVR printed to two decimals: .75
# is 7 of 8 and .78 is 8 of 9 (.778), the only values near them that nine
# panelists can produce. From ten up the table follows a normal approximation
# (Ayre & Scally, 2014), so the count is the first whose CVR reaches the
# printed value: 11 of 13, because 10 of 13 is .538 against .54. Comparing
# counts keeps 8 of 9 from failing a .78 that is itself 8 of 9 rounded.
.lawshe_minimum_count <- c(`5` = 5L, `6` = 6L, `7` = 7L, `8` = 7L, `9` = 8L,
                           `10` = 9L, `11` = 9L, `12` = 10L, `13` = 11L,
                           `14` = 11L, `15` = 12L, `20` = 15L, `25` = 18L,
                           `30` = 20L, `35` = 23L, `40` = 26L)

.lawshe_count <- function(N) unname(.lawshe_minimum_count[as.character(N)])

# Wilson et al. (2012, Table 2): the normal approximation to the
# binomial, z(1 - alpha) / sqrt(N) for a one-tailed test, with a value of 1 or
# more listed as .99.
.wilson_critical_cvr <- function(N, alpha) {
  v <- stats::qnorm(1 - alpha) / sqrt(N)
  ifelse(v >= 1, .99, v)
}

# Anderson and Gerbing (1991, Equations 5 and 6): the fewest target
# assignments m with P(n_c >= m) < alpha when each judge picks the target with
# probability .5. Then critical csv = (m - (N - m)) / N, which assumes the N - m
# judges who miss the target all pick one rival. NA when no count of N judges
# can reach significance.
.ag_critical_count <- function(N, alpha) {
  vapply(N, function(n) {
    if (is.na(n) || n < 1L) return(NA_integer_)
    m <- 0:n
    ok <- m[stats::pbinom(m - 1L, n, .5, lower.tail = FALSE) < alpha]
    if (length(ok)) as.integer(min(ok)) else NA_integer_
  }, integer(1))
}

# Yao et al. (2008, p. 486): Psa and Csv both at least .30, chosen for a
# four-domain sort, where an item assigned at random reaches its domain with
# probability .25.
.yao_cut <- .30

# A contentvalidR extension, not a published rule, approved by the maintainer
# and always labeled as one: Yao et al.'s reasoning carried to k constructs as
# chance plus .05, which is their .30 when k = 4. Undefined below two
# constructs, where chance is 1.
.yao_extension_cut <- function(k) {
  if (is.null(k) || is.na(k) || k < 2L) return(NA_real_)
  1 / k + .05
}

# Fleiss (1971): kappa for many raters assigning subjects to nominal
# categories. `ratings` has raters in rows and subjects in columns. Fleiss's
# formula needs the same raters on every subject, so a missing rating gives NA.
.fleiss_kappa <- function(ratings) {
  M <- as.matrix(ratings)
  if (anyNA(M) || nrow(M) < 2L || ncol(M) < 2L) return(NA_real_)
  n <- nrow(M)
  cats <- sort(unique(as.vector(M)))
  # Subjects in rows, categories in columns: how many raters chose each.
  counts <- vapply(cats, function(k) colSums(M == k), numeric(ncol(M)))
  counts <- matrix(counts, nrow = ncol(M))
  p_bar <- mean((rowSums(counts^2) - n) / (n * (n - 1)))
  p_e <- sum((colSums(counts) / (ncol(M) * n))^2)
  if (p_e >= 1) return(NA_real_)
  (p_bar - p_e) / (1 - p_e)
}

# Whether an estimate meets a published cutoff. The tolerance keeps a value
# that equals the cutoff in exact arithmetic, such as 7 of 8 for Lawshe's .75,
# from missing it through floating point.
.meets <- function(value, cut) {
  ifelse(is.na(value) | is.na(cut), NA, value >= cut - 1e-9)
}

.sort_earlier_methods <- function(results, alpha, n_constructs, show,
                                  constructs_given = FALSE) {
  m <- .ag_critical_count(results$n, alpha)
  # Compared as counts, n_c - n_o against 2m - N, so no rounding decides.
  ag <- ifelse(is.na(m) | results$n < 1L, NA,
               results$n_target - results$n_other_max >= 2L * m - results$n)
  ext_cut <- .yao_extension_cut(n_constructs)
  list(
    show = isTRUE(show),
    alpha = alpha,
    n_constructs = n_constructs,
    # Whether the analyst stated the number offered, or it was counted from
    # the constructs judges actually used, which can undercount.
    constructs_given = isTRUE(constructs_given),
    extension_cut = ext_cut,
    items = data.frame(
      item = results$item,
      target = results$target,
      n = results$n,
      psa = results$psa,
      csv = results$csv,
      decision = results$recommendation,
      ag_critical_n = m,
      ag_critical_csv = ifelse(is.na(m), NA_real_,
                               (2 * m - results$n) / results$n),
      ag_meets = ag,
      yao_meets = .meets(results$psa, .yao_cut) & .meets(results$csv, .yao_cut),
      extension_meets = .meets(results$psa, ext_cut) &
        .meets(results$csv, ext_cut),
      stringsAsFactors = FALSE
    )
  )
}

.essentiality_earlier_methods <- function(res, alpha, show) {
  lawshe_min <- .lawshe_minimum(res$N)
  wilson <- ifelse(res$N < 1L, NA_real_, .wilson_critical_cvr(res$N, alpha))
  lawshe_need <- .lawshe_count(res$N)
  lawshe_meets <- ifelse(is.na(lawshe_need), NA, res$ne >= lawshe_need)
  retained <- which(lawshe_meets %in% TRUE)
  list(
    show = isTRUE(show),
    alpha = alpha,
    items = data.frame(
      item = res$item,
      N = res$N,
      ne = res$ne,
      cvr = res$cvr,
      decision = res$recommendation,
      lawshe_minimum = lawshe_min,
      lawshe_meets = lawshe_meets,
      wilson_critical = wilson,
      wilson_meets = .meets(res$cvr, wilson),
      stringsAsFactors = FALSE
    ),
    # Lawshe's CVI is the mean CVR of the items his table retains. It needs
    # his table to cover every item's panel size.
    lawshe_cvi = if (anyNA(lawshe_min) || !length(retained)) NA_real_ else
      mean(res$cvr[retained]),
    lawshe_n_retained = length(retained)
  )
}

# Hernandez-Nieto (2002, pp. 130-137): the content validity coefficient. For
# each item, the mean rating divided by the scale maximum, minus (1/J)^J for
# the J judges who rated it (p. 132 makes the term item-specific when judges
# skip items); the total is the mean over items (p. 130). The bands are the
# book's (p. 120). It is shown for comparison only, with its shortcomings: it
# uses only the mean, so it cannot reflect agreement; (1/J)^J ignores the
# ratings and the number of scale points; and the bands are not derived. It
# needs a scale that starts at 0 or above, as the book's do.
.ccv <- function(R, items, lo, hi) {
  M <- as.matrix(R)
  J <- colSums(!is.na(M))
  mean_rating <- ifelse(J > 0, colSums(M, na.rm = TRUE) / pmax(J, 1L), NA_real_)
  usable <- lo >= 0 && hi > 0
  ccv <- if (usable) ifelse(J > 0, mean_rating / hi, NA_real_) else
    rep(NA_real_, ncol(M))
  pe <- ifelse(J > 0, (1 / J)^J, NA_real_)
  data.frame(item = items, J = as.integer(J), mean = mean_rating, ccv = ccv,
             pe = pe, ccv_corrected = ccv - pe,
             label = .ccv_label(ccv - pe), stringsAsFactors = FALSE)
}

.ccv_label <- function(x) {
  ifelse(is.na(x), NA_character_,
         ifelse(.meets(x, .90), "excellent",
                ifelse(.meets(x, .80), "satisfactory", "unacceptable")))
}

.relevance_earlier_methods <- function(B, scale, show, R, items, lo, hi, V) {
  ccv <- .ccv(R, items, lo, hi)
  ccv$V <- V
  total <- if (all(is.na(ccv$ccv_corrected))) NA_real_ else
    mean(ccv$ccv_corrected, na.rm = TRUE)
  list(
    show = isTRUE(show),
    fleiss_kappa = .fleiss_kappa(B),
    complete = !anyNA(B),
    S_CVI_Ave = scale$S_CVI_Ave,
    S_CVI_UA = scale$S_CVI_UA,
    ccv = ccv,
    ccv_total = total,
    ccv_total_label = .ccv_label(total),
    lo = lo,
    hi = hi
  )
}

# Whether to print the block: an explicit print() argument wins, then the
# choice made when the analysis ran. Objects saved before this existed print
# without it.
.show_earlier <- function(x, legacy) {
  if (!is.null(legacy)) {
    .validate_flag(legacy, "legacy")
    return(legacy)
  }
  em <- if (is.list(x$details)) x$details$earlier_methods else NULL
  isTRUE(em$show)
}

.verdict <- function(meets) {
  ifelse(is.na(meets), .missing_mark, ifelse(meets, "Meets", "Below"))
}

.earlier_heading <- function() {
  .section("Earlier methods, for comparison (not used for the decision)")
}

# An estimate can print as equal to its cutoff and still miss it, such as 10
# of 13 experts (a CVR of .538) against Lawshe's .54. Say so with three
# decimals, so the table does not appear to contradict itself.
.rounding_note <- function(items, value, cut, meets, rule, digits) {
  hit <- which(meets %in% FALSE & .fmt(value, digits) == .fmt(cut, digits))
  if (!length(hit)) return(invisible(NULL))
  # One sentence per cutoff, since panel sizes can differ between items. A
  # published cutoff such as .78 is exact at two decimals; a computed one such
  # as Wilson's z/sqrt(N) gets three.
  for (c1 in unique(cut[hit])) {
    h <- hit[cut[hit] == c1]
    exact <- abs(round(c1, digits) - c1) < 1e-12
    shown_cut <- .fmt(c1, if (exact) digits else 3)
    .say(paste0(
      paste0(items[h], " (", .fmt(value[h], 3), ")", collapse = ", "),
      if (length(h) == 1L) " prints" else " print",
      " at the ", rule, " criterion of ", shown_cut,
      " but ", if (length(h) == 1L) "falls" else "fall",
      " short of it before rounding."
    ))
  }
  invisible(NULL)
}

# How often an earlier rule agrees with the decision the workflow made.
.agreement_count <- function(meets, supported) {
  ok <- !is.na(meets) & !is.na(supported)
  c(agree = sum(meets[ok] == supported[ok]), of = sum(ok))
}

.print_sort_earlier <- function(em, digits) {
  it <- em$items
  if (is.null(it) || !nrow(it)) return(invisible(NULL))
  .earlier_heading()
  # The main table gives the full decision word. This one is wide, so the two
  # "no decision" words are shortened to keep each row on one line.
  decision <- ifelse(it$decision %in% c("Insufficient panel", "Insufficient data"),
                     "No decision", it$decision)
  tab <- data.frame(item = it$item, decision = decision,
                    Psa = .fmt(it$psa, digits), Csv = .fmt(it$csv, digits),
                    stringsAsFactors = FALSE, check.names = FALSE)
  sizes <- unique(it$n[it$n >= 1L])
  if (length(sizes) > 1L) tab$`A&G critical` <- .fmt(it$ag_critical_csv, digits)
  tab$`A&G (1991)` <- .verdict(it$ag_meets)
  tab$`Yao et al. (2008)` <- .verdict(it$yao_meets)
  # The extension gets its own column only where it differs from Yao's .30.
  ext_cut <- em$extension_cut
  show_ext <- !is.null(ext_cut) && !is.na(ext_cut) &&
    abs(ext_cut - .yao_cut) > 1e-9
  if (show_ext) tab$`extension*` <- .verdict(it$extension_meets)
  # Each earlier rule's verdict is the point of the table, so a narrow console
  # keeps it and what it is read from, Csv and the A&G cut, and loses Psa
  # first (#111).
  .print_table(tab, keep = c(.table_keep, "A&G (1991)", "Yao et al. (2008)",
                             "extension*", "Csv", "A&G critical"),
               more = "x$details$earlier_methods$items")
  cat("\n")

  alpha <- .fmt_alpha(em$alpha)
  worst_case <- paste(
    "Their critical value assumes every judge who misses the target picks the",
    "same rival. When those judges spread across several constructs, Csv can",
    "reach it with fewer target assignments than the exact test needs."
  )
  if (length(sizes) == 1L) {
    crit <- it$ag_critical_csv[it$n == sizes][1]
    .say(if (is.na(crit)) {
      paste0("Anderson and Gerbing (1991): with ", sizes, " judges no count ",
             "reaches significance at alpha = ", alpha, ", so their test ",
             "cannot be applied.")
    } else {
      paste0("Anderson and Gerbing (1991): Csv of at least ",
             .fmt(crit, digits), ", their critical value for ", sizes,
             " judges at alpha = ", alpha, " (Equations 5 and 6).")
    }, worst_case)
  } else {
    .say("Anderson and Gerbing (1991): Csv of at least the critical value for",
         "each item's number of judges at alpha =", paste0(alpha, "."),
         worst_case)
  }
  k <- em$n_constructs
  counted <- !isTRUE(em$constructs_given)
  .say("Yao et al. (2008): Psa and Csv both at least .30, set for a",
       "four-domain sort where chance assignment is .25.")
  if (show_ext) {
    .say(paste0(
      "Extension*: a contentvalidR extension, not a published rule. It ",
      "carries Yao et al.'s reasoning to this sort's ", k, " constructs as ",
      "chance plus .05, so Psa and Csv both at least ", .fmt(ext_cut, digits),
      " (1/", k, " + .05)."
    ), exdent = 2L)
  } else if (!is.null(ext_cut) && !is.na(ext_cut)) {
    .say("With 4 constructs, the contentvalidR extension of this rule to",
         "other numbers of constructs (chance plus .05) gives the same .30.")
  }
  if (counted && !is.null(ext_cut) && !is.na(ext_cut)) {
    .say(paste0(
      "The ", k, " constructs are the ones judges used. If more were offered, ",
      "set `n_constructs`, since chance depends on the number offered."
    ))
  }
  supported <- ifelse(it$decision %in% c("Retain", "Review"),
                      it$decision == "Retain", NA)
  ag <- .agreement_count(it$ag_meets, supported)
  yao <- .agreement_count(it$yao_meets, supported)
  ext <- .agreement_count(it$extension_meets, supported)
  if (!any(!is.na(supported))) {
    # Every item is without a decision (too few judges, or none), so there is
    # nothing for the earlier rules to agree with.
    .say("No item has a Retain or Review decision above, so there is nothing",
         "to compare the earlier rules with.")
  } else {
    .say(paste0("Agreement with the decision above: Anderson and Gerbing on ",
                ag[["agree"]], " of ", ag[["of"]], " items, Yao et al. on ",
                yao[["agree"]], " of ", yao[["of"]],
                if (show_ext) paste0(", the extension on ", ext[["agree"]],
                                     " of ", ext[["of"]]),
                "."))
  }
  # Each cut applies to both indices; name whichever one rounding hides.
  .rounding_note(it$item, it$psa, rep(.yao_cut, nrow(it)),
                 .meets(it$psa, .yao_cut), "Yao et al. Psa", digits)
  .rounding_note(it$item, it$csv, rep(.yao_cut, nrow(it)),
                 .meets(it$csv, .yao_cut), "Yao et al. Csv", digits)
  if (show_ext) {
    .rounding_note(it$item, it$psa, rep(ext_cut, nrow(it)),
                   .meets(it$psa, ext_cut), "extension Psa", digits)
    .rounding_note(it$item, it$csv, rep(ext_cut, nrow(it)),
                   .meets(it$csv, ext_cut), "extension Csv", digits)
  }
  .say("Csv counts only the single most-chosen rival construct (Anderson &",
       "Gerbing, 1991, p. 734). Pooling every other construct into it instead",
       "gives twice Psa minus one, a different index.")
  invisible(NULL)
}

.print_essentiality_earlier <- function(em, digits) {
  it <- em$items
  if (is.null(it) || !nrow(it)) return(invisible(NULL))
  .earlier_heading()
  tab <- data.frame(item = it$item, decision = it$decision,
                    essential = paste0(it$ne, "/", it$N),
                    CVR = .fmt(it$cvr, digits),
                    stringsAsFactors = FALSE, check.names = FALSE)
  sizes <- unique(it$N[it$N >= 1L])
  if (length(sizes) > 1L) {
    tab$`Lawshe min` <- .fmt(it$lawshe_minimum, digits)
    tab$`Wilson min` <- .fmt(it$wilson_critical, digits)
  }
  tab$`Lawshe (1975)` <- .verdict(it$lawshe_meets)
  tab$`Wilson et al. (2012)` <- .verdict(it$wilson_meets)
  # Both verdicts are read from the CVR and their minimums (#111).
  .print_table(tab, keep = c(.table_keep, "Lawshe (1975)", "Wilson et al. (2012)",
                             "CVR", "Lawshe min", "Wilson min"),
               more = "x$details$earlier_methods$items")
  cat("\n")

  alpha <- .fmt_alpha(em$alpha)
  if (length(sizes) == 1L) {
    # The minimums of the one panel size in play, from an item that was rated:
    # an unrated first item has none.
    rated <- which(it$N >= 1L)[1]
    lmin <- it$lawshe_minimum[rated]
    .say(if (is.na(lmin)) {
      paste0("Lawshe (1975, Table 1) lists no minimum for ", sizes,
             " panelists; the table covers 5 to 15, then every fifth size to ",
             "40.")
    } else {
      # His table gives two decimals, whatever `digits` the estimates use.
      paste0("Lawshe (1975, Table 1): minimum CVR ", .fmt(lmin, 2),
             " for ", sizes, " panelists (", .lawshe_count(sizes), " of ",
             sizes, "), which he labeled a one-tailed test at .05. ",
             "Wilson et al. (2012) found the table closer to a two-tailed ",
             "test.")
    })
    .say(paste0("Wilson et al. (2012, Table 2): minimum CVR ",
                .fmt(it$wilson_critical[rated], digits), ", the normal ",
                "approximation z/sqrt(N) at one-tailed alpha = ", alpha, "."))
  } else {
    .say("Lawshe (1975, Table 1) and Wilson et al. (2012, Table 2) set the",
         "minimum CVR by panel size, so each item's minimum is shown. Lawshe",
         "labeled his a one-tailed test at .05; Wilson et al. (2012) found it",
         "closer to a two-tailed test. Wilson's is z/sqrt(N) at one-tailed",
         "alpha =", paste0(alpha, "."))
    # Two rows can show a CVR equal to its minimum and get opposite verdicts,
    # so the rule that separates them is stated.
    .say(paste0(
      "Lawshe's minimum is applied as the fewest essential ratings that reach ",
      "it",
      if (any(it$N == 9L)) {
        paste0(": for 9 panelists his .78 is 8 of 9 (.778) printed to two ",
               "decimals, so 8 of 9 meets it.")
      } else {
        "."
      }
    ))
  }
  .rounding_note(it$item, it$cvr, it$lawshe_minimum, it$lawshe_meets,
                 "Lawshe", digits)
  .rounding_note(it$item, it$cvr, it$wilson_critical, it$wilson_meets,
                 "Wilson et al.", digits)
  .say("The decision above uses the exact binomial test (Ayre & Scally,",
       "2014).")
  .say(if (!is.na(em$lawshe_cvi)) {
    paste0("Lawshe's content validity index, the mean CVR of the items his ",
           "table retains: ", .fmt(em$lawshe_cvi, digits), " (",
           em$lawshe_n_retained, " item", if (em$lawshe_n_retained != 1L) "s",
           ").")
  } else if (anyNA(it$lawshe_minimum)) {
    paste("Lawshe's content validity index needs his table to cover every",
          "panel size here, so it is not shown.")
  } else {
    paste("Lawshe's content validity index is not defined here: no item met",
          "his minimum.")
  })
  invisible(NULL)
}

.print_relevance_earlier <- function(em, digits) {
  .earlier_heading()
  .say(paste0(
    "Fleiss' (1971) kappa on the relevant/not-relevant decision: ",
    if (!isTRUE(em$complete)) {
      "not computed, because it needs every expert to rate every item."
    } else if (is.na(em$fleiss_kappa)) {
      "undefined, because every decision was the same."
    } else {
      paste0(.fmt(em$fleiss_kappa, digits), ".")
    }
  ))
  .say(paste0(
    "S-CVI/Ave (", .fmt(em$S_CVI_Ave, digits), ") is the same index as the ",
    "average congruency percentage. Polit and Beck (2006) recommend .90 or ",
    "higher for it, and call .80 a reasonable, even strict, criterion for ",
    "S-CVI/UA (", .fmt(em$S_CVI_UA, digits), ")."
  ))
  .print_ccv(em, digits)
  invisible(NULL)
}

# Objects saved before the Ccv existed carry no `ccv`, and print without it.
.print_ccv <- function(em, digits) {
  cc <- em$ccv
  if (is.null(cc) || !nrow(cc)) return(invisible(NULL))
  author <- "Hern\u00e1ndez-Nieto (2002)"
  cat("\n")
  if (all(is.na(cc$ccv))) {
    .say(paste0("The content validity coefficient of ", author, " needs a ",
                "rating scale that starts at 0 or above; this one starts at ",
                format(em$lo), ", so it is not shown."))
    return(invisible(NULL))
  }
  .say(paste0("The content validity coefficient (Ccv) of ", author,
              ", with Aiken's V beside it"))
  tab <- data.frame(item = cc$item, V = .fmt(cc$V, digits),
                    Ccv = .fmt(cc$ccv_corrected, digits),
                    `book label` = ifelse(is.na(cc$label), .missing_mark, cc$label),
                    stringsAsFactors = FALSE, check.names = FALSE)
  .print_table(tab)
  cat("\n")
  .say(paste0("Total Ccv, the mean over items: ",
              .fmt(em$ccv_total, digits), " (", em$ccv_total_label, ")."))
  .say(paste0(
    "Ccv is the mean rating divided by the scale maximum (", format(em$hi),
    " here), minus (1/J)^J for the J judges who rated the item. The book ",
    "calls below .80 unacceptable and .90 or higher excellent."
  ))
  .rounding_note(cc$item, cc$ccv_corrected, rep(.80, nrow(cc)),
                 .meets(cc$ccv_corrected, .80), "Ccv", digits)
  .rounding_note(cc$item, cc$ccv_corrected, rep(.90, nrow(cc)),
                 .meets(cc$ccv_corrected, .90), "Ccv", digits)

  # Its shortcomings, printed wherever it is.
  # Two significant digits, since the term shrinks fast: .037 for three
  # judges, .0039 for four, .00032 for five.
  small <- function(x) {
    ifelse(x < .0001, "below .0001",
           sub("^0[.]", ".", formatC(x, format = "fg", digits = 2)))
  }
  pe <- unique(cc$pe[!is.na(cc$pe)])
  pe_text <- if (length(pe) == 1L) small(pe) else
    paste(small(max(pe)), "to", small(min(pe)))
  .say("Its shortcomings, which is why it does not decide anything here:")
  # Bullets hang: a wrapped line starts under the text, not under the "*".
  hang <- .cv_print$indent + 2L
  .say(paste(
    "* It uses only the mean rating, so it cannot reflect agreement,",
    "although the book presents it as measuring agreement too: in its own",
    "Table 7, ratings of 1, 3, 4, 5, 2 and of 3, 3, 3, 3, 3 both get .60."
  ), exdent = hang)
  .say(paste0(
    "* The correction for chance, (1/J)^J, depends only on the number of ",
    "judges, not on the ratings or the number of scale points, and is ",
    pe_text, " here."
  ), exdent = hang)
  floor_after <- if (length(pe) == 1L) {
    .fmt(em$lo / em$hi - pe, digits)
  } else {
    paste(.fmt(em$lo / em$hi - max(pe), digits), "to",
          .fmt(em$lo / em$hi - min(pe), digits))
  }
  .say(if (isTRUE(em$lo == 0)) {
    paste("* On a scale starting at 0, as here, Ccv before the correction is",
          "Aiken's V.")
  } else {
    paste0("* On a scale starting at ", format(em$lo), ", as here, Ccv ",
           "before the correction cannot fall below ",
           .fmt(em$lo / em$hi, digits), " (", format(em$lo), "/",
           format(em$hi), "), and after it not below that less (1/J)^J (",
           floor_after, " here), so unlike Aiken's V it does not reach 0 when ",
           "every judge gives the lowest rating.")
  }, exdent = hang)
  .say(paste(
    "* The .80 and .90 bands are stated without derivation or a test, and",
    "the book does not keep to them: its Example 11 calls .7968 acceptable."
  ), exdent = hang)
  invisible(NULL)
}

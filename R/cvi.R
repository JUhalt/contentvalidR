# Chance agreement of the modified kappa (Polit et al., 2007): the probability
# that exactly A of N experts rate an item relevant when each does so with
# probability .5. dbinom() can be one unit in the last place off (seen on
# R 4.5.0 for 1 of 4, where it gave a kappa of -7e-17 for an exact 0). Up to 50
# experts choose(N, A) and 2^N are both exact, so their quotient is as close as
# a double can be; larger panels keep dbinom().
.chance_agreement <- function(A, N) {
  out <- rep(NA_real_, length(N))
  small <- N > 0 & N <= 50
  large <- N > 50
  out[small] <- choose(N[small], A[small]) / 2^N[small]
  out[large] <- stats::dbinom(A[large], size = N[large], prob = 0.5)
  out
}

#' Content Validity Index (CVI)
#'
#' @description
#' Computes item-level Content Validity Index (I-CVI), scale-level average CVI
#' (S-CVI/Ave), universal-agreement CVI (S-CVI/UA), and the modified kappa
#' described by Polit et al. (2007).
#'
#' The I-CVI is the proportion of experts rating an item 3 or 4 on a 4-point
#' relevance scale (Lynn, 1986). Polit and Beck (2006) named the two
#' scale-level versions after finding that published studies used both without
#' saying which: S-CVI/UA is the share of items every expert rated relevant,
#' and S-CVI/Ave is the average of the I-CVIs, the same quantity as the average
#' congruency percentage. The two can differ sharply, since S-CVI/UA falls as
#' experts are added, so Polit and Beck recommend reporting both.
#'
#' For each item, modified kappa adjusts I-CVI for chance agreement using the
#' probability of observing exactly `A` agreements among `N` judges:
#'
#' \deqn{P_c = {N \choose A}(0.5)^N}{Pc = choose(N, A) * 0.5^N}
#'
#' and
#'
#' \deqn{k^* = \frac{\textrm{I-CVI} - P_c}{1 - P_c}.}{k* = (I-CVI - Pc) / (1 - Pc).}
#'
#' I-CVI is a proportion of what is usually a small panel, so an interval is
#' reported alongside it. The interval method is selectable; see `ci`.
#'
#' @param binary Matrix/data.frame with judges in rows and items in columns,
#'   coded `1 = relevant` and `0 = not relevant`. Every column is an item; a
#'   column whose name looks like a rater ID (such as `expert` or `rater_id`)
#'   stops the function, so remove it, or rename an item that has such a name.
#' @param na.rm Logical. If `FALSE` (default), missing ratings are an error.
#'   If `TRUE`, missing ratings are removed itemwise and each item's effective
#'   judge count is reported in `N`.
#' @param ci Interval method for I-CVI:
#'   * `"wilson"` (default): the Wilson (1927) score interval. Newcombe (1998)
#'     compared seven methods and recommends score intervals over the Wald
#'     interval.
#'   * `"agresti_coull"`: the adjusted Wald interval of Agresti and Coull
#'     (1998), which they show performs well even in small samples. Limits are
#'     clipped so they stay between 0 and 1.
#'   * `"exact"`: the Clopper and Pearson (1934) interval. It is conservative:
#'     Agresti and Coull (1998) show its coverage runs above the nominal level.
#'   * `"jeffreys"`: the Jeffreys interval, the equal-tailed interval of the
#'     posterior under the Jeffreys prior, Beta(0.5, 0.5), with the lower limit
#'     0 when no expert agreed and the upper limit 1 when all did (Brown et
#'     al., 2001, Section 3.1.3). For samples of 40 or fewer, Brown et al.
#'     found it comparable to the Wilson interval in coverage and length and
#'     recommend either, so it is not stronger evidence than Wilson's. Both
#'     have narrow dips in coverage for true proportions very near 0 or 1,
#'     which Brown et al. remove with modified versions; contentvalidR gives
#'     the unmodified intervals they recommend. It is Bayesian and never the
#'     default; the printout names the prior and how far the limits would move
#'     under a uniform prior, Beta(1, 1).
#'   * `"none"`: no interval is computed, and the interval columns are `NA`.
#' @param alpha Two-sided alpha level for the interval; `0.05` gives a 95%
#'   interval.
#'
#' @return A classed list with:
#'   - `item_level`: item, A, N, I_CVI, I_CVI_low, I_CVI_high, Pc, kappa_mod
#'   - `scale_level`: S_CVI_Ave and S_CVI_UA
#'   - `ci` and `alpha`: the interval settings used
#'
#' @references
#' Agresti, A., & Coull, B. A. (1998). Approximate is better than "exact" for
#' interval estimation of binomial proportions. *The American Statistician,
#' 52*(2), 119–126. \doi{10.1080/00031305.1998.10480550}
#'
#' Brown, L. D., Cai, T. T., & DasGupta, A. (2001). Interval estimation for a
#' binomial proportion. *Statistical Science, 16*(2), 101–133.
#' \doi{10.1214/ss/1009213286}
#'
#' Clopper, C. J., & Pearson, E. S. (1934). The use of confidence or fiducial
#' limits illustrated in the case of the binomial. *Biometrika, 26*(4),
#' 404–413. \doi{10.1093/biomet/26.4.404}
#'
#' Lynn, M. R. (1986). Determination and quantification of content validity.
#' *Nursing Research, 35*(6), 382–385.
#' \doi{10.1097/00006199-198611000-00017}
#'
#' Newcombe, R. G. (1998). Two-sided confidence intervals for the single
#' proportion: Comparison of seven methods. *Statistics in Medicine, 17*(8),
#' 857–872.
#' \doi{10.1002/(SICI)1097-0258(19980430)17:8<857::AID-SIM777>3.0.CO;2-E}
#'
#' Polit, D. F., & Beck, C. T. (2006). The content validity index: Are you
#' sure you know what's being reported? Critique and recommendations.
#' *Research in Nursing & Health, 29*(5), 489–497. \doi{10.1002/nur.20147}
#'
#' Polit, D. F., Beck, C. T., & Owen, S. V. (2007). Is the CVI an acceptable
#' indicator of content validity? Appraisal and recommendations. *Research in
#' Nursing & Health, 30*(4), 459–467. \doi{10.1002/nur.20199}
#'
#' Wilson, E. B. (1927). Probable inference, the law of succession, and
#' statistical inference. *Journal of the American Statistical Association,
#' 22*(158), 209–212. \doi{10.1080/01621459.1927.10502953}
#'
#' @examples
#' M <- matrix(
#'   c(1,1,1,1, 1,1,1,0, 1,1,0,0),
#'   nrow = 4,
#'   dimnames = list(NULL, c("Item1", "Item2", "Item3"))
#' )
#' cvi(M)
#' cvi(M, ci = "exact")
#' @export
cvi <- function(binary,
                na.rm = FALSE,
                ci = c("wilson", "agresti_coull", "exact",
                       "jeffreys", "none"),
                alpha = 0.05) {
  .validate_flag(na.rm, "na.rm")
  ci <- .choose(ci)
  .check_no_id_column(binary, "binary")
  X <- as.matrix(binary)
  if (length(dim(X)) != 2L || nrow(X) < 1L || ncol(X) < 1L) {
    stop("`binary` must contain at least one judge and one item.", call. = FALSE)
  }
  if (!is.numeric(X) && !is.logical(X)) {
    stop("`binary` must contain numeric/logical 0/1 values.", call. = FALSE)
  }

  bad <- !is.na(X) & !(X %in% c(0, 1))
  if (any(bad)) {
    stop("`binary` must contain only 0/1 values (plus NA when `na.rm = TRUE`).", call. = FALSE)
  }
  if (!isTRUE(na.rm) && anyNA(X)) {
    stop("Missing ratings found. Use `na.rm = TRUE` for itemwise deletion.", call. = FALSE)
  }

  item_names <- colnames(X)
  if (is.null(item_names)) item_names <- paste0("Item", seq_len(ncol(X)))
  if (anyNA(item_names) || any(!nzchar(trimws(item_names))) || anyDuplicated(item_names)) {
    stop("Item names must be unique, non-missing, and non-empty.", call. = FALSE)
  }

  N <- if (isTRUE(na.rm)) colSums(!is.na(X)) else rep.int(nrow(X), ncol(X))
  A <- colSums(X, na.rm = isTRUE(na.rm))
  I_CVI <- ifelse(N > 0, A / N, NA_real_)
  Pc <- .chance_agreement(A, N)
  kappa_mod <- (I_CVI - Pc) / (1 - Pc)
  kappa_mod[!is.finite(kappa_mod)] <- NA_real_
  interval <- .proportion_ci(A, N, method = ci, alpha = alpha)

  item_level <- data.frame(
    item = item_names,
    A = as.integer(A),
    N = as.integer(N),
    I_CVI = I_CVI,
    I_CVI_low = interval$low,
    I_CVI_high = interval$high,
    Pc = Pc,
    kappa_mod = kappa_mod,
    row.names = NULL,
    stringsAsFactors = FALSE
  )

  valid_items <- is.finite(I_CVI)
  scale_level <- data.frame(
    S_CVI_Ave = if (any(valid_items)) mean(I_CVI[valid_items]) else NA_real_,
    S_CVI_UA = if (any(valid_items)) mean(I_CVI[valid_items] == 1) else NA_real_,
    n_items = sum(valid_items),
    row.names = NULL
  )

  out <- list(
    item_level = item_level,
    scale_level = scale_level,
    na.rm = isTRUE(na.rm),
    ci = ci,
    alpha = alpha
  )
  class(out) <- "contentvalid_cvi"
  out
}

#' @export
print.contentvalid_cvi <- function(x, digits = 2, ...) {
  .validate_digits(digits)
  sl <- x$scale_level
  it <- x$item_level
  .print_header(x, "Content validity index (CVI)")
  # The raters are experts here, as in every expert-panel printout.
  cat("Items: ", sl$n_items, " | Experts per item: ", sep = "")
  if (length(unique(it$N)) == 1L) {
    cat(unique(it$N), "\n", sep = "")
  } else {
    cat(min(it$N), " to ", max(it$N), " (itemwise missingness)\n", sep = "")
  }
  cat("S-CVI/Ave: ", .fmt(sl$S_CVI_Ave, digits), " | S-CVI/UA: ",
      .fmt(sl$S_CVI_UA, digits), "\n", sep = "")
  .say("I-CVI = item-level content validity index; S-CVI/Ave = scale-level",
       "CVI, the mean I-CVI; S-CVI/UA = scale-level CVI, the share of items",
       "every expert rated relevant (Polit & Beck, 2006).")

  .section("Item-level results")
  tab <- data.frame(item = it$item, agree = paste0(it$A, "/", it$N),
                    `I-CVI` = .fmt(it$I_CVI, digits),
                    stringsAsFactors = FALSE, check.names = FALSE)
  has_ci <- !is.null(x$ci) && !identical(x$ci, "none") &&
    any(!is.na(it$I_CVI_low))
  if (has_ci) {
    tab[[.ci_label(x$alpha)]] <- .fmt_ci(it$I_CVI_low, it$I_CVI_high, digits)
  }
  tab$Pc <- .fmt_p(it$Pc)
  tab$kappa <- .fmt(it$kappa_mod, digits)
  # The table makes no decision, so it keeps the statistic it reports (#111).
  .print_table(tab, keep = c(.table_keep, "I-CVI"), more = "x$item_level")
  cat("\n")
  .say("Agree: experts rating the item relevant, out of those who rated it.",
       "Pc: the probability that this many experts would agree by chance.",
       "Kappa: the modified kappa of Polit et al. (2007), the I-CVI",
       "chance-corrected by Pc.")
  if (has_ci) {
    cat("\n")
    .say(.proportion_ci_note(x$ci, x$alpha, it$A, it$N))
  }
  .closing(c("Polit and Beck (2006) recommend reporting both S-CVI/Ave and S-CVI/UA.",
             "Interpretation should consider panel size, item purpose, and",
             "qualitative expert feedback; CVI statistics alone do not establish",
             "comprehensive content validity."),
           "See as.data.frame(x) for the item-level values.")
  invisible(x)
}

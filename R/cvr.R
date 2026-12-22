#' Lawshe's Content Validity Ratio (CVR)
#'
#' @description
#' Computes Lawshe's CVR and exact one-sided binomial inference following the
#' critical-value logic revisited by Ayre and Scally (2014). Input may be either
#' counts of experts marking each item essential or a judge-by-item 0/1 matrix.
#'
#' Lawshe (1975) published a table of critical values computed by a colleague,
#' Lowell Schipper, without saying how. Wilson et al. (2012) read the step
#' from .78 at nine experts to .75 at eight as an anomaly, and found that the
#' table matches a normal approximation at a two-tailed .05 level rather than
#' the one-tailed .05 it was labeled with. Ayre and Scally (2014) then derived
#' exact binomial values, which are the ones used here, and showed that the
#' step is not an anomaly: .78 is 8 of 9 and .75 is 7 of 8, the counts the
#' exact test also requires.
#'
#' @param essential Numeric/integer vector of essential counts, or a matrix/data
#'   frame with judges in rows, items in columns, coded `1 = essential` and
#'   `0 = not essential`. In a judge-by-item table every column is an item; a
#'   column whose name looks like a rater ID (such as `expert` or `rater_id`)
#'   stops the function, so remove it, or rename an item that has such a name.
#' @param N Panel size. Required for count-vector input. May be a scalar or a
#'   vector matching `essential`. Ignored for matrix input, where effective N is
#'   calculated itemwise.
#' @param alpha One-sided exact alpha level. Default `.05`.
#' @param na.rm Logical; for matrix input, permit itemwise missing ratings.
#' @param item_names Optional item names for count-vector input. By default
#'   the names of `essential` are used when every count has a distinct,
#'   non-blank name, and `Item1`, `Item2`, and so on otherwise.
#' @param posterior Add the posterior probability that more than half of
#'   experts would call each item essential, under two priors. Default
#'   `FALSE`. It is shown beside the exact test and decides nothing; see
#'   "Posterior probability" below.
#'
#' @return A data.frame containing item, `ne`, effective `N`, CVR, exact
#'   *p* value, critical essential count/CVR, and `pass`. With very few
#'   experts no count can reach `alpha` (4 of 4 gives *p* = .0625), so the
#'   critical count and CVR are `NA` and `pass` is `FALSE`; the printout says
#'   so. With `posterior = TRUE` it also holds `post_jeffreys` and
#'   `post_uniform`, the posterior probability that more than half of experts
#'   would call the item essential under the Jeffreys prior and under the
#'   uniform prior; both are `NA` where no expert rated the item.
#'   It prints as a formatted table in APA style; the values themselves are
#'   unrounded, and `as.data.frame()` returns the plain data frame.
#'
#' @section Posterior probability:
#' With `posterior = TRUE`, each item gets the probability that more than
#' half of experts would call it essential, given the ratings. This is the
#' model of Baghestani et al. (2019). Call `p` the proportion of experts who
#' would call the item essential. Before the ratings, `p` follows a beta
#' prior. After `ne` of `N` experts call the item essential, it follows
#' Beta(`ne + a`, `N - ne + a`), and the probability is
#' `1 - pbeta(.5, ne + a, N - ne + a)`. `N` counts the experts who rated the
#' item, as everywhere in `cvr()`.
#'
#' The paper uses two priors meant to carry no information about the item,
#' and both are reported. `post_jeffreys` uses the Jeffreys prior, Beta(0.5, 0.5),
#' and is the one printed. `post_uniform` uses the uniform prior, Beta(1, 1).
#' The printout says how far the probability moves from one prior to the
#' other. The move is largest for small panels: 3 of 3 gives .967 under the
#' Jeffreys prior and .938 under the uniform prior, so the prior alone moves
#' the item across .95.
#'
#' The probability decides nothing. The rule Baghestani et al. propose
#' passes an item when the probability is above .95. It is more lenient
#' than the exact test this package uses (Ayre & Scally, 2014). Under either
#' prior, the posterior probability that `p` is at most .5 is below the
#' exact *p* value for every count, so the rule is never stricter. For
#' panels of 5 to 40 experts, at alpha = .05, it needs one expert fewer than
#' the exact test at 16 panel sizes under the Jeffreys prior and at 14 under
#' the uniform prior. It also passes 4 of 4 under either prior, and 3 of 3
#' under the Jeffreys prior, where the exact test needs at least 5 experts.
#'
#' Their Table 1 has two errors, so the package computes every value and
#' copies none. The exact-binomial column is one expert too low at every
#' panel size: it gives the smallest `ne` with P(X > `ne`) at or below .05,
#' where the test needs P(X >= `ne`). At 5 experts it gives 4, but 4 of 5
#' has *p* = .1875. And at 28 experts the uniform-prior column gives 18,
#' where the rule gives 19: 18 of 28 leaves a probability of .068 that `p`
#' is at most .5. Every other value in their two Bayesian columns matches.
#' With the exact column corrected, their statement that the Bayesian
#' values are equal to or greater than the exact ones is reversed.
#'
#' @references
#' Ayre, C., & Scally, A. J. (2014). Critical values for Lawshe's content
#' validity ratio: Revisiting the original methods of calculation.
#' *Measurement and Evaluation in Counseling and Development, 47*(1), 79–86.
#' \doi{10.1177/0748175613513808}
#'
#' Baghestani, A. R., Ahmadi, F., Tanha, A., & Meshkat, M. (2019). Bayesian
#' critical values for Lawshe's content validity ratio. *Measurement and
#' Evaluation in Counseling and Development, 52*(1), 69–73.
#' \doi{10.1080/07481756.2017.1308227}
#'
#' Lawshe, C. H. (1975). A quantitative approach to content validity.
#' *Personnel Psychology, 28*(4), 563–575. \doi{10.1111/j.1744-6570.1975.tb01393.x}
#'
#' Wilson, F. R., Pan, W., & Schumsky, D. A. (2012). Recalculation of the
#' critical values for Lawshe's content validity ratio. *Measurement and
#' Evaluation in Counseling and Development, 45*(3), 197–210.
#' \doi{10.1177/0748175612440286}
#'
#' @examples
#' cvr(essential = c(8, 10, 5), N = 12)
#'
#' # The posterior probability beside the exact test, for comparison.
#' cvr(essential = c(3, 4, 9), N = c(3, 4, 10), posterior = TRUE)
#' @export
cvr <- function(essential, N = NULL, alpha = 0.05, na.rm = FALSE,
                item_names = NULL, posterior = FALSE) {
  .validate_flag(na.rm, "na.rm")
  .validate_flag(posterior, "posterior")
  if (!is.numeric(alpha) || length(alpha) != 1L || !is.finite(alpha) || alpha <= 0 || alpha >= 1) {
    stop("`alpha` must be one finite number between 0 and 1.", call. = FALSE)
  }

  # Named as the user named it: `data` when expert_validity() calls this.
  arg <- .argument("essential")
  if (is.matrix(essential) || is.data.frame(essential)) {
    .check_no_id_column(essential, arg)
    X <- as.matrix(essential)
    recode <- "Code essential as 1 and every other answer as 0."
    if (!is.numeric(X) && !is.logical(X)) {
      which_cols <- .text_columns_phrase(essential)
      stop(sprintf("`%s` must contain numeric or logical 0/1 values%s. %s",
                   arg, .but_columns(which_cols), recode), call. = FALSE)
    }
    bad <- !is.na(X) & !(X %in% c(0, 1))
    if (any(bad)) {
      cols <- which(colSums(bad) > 0L)
      stop(sprintf("`%s` must contain only 0/1 values, but %s %s %s other values (%s). %s",
                   arg, if (length(cols) > 1L) "columns" else "column",
                   .list_some(.column_labels(X, cols)),
                   if (length(cols) > 1L) "hold" else "holds",
                   .list_some(sort(unique(X[bad]))), recode), call. = FALSE)
    }
    if (!isTRUE(na.rm) && anyNA(X)) {
      stop("Missing ratings found. Use `na.rm = TRUE` for itemwise deletion.", call. = FALSE)
    }
    if (nrow(X) < 1L || ncol(X) < 1L) {
      stop(sprintf("`%s` must contain at least one %s and one item.", arg,
                   .rater_noun()), call. = FALSE)
    }
    item_names <- colnames(X)
    if (is.null(item_names)) item_names <- paste0("Item", seq_len(ncol(X)))
    N <- if (isTRUE(na.rm)) colSums(!is.na(X)) else rep.int(nrow(X), ncol(X))
    essential <- colSums(X, na.rm = isTRUE(na.rm))
  } else {
    # A named vector of counts names its own items, when the names can serve:
    # complete, non-blank and unique. Otherwise the items are numbered.
    count_names <- names(essential)
    if (is.null(item_names) && !is.null(count_names) && !anyNA(count_names) &&
        all(nzchar(trimws(count_names))) && !anyDuplicated(count_names)) {
      item_names <- count_names
    }
    essential <- as.numeric(essential)
    if (length(essential) < 1L || any(!is.finite(essential))) {
      stop(sprintf("`%s` must contain finite counts.", arg), call. = FALSE)
    }
    if (is.null(N)) stop("`N` is required for count-vector input.", call. = FALSE)
    if (length(N) == 1L) N <- rep(N, length(essential))
    if (length(N) != length(essential)) {
      stop(sprintf("`N` must be scalar or have the same length as `%s`.", arg),
           call. = FALSE)
    }
    N <- as.numeric(N)
    if (is.null(item_names)) item_names <- paste0("Item", seq_along(essential))
    if (length(item_names) != length(essential)) {
      stop("`item_names` must match the number of items.", call. = FALSE)
    }
  }
  if (anyNA(item_names) || any(!nzchar(trimws(as.character(item_names)))) || anyDuplicated(as.character(item_names))) {
    stop("Item names must be unique, non-missing, and non-empty.", call. = FALSE)
  }

  if (any(N < 0 | !is.finite(N)) || any(essential < 0) || any(essential > N) ||
      any(abs(N - round(N)) > .Machine$double.eps^0.5) ||
      any(abs(essential - round(essential)) > .Machine$double.eps^0.5)) {
    stop(sprintf(paste0("Essential counts and panel sizes must be valid ",
                        "nonnegative integers with `%s <= N`."), arg),
         call. = FALSE)
  }
  N <- as.integer(N)
  essential <- as.integer(essential)

  critical_ne <- vapply(N, function(n) {
    if (n < 1L) return(NA_integer_)
    candidates <- 0:n
    tails <- stats::pbinom(candidates - 1L, size = n, prob = 0.5,
                           lower.tail = FALSE)
    ok <- which(tails <= alpha)
    if (length(ok) == 0L) NA_integer_ else candidates[min(ok)]
  }, integer(1))

  p_value <- vapply(seq_along(N), function(i) {
    if (N[i] < 1L) return(NA_real_)
    stats::pbinom(essential[i] - 1L, size = N[i], prob = 0.5,
                  lower.tail = FALSE)
  }, numeric(1))

  cvr_vals <- ifelse(N > 0, (essential - N / 2) / (N / 2), NA_real_)
  critical_cvr <- ifelse(
    N > 0 & critical_ne <= N,
    (critical_ne - N / 2) / (N / 2),
    NA_real_
  )
  pass <- !is.na(critical_ne) & N > 0 & essential >= critical_ne

  out <- data.frame(
    item = as.character(item_names),
    ne = essential,
    N = N,
    cvr = cvr_vals,
    p_value = p_value,
    critical_ne = critical_ne,
    critical_cvr = critical_cvr,
    pass = pass,
    row.names = NULL,
    stringsAsFactors = FALSE
  )
  # Added after every column the option leaves alone, so a result made
  # without it is exactly what it was before the option existed.
  if (isTRUE(posterior)) {
    post <- .posterior_columns(essential, N)
    out$post_jeffreys <- post$post_jeffreys
    out$post_uniform <- post$post_uniform
  }
  .tag_component(out, "contentvalid_cvr", alpha = alpha)
}

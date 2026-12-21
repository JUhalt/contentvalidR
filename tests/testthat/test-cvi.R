test_that("CVI modified kappa uses exact chance agreement", {
  M <- matrix(
    c(
      1, 1, 1, 1,
      1, 1, 1, 0,
      1, 1, 0, 0
    ),
    nrow = 4,
    dimnames = list(NULL, c("Perfect", "ThreeOfFour", "Half"))
  )

  out <- cvi(M)
  il <- out$item_level

  expect_equal(il$A, c(4L, 3L, 2L))
  expect_equal(il$N, c(4L, 4L, 4L))
  expect_equal(il$I_CVI, c(1, 0.75, 0.5))
  expect_equal(il$Pc, c(0.0625, 0.25, 0.375))
  expect_equal(il$kappa_mod, c(1, 2/3, 0.2), tolerance = 1e-12)
  expect_equal(out$scale_level$S_CVI_Ave, 0.75)
  expect_equal(out$scale_level$S_CVI_UA, 1/3)
})

test_that("CVI missing-data policy is explicit and itemwise", {
  M <- matrix(c(1, 1, NA, 1, 0, 1), nrow = 3,
              dimnames = list(NULL, c("I1", "I2")))

  expect_error(cvi(M), "Missing ratings")

  out <- cvi(M, na.rm = TRUE)
  expect_equal(out$item_level$N, c(2L, 3L))
  expect_equal(out$item_level$A, c(2L, 2L))
  expect_equal(out$item_level$I_CVI, c(1, 2/3))
})

test_that("CVI rejects invalid coding", {
  expect_error(cvi(matrix(c(0, 1, 2, 1), nrow = 2)), "only 0/1")
  expect_error(cvi(matrix(character(), nrow = 0, ncol = 0)), "at least one judge")
})

test_that("CVI print method explains scope", {
  M <- matrix(c(1, 1, 1, 0), nrow = 2)
  out <- cvi(M)
  expect_s3_class(out, "contentvalid_cvi")
  expect_output(print(out), "chance-corrected")
  # The sentence wraps to the console, so match across line breaks.
  expect_output(print(out), "do not establish\\s+comprehensive\\s+content\\s+validity")
})

test_that("modified kappa is exactly 0 where chance agreement equals the I-CVI (#113)", {
  # 1 of 4: 1/4 against 4/16. 1 of 2: 1/2 against 2/4. Exact, on every R.
  one_of <- function(n) {
    cvi(matrix(c(1, rep(0, n - 1)), ncol = 1,
               dimnames = list(NULL, "Item1")))$item_level$kappa_mod
  }
  expect_identical(one_of(4), 0)
  expect_identical(one_of(2), 0)
  expect_lt(one_of(3), 0)
  expect_gt(one_of(5), 0)
})

test_that("chance agreement matches the binomial probability at every panel size", {
  for (n in c(1:12, 49:52, 1100)) {
    a <- 0:n
    expect_equal(contentvalidR:::.chance_agreement(a, rep(n, n + 1)),
                 stats::dbinom(a, n, 0.5), tolerance = 1e-12)
  }
  expect_identical(contentvalidR:::.chance_agreement(c(0, 1), c(0, 2)),
                   c(NA, 0.5))
})

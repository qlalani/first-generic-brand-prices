# Checks the code and results. Run after run_all.R:
#   Rscript tests/test_results.R
for (f in sort(list.files("R", "\\.R$", full.names = TRUE))) source(f)
library(testthat)

panel <- read_brand_panel()

test_that("panel has valid prices, one row per cell and no national totals", {
  expect_false("XX" %in% panel$state)
  expect_true(all(panel$units > 0 & panel$amount_paid > 0 & panel$prescriptions > 0))
  expect_equal(anyDuplicated(panel[c("ndc", "state", "program", "year", "quarter")]), 0)
  expect_equal(n_distinct(panel$period), 8)
  expect_equal(n_distinct(panel$ingredient[panel$treated == 1]), 18)
  expect_true(all(nchar(panel$ndc) == 11))
})

test_that("every treated brand has a first-generic sale date, and no other brand does", {
  expect_equal(is.na(panel$first_sale), panel$treated == 0)
})

test_that("rebuilt original models stay close to the paper", {
  paper <- c(3.997, -0.823, -0.651, -0.650, -0.903)
  rebuilt <- read_csv(file.path(tab_dir, "original_models.csv"), show_col_types = FALSE)
  expect_true(all(abs(rebuilt$estimate - paper) < 0.06))
  expect_true(all(rebuilt$p_value[-1] > 0.05))
})

test_that("corrected results match the README", {
  z <- tidy_effect(fit_corrected_models(panel))
  z <- z[match(c("main", "main_weighted", "state_drug", "on_sale_2022", "on_sale_weighted"),
               z$model), ]
  expect_equal(round(z$estimate, 3), c(-0.051, -0.051, -0.003, -0.106, -0.131))
  expect_equal(round(z$p_value, 3), c(0.221, 0.130, 0.943, 0.206, 0.047))
})

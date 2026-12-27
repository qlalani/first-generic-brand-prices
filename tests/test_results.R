# Checks the code and results. Run after run_all.R:
#   Rscript tests/test_results.R
for (f in sort(list.files("R", "\\.R$", full.names = TRUE))) source(f)
library(testthat)

panel <- read_brand_panel()

test_that("each FDA code layout converts to 11 digits", {
  expect_equal(to_ndc11(c("0002-0152-01", "12345-678-90", "12345-6789-1")),
               c("00002015201", "12345067890", "12345678901"))
  expect_true(all(is.na(to_ndc11(c(NA, "123-45-6", "1234-567-89")))))
})

test_that("treated ingredients match regardless of case or leading zeros", {
  xwalk <- tibble(ndc = "1", appl_no = "090384", launch_date = "20220525", brand_name = "x",
                  ingredient = "Pemetrexed Disodium", form = "x", route = "INTRAVENOUS",
                  category = c("ANDA", "NDA"))
  m <- first_generic_markets(xwalk, tibble(Appl_No = "90384"))
  expect_equal(nrow(m), 1)
  expect_equal(m$ingredient, "pemetrexed disodium")
})

test_that("panel has valid prices, one row per cell and no national totals", {
  expect_false("XX" %in% panel$state)
  expect_true(all(panel$units > 0 & panel$paid > 0 & panel$rx > 0))
  expect_equal(anyDuplicated(panel[c("ndc", "state", "type", "year", "quarter")]), 0)
  expect_equal(n_distinct(panel$period), 8)
  expect_equal(n_distinct(panel$ingredient[panel$treated == 1]), 18)
  expect_true(all(nchar(panel$ndc) == 11))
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

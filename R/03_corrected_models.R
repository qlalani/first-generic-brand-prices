# 03_corrected_models.R: the same question with the problems fixed.
#   - every brand with a matching ingredient and route is treated
#   - brands are compared with other brands, not with generics
#   - each drug package is compared with itself (package effects)
#   - each quarter of 2022 and 2023 has its own effect
#   - standard errors are clustered by ingredient, the level where a generic enters

fit_corrected_models <- function(d) {
  # Leave out brands whose first generic was approved in 2022 but not on sale by year end.
  on_sale <- filter(d, treated == 0 | (!is.na(first_sale) & first_sale <= as.Date("2022-12-31")))
  fit <- function(f, data = d, ...) feols(f, data, cluster = ~ingredient, notes = FALSE, ...)
  list(brands_only      = fit(log_price ~ treated * post | route + quarter),
       main             = fit(log_price ~ treated:post | ndc + period),
       main_weighted    = fit(log_price ~ treated:post | ndc + period, weights = ~prescriptions),
       state_drug       = fit(log_price ~ treated:post | ndc^state^program + period),
       on_sale_2022     = fit(log_price ~ treated:post | ndc + period, on_sale),
       on_sale_weighted = fit(log_price ~ treated:post | ndc + period, on_sale, weights = ~prescriptions))
}

# Quarter-by-quarter gap, measured from the first quarter of 2022.
fit_by_quarter <- function(d) {
  feols(log_price ~ i(period, treated, ref = 20221) | ndc + period, d,
        cluster = ~ingredient, notes = FALSE)
}

# One row per model: the effect of a first generic on log price per unit.
tidy_effect <- function(models) {
  bind_rows(lapply(names(models), function(n) {
    z <- coeftable(models[[n]])
    row <- if (n == "simple") "treated" else grep("treated:post", rownames(z), value = TRUE)
    tibble(model = n, estimate = z[row, 1], std_error = z[row, 2], p_value = z[row, 4],
           rows = nobs(models[[n]]))
  }))
}

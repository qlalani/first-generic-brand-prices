# 04_original_models.R: the five models in the 2024 paper, with its original treatment flag.

# KEPT AS SUBMITTED, INCLUDING ITS ERROR. The paper compared two lists of different lengths
# row by row, so a brand was flagged only when the lists happened to line up. Models in
# 05_corrected_models.R use 02_treatment.R instead.
flag_original <- function(medicaid, crosswalk, first_generics) {
  d <- medicaid |>
    inner_join(crosswalk, by = "ndc", relationship = "many-to-many") |>
    arrange(ndc) |>
    left_join(select(first_generics, appl_no = Appl_No), by = "appl_no",
              relationship = "many-to-many") |>
    arrange(appl_no)
  lined_up <- rep_len(first_generics$Appl_No, nrow(d)) == d$appl_no
  names_found <- unique(d$ingredient[which(lined_up)])
  mutate(d, treated = as.integer(category == "NDA" & ingredient %in% names_found))
}

fit_original_models <- function(d) {
  d <- d |>
    filter(state != "XX", units > 0, paid > 0) |>
    mutate(log_price = log(paid / units), post = as.integer(year == 2023))
  fit <- function(f, ...) feols(f, d, cluster = ~ndc, notes = FALSE, ...)
  list(simple           = fit(log_price ~ treated),
       did              = fit(log_price ~ treated * post),
       did_route        = fit(log_price ~ treated * post | route),
       did_route_qtr    = fit(log_price ~ treated * post | route + quarter),
       did_weighted     = fit(log_price ~ treated * post | route + quarter, weights = ~rx))
}

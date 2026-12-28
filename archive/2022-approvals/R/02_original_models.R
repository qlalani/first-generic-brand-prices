# 02_original_models.R: the five models in the 2024 paper, with its original treatment flag.

# KEPT AS SUBMITTED, INCLUDING ITS ERROR. The paper compared two lists of different lengths
# row by row, so a brand was flagged only when the lists happened to line up. The corrected
# models in 03_corrected_models.R do not use this flag.

# The error depends on the order and number of raw rows, including national totals ("XX"),
# so this step reads Medicaid's files directly instead of the cleaned dataset.
read_medicaid_raw <- function(year) {
  read_csv(file.path(panel_dir, sprintf("data/raw/sdud_%d.csv", year)), progress = FALSE,
           name_repair = \(x) str_replace_all(str_to_lower(x), " ", "_"),
           col_select = c(state, ndc, year, quarter, suppression_used, units_reimbursed,
                          number_of_prescriptions, total_amount_reimbursed),
           col_types = cols(year = "i", quarter = "i", units_reimbursed = "d",
                            number_of_prescriptions = "d", total_amount_reimbursed = "d",
                            .default = "c")) |>
    filter(str_to_lower(suppression_used) == "false") |>
    select(state, ndc, year, quarter, units = units_reimbursed,
           prescriptions = number_of_prescriptions, amount_paid = total_amount_reimbursed)
}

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
    filter(state != "XX", units > 0, amount_paid > 0) |>
    mutate(log_price = log(amount_paid / units), post = as.integer(year == 2023))
  fit <- function(f, ...) feols(f, d, cluster = ~ndc, notes = FALSE, ...)
  list(simple           = fit(log_price ~ treated),
       did              = fit(log_price ~ treated * post),
       did_route        = fit(log_price ~ treated * post | route),
       did_route_qtr    = fit(log_price ~ treated * post | route + quarter),
       did_weighted     = fit(log_price ~ treated * post | route + quarter, weights = ~prescriptions))
}

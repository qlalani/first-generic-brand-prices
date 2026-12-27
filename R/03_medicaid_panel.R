# 03_medicaid_panel.R: Medicaid drug payments by state, drug package and quarter.

read_medicaid <- function(year) {
  read_csv(raw_file(sprintf("sdud_%d.csv", year)), progress = FALSE,
           name_repair = \(x) str_replace_all(str_to_lower(x), " ", "_"),
           col_select = c(utilization_type, state, ndc, year, quarter, suppression_used,
                          units_reimbursed, number_of_prescriptions, total_amount_reimbursed),
           col_types = cols(suppression_used = col_character(), year = col_integer(),
                            quarter = col_integer(), units_reimbursed = col_double(),
                            number_of_prescriptions = col_double(),
                            total_amount_reimbursed = col_double(),
                            .default = col_character())) |>
    # Medicaid hides counts under 11 prescriptions. State "XX" repeats national totals.
    filter(str_to_lower(suppression_used) == "false") |>
    select(type = utilization_type, state, ndc, year, quarter, units = units_reimbursed,
           rx = number_of_prescriptions, paid = total_amount_reimbursed)
}

# Brand drugs only, one row per package, state, program type and quarter.
build_brand_panel <- function(medicaid, crosswalk, markets) {
  drugs <- crosswalk |>
    distinct(ndc, .keep_all = TRUE) |>
    filter(category == "NDA") |>
    mutate(ingredient = str_to_lower(str_trim(ingredient))) |>
    select(ndc, brand_name, ingredient, route)

  medicaid |>
    filter(state != "XX", units > 0, paid > 0, rx > 0) |>
    inner_join(drugs, by = "ndc") |>
    left_join(mutate(markets, treated = 1L), by = c("ingredient", "route")) |>
    mutate(treated = coalesce(treated, 0L)) |>
    arrange(ndc, state, type, year, quarter) |>
    write_csv(file.path(proc_dir, "brand_panel.csv.gz"), na = "")
}

read_brand_panel <- function() {
  read_csv(file.path(proc_dir, "brand_panel.csv.gz"), progress = FALSE,
           col_types = cols(year = "i", quarter = "i", units = "d", rx = "d", paid = "d",
                            treated = "i", .default = "c")) |>
    mutate(log_price = log(paid / units), post = as.integer(year == 2023),
           period = year * 10L + quarter)
}

# 02_treatment.R: which ingredients got a first generic approved in 2022?

# One row per ingredient and route, with the date its first generic went on sale.
# FDA approval and sale are different events: some 2022 approvals launched in 2023 or later.
first_generic_markets <- function(crosswalk, first_generics) {
  crosswalk |>
    filter(category == "ANDA", appl_id(appl_no) %in% appl_id(first_generics$Appl_No)) |>
    mutate(ingredient = str_to_lower(str_trim(ingredient))) |>
    group_by(ingredient, route) |>
    summarise(first_sale = if (all(is.na(launch_date))) NA_character_ else
                min(launch_date, na.rm = TRUE), .groups = "drop")
}

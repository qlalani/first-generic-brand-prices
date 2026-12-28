# 01_brand_panel.R: take the brand drugs from the dataset and mark the treated ones.

# Treated = the brand's ingredient and route had a first generic approved in 2022.
build_brand_panel <- function() {
  read_table <- function(name) {
    nanoparquet::read_parquet(file.path(panel_dir, "data/published", paste0(name, ".parquet")))
  }
  payments <- bind_rows(lapply(c("medicaid_payments_2022", "medicaid_payments_2023"), read_table))
  brands   <- read_table("drugs") |>
    filter(drug_type == "brand") |>
    select(ndc, brand_name, ingredient, route)
  markets  <- read_table("first_generic_markets") |>
    transmute(ingredient, route, treated = 1L, first_sale = first_sale_date)

  payments |>
    filter(units > 0, amount_paid > 0, prescriptions > 0) |>
    inner_join(brands, by = "ndc") |>
    left_join(markets, by = c("ingredient", "route")) |>
    mutate(treated = coalesce(treated, 0L)) |>
    arrange(ndc, state, program, year, quarter) |>
    write_csv("data/brand_panel.csv.gz", na = "")
}

read_brand_panel <- function() {
  read_csv("data/brand_panel.csv.gz", progress = FALSE,
           col_types = cols(year = "i", quarter = "i", units = "d", prescriptions = "d",
                            amount_paid = "d", treated = "i", first_sale = "D",
                            .default = "c")) |>
    mutate(log_price = log(amount_paid / units), post = as.integer(year == 2023),
           period = year * 10L + quarter)
}

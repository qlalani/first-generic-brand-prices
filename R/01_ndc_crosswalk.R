# 01_ndc_crosswalk.R: link each FDA drug package to its application, ingredient and route.

# The FDA writes drug codes as 10 digits in three parts (4-4-2, 5-3-2 or 5-4-1).
# Medicaid uses 11 digits (5-4-2) with no dashes. Pad whichever part is short.
to_ndc11 <- function(code) {
  p <- str_match(code, "^(\\d{4,5})-(\\d{3,4})-(\\d{1,2})$")
  digits <- nchar(p[, 2]) + nchar(p[, 3]) + nchar(p[, 4])
  out <- paste0(str_pad(p[, 2], 5, pad = "0"), str_pad(p[, 3], 4, pad = "0"),
                str_pad(p[, 4], 2, pad = "0"))
  ifelse(is.na(digits) | digits != 10, NA_character_, out)
}

build_crosswalk <- function() {
  package <- read_text(raw_file("package.csv")) |>
    select(PRODUCTID, NDCPACKAGECODE, launch_date = STARTMARKETINGDATE)
  product <- read_text(raw_file("product.csv")) |>
    select(PRODUCTID, brand_name = PROPRIETARYNAME, ingredient = NONPROPRIETARYNAME,
           form = DOSAGEFORMNAME, route = ROUTENAME, category = MARKETINGCATEGORYNAME,
           APPLICATIONNUMBER)

  # NDA = brand application. ANDA = generic application.
  full_join(package, product, by = "PRODUCTID", relationship = "many-to-many") |>
    filter(category %in% c("ANDA", "NDA", "NDA AUTHORIZED GENERIC")) |>
    mutate(ndc = to_ndc11(NDCPACKAGECODE),
           appl_no = str_remove(APPLICATIONNUMBER, "^(NDA|ANDA|BN)")) |>
    filter(!is.na(ndc)) |>
    select(ndc, appl_no, launch_date, brand_name, ingredient, form, route, category) |>
    arrange(ndc, appl_no, brand_name) |>
    write_csv(file.path(proc_dir, "ndc_crosswalk.csv.gz"), na = "")
}

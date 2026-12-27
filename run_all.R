# Rebuild the results from the project folder:
#   Rscript run_all.R              corrected models, from the data included here (under a minute)
#   Rscript run_all.R --panel      first refresh the data from the medicaid-drug-price-panel project
#   Rscript run_all.R --original   also rerun the 2024 models (needs that project's raw files)

for (f in sort(list.files("R", "\\.R$", full.names = TRUE))) source(f)
args <- commandArgs(trailingOnly = TRUE)

if ("--panel" %in% args) build_brand_panel()
panel <- read_brand_panel()

corrected <- tidy_effect(fit_corrected_models(panel))
by_quarter <- fit_by_quarter(panel)
write_csv(corrected, file.path(tab_dir, "corrected_models.csv"))
write_csv(as_tibble(coeftable(by_quarter), rownames = "term"),
          file.path(tab_dir, "price_gap_by_quarter.csv"))
make_figure(by_quarter)

if ("--original" %in% args) {
  # The paper was written in May 2024, most likely with 2023 data through June.
  medicaid <- bind_rows(lapply(2022:2023, read_medicaid_raw)) |>
    filter(year == 2022 | quarter <= 2)
  flagged <- flag_original(medicaid, read_text("original/ndc_crosswalk.csv.gz"),
                           read_text("original/first_generics_2022.csv"))
  write_csv(tidy_effect(fit_original_models(flagged)), file.path(tab_dir, "original_models.csv"))

  # Share of rows flagged, by the original code and by a proper match on ingredient.
  should_be <- flagged$category == "NDA" &
    str_to_lower(str_trim(flagged$ingredient)) %in% unique(panel$ingredient[panel$treated == 1])
  write_csv(tibble(flag = c("original", "corrected"),
                   share_of_rows = c(mean(flagged$treated), mean(should_be))),
            file.path(tab_dir, "treated_share.csv"))
}

print(read_csv(file.path(tab_dir, "original_models.csv"), show_col_types = FALSE))
print(corrected)

# Rebuild the results from the project folder:
#   Rscript run_all.R          corrected models from the included brand panel (under a minute)
#   Rscript run_all.R --raw    everything, from the 1 GB of raw downloads (see data/README.md)

for (f in sort(list.files("R", "\\.R$", full.names = TRUE))) source(f)
args <- commandArgs(trailingOnly = TRUE)

if ("--raw" %in% args) {
  build_crosswalk()
  crosswalk <- read_crosswalk()
  generics  <- read_first_generics()
  medicaid  <- bind_rows(lapply(2022:2023, read_medicaid))
  markets   <- first_generic_markets(crosswalk, generics)
  write_csv(markets, file.path(proc_dir, "first_generic_markets.csv"), na = "")
  build_brand_panel(medicaid, crosswalk, markets)

  # The paper was written in May 2024, most likely with 2023 data through June.
  flagged <- flag_original(filter(medicaid, year == 2022 | quarter <= 2), crosswalk, generics)
  original <- tidy_effect(fit_original_models(flagged))
  write_csv(original, file.path(tab_dir, "original_models.csv"))
  right <- str_to_lower(str_trim(flagged$ingredient)) %in% markets$ingredient &
    flagged$category == "NDA"
  write_csv(tibble(flag = c("original", "corrected"),
                   share_of_rows = c(mean(flagged$treated), mean(right))),
            file.path(tab_dir, "treated_share.csv"))
  rm(flagged, medicaid); invisible(gc())
}

panel <- read_brand_panel()
corrected <- tidy_effect(fit_corrected_models(panel))
by_quarter <- fit_by_quarter(panel)
write_csv(corrected, file.path(tab_dir, "corrected_models.csv"))
write_csv(as_tibble(coeftable(by_quarter), rownames = "term"),
          file.path(tab_dir, "price_gap_by_quarter.csv"))
make_figure(by_quarter)

print(read_csv(file.path(tab_dir, "original_models.csv"), show_col_types = FALSE))
print(corrected)

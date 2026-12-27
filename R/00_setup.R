# 00_setup.R: packages and folders used by every step.

suppressPackageStartupMessages({
  library(dplyr)
  library(readr)
  library(stringr)
  library(fixest)
})

# The dataset is its own project: github.com/qlalani/medicaid-drug-price-panel
panel_dir <- Sys.getenv("DRUG_PANEL_DIR", "../medicaid-drug-price-panel")
tab_dir   <- "outputs/tables"
fig_dir   <- "outputs/figures"
for (d in c(tab_dir, fig_dir)) dir.create(d, recursive = TRUE, showWarnings = FALSE)

# Read everything as text so drug codes keep their leading zeros.
read_text <- function(path) read_csv(path, col_types = cols(.default = col_character()),
                                     progress = FALSE)

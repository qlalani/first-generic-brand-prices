# 00_setup.R: packages, folders and small helpers used by every step.

suppressPackageStartupMessages({
  library(dplyr)
  library(readr)
  library(stringr)
  library(fixest)
})

raw_dir  <- Sys.getenv("DRUG_RAW_DIR", "data/raw")
proc_dir <- "data/processed"
tab_dir  <- "outputs/tables"
fig_dir  <- "outputs/figures"
for (d in c(proc_dir, tab_dir, fig_dir)) dir.create(d, recursive = TRUE, showWarnings = FALSE)

raw_file <- function(name) {
  f <- file.path(raw_dir, name)
  if (!file.exists(f)) stop("Missing ", f, ". See data/README.md.")
  f
}

# Read everything as text so drug codes keep their leading zeros.
read_text <- function(path) read_csv(path, col_types = cols(.default = col_character()),
                                     progress = FALSE)

read_first_generics <- function() read_text("data/first_generics_2022.csv")
read_crosswalk      <- function() read_text(file.path(proc_dir, "ndc_crosswalk.csv.gz"))

# "090384" and "90384" are the same FDA application.
appl_id <- function(x) as.integer(str_remove_all(x, "\\D"))

# Quick tests on the data in data/ and the saved tables. Run from the repo folder: Rscript tests/test_study.R
source("R/functions.R")
check <- function(what, ok) {
  if (!isTRUE(ok)) stop("FAILED: ", what, call. = FALSE)
  cat("ok  ", what, "\n")
}
near <- function(a, b, by = 5e-7) all(abs(a - b) < by)
treated <- treated_list
comparison <- fread("data/comparison.csv", colClasses = c(brand_ndc9 = "character"))
entries <- fread("outputs/tables/entries.csv")
entry <- function(market) treated[market_id == market, entry_quarter]
result <- function(market) entries[market_id == market, result]
in_study <- function(word) any(grepl(word, c(treated$market_id, comparison$market_id)))

# ---- Row counts
check("157 treated markets", nrow(treated) == 157 && uniqueN(treated$market_id) == 157)
check("10,178 comparison rows from 317 markets", nrow(comparison) == 10178 && uniqueN(comparison$market_id) == 317)
check("lists.parquet holds the same main list", nrow(get_list("base")) == 10178 + length(unlist(strsplit(treated$brand_ndc9, ";"))))
check("one row per package and quarter", !anyDuplicated(prices[, .(ndc9, q)]))
check("no brand is treated and a comparison in the same stack",
      !nrow(fintersect(get_list("base")[treated == 1, .(stack, ndc9)], get_list("base")[treated == 0, .(stack, ndc9)])))

# ---- Known cases from section 10 of the plan
check("Banzel: suspension 2020Q4, tablet 2021Q2",
      entry("RUFINAMIDE|SUSPENSION|ORAL") == "2020Q4" && entry("RUFINAMIDE|TABLET|ORAL") == "2021Q2")
check("Tazarotene cream: 2017Q2, 0.1% only", entry("TAZAROTENE|CREAM|TOPICAL") == "2017Q2" &&
        treated[market_id == "TAZAROTENE|CREAM|TOPICAL", brand_ndc9] == "000239156;000239236")
check("Tazarotene gel dropped for size; no other form in the study",
      grepl("1,000", result("TAZAROTENE|GEL|TOPICAL")) && !any(grepl("TAZAROTENE", comparison$market_id)) && sum(grepl("TAZAROTENE", treated$market_id)) == 1)
check("Myrbetriq: never treated, last used as a comparison in 2020Q1",
      !any(grepl("MIRABEGRON", treated$market_id)) && max(comparison[grepl("MIRABEGRON", market_id), entry_quarter]) == "2020Q1")
check("Alimta: 2022Q2, competitor flagged",
      treated[ingredient_no_salt == "PEMETREXED", entry_quarter == "2022Q2" && flag_brand_competitor == 1])
check("Firvanq, atropine and Bloxiverz: not in the study", !in_study("VANCOMYCIN") && !in_study("ATROPINE") && !in_study("NEOSTIGMINE"))
check("Velcade: an earlier version was already sold", grepl("already sold", result("BORTEZOMIB|INJECTABLE|INTRAVENOUS, SUBCUTANEOUS")))
check("Samsca: 2020Q2, too few generic prescriptions; Jynarque not in the study",
      entries[grepl("TOLVAPTAN", market_id), .N == 1 && entry_quarter == "2020Q2" && grepl("under 50", result)] && !in_study("TOLVAPTAN"))

# ---- Weights
panel <- make_panel(get_list("base"))
w <- unique(panel[, .(stack, treated, market_id, ndc9, w)])
check("each treated market has weight 1", near(w[treated == 1, sum(w), by = market_id]$V1, 1))
check("in every stack both sides have the same total weight",
      near(dcast(w[, .(w = sum(w)), by = .(stack, treated)], stack ~ treated, value.var = "w")[, `0` - `1`], 0))
check("comparison markets in a stack share equal weight",
      near(w[treated == 0, .(w = sum(w)), by = .(stack, market_id)][, max(w) - min(w), by = stack]$V1, 0))

# ---- The main result, to 6 decimals, from two builds that were made separately
m <- fit_event_study(panel[bad_units == FALSE])
effect <- average_effect(m)
check("main result is -0.079852, standard error 0.014480", near(effect$log_points, -0.079852) && near(effect$se, 0.014480))
check("236,532 rows, 407 ingredients", nrow(m$used) == 236532 && m$df == 406)
check("the brands were on a different path before entry (p < 0.05)", test_before(m)["p"] < .05)
check("saved table agrees", near(fread("outputs/tables/main_result.csv")$log_points[1], effect$log_points))
state <- fread("outputs/tables/state_check.csv")
check("saved state check is -16.5%, 4,595,920 rows", round(state$percent, 1) == -16.5 && state$rows == 4595920)

# ---- Shares and index
shares <- fread("outputs/tables/prescription_shares.csv")
index <- fread("outputs/tables/payment_index.csv")
check("brand share is 100% before entry and under 10% three years later", shares[quarter == -1, brand_share] == 1 && shares[quarter == 12, brand_share] < .1)
check("both indexes are 100 at quarter -1", near(unlist(index[quarter == -1, .(combined, brand_alone)]), 100))
cat("All tests passed.\n")

# The checks from the plan. Each one refits the main model with one thing changed. None can replace the main result.
source("R/functions.R")
base <- make_panel(get_list("base"))
good <- base[bad_units == FALSE]
refit <- function(l) fit_event_study(make_panel(l)[bad_units == FALSE])
rows <- list()
add <- function(m, check, what, added = "", ...) rows[[length(rows) + 1]] <<- summarise_fit(m, check, what, ...)[, added_later := added]
main <- fit_event_study(good)

# 1. Sun and Abraham: one effect for each entry quarter, averaged with the treated weights
sa <- feols(log_price ~ sunab(cohort, q, ref.p = -1) | ndc9^stack + q^stack, good[, cohort := ifelse(treated == 1, stack, 10000L)],
            weights = ~w, cluster = ~base_ingredient, notes = FALSE)
b <- sa$coefficients
of <- data.table(event = as.integer(sub("^q::(-?\\d+):cohort.*", "\\1", names(b))), stack = as.integer(sub(".*cohort::", "", names(b))))
used <- good[obs(sa)]
size <- used[treated == 1, .(s = sum(w)), by = .(event, stack)][of, on = .(event, stack)]$s
by_event <- sapply(setdiff(-12:12, -1), function(k) ifelse(of$event == k, size, 0) / sum(size[of$event == k]))
add(list(b = setNames(drop(t(by_event) %*% b), setdiff(-12:12, -1)), V = t(by_event) %*% vcov(summary(sa, agg = FALSE)) %*% by_event,
         used = used, df = main$df), "1", "Sun and Abraham estimator")

# 3 to 5
seen <- good[event >= 1, .(n = uniqueN(event)), by = .(stack, market_id)][n == 12]
keep <- get_list("base")[seen[, .(stack, market_id)], on = .(stack, market_id), nomatch = NULL]
add(refit(keep), "3", "Only markets seen in all 12 quarters after entry")
add(fit_event_study(good[q <= 2023 * 4 + 3]), "4", "Stop at the end of 2023, before the rebate cap ended")
add(main, "5", "Reference is quarters -8 to -5", ref = -8:-5)

# 6. Groups of markets left out. Leaving out one ingredient at a time is in 3_leave_one_out.R.
injected <- "INJECT|INTRAVEN|SUBCUT|INTRAMUS|INTRATHEC|INTRA-ART|INTRAVITREAL|INTRADERMAL|EPIDURAL|INFILTRATION|INTRACAVERN|INTRAVESICAL"
add(refit(get_list("base")[!grepl(injected, sub("^[^|]*\\|[^|]*\\|", "", market_id))]), "6b", "No injectables")
without <- function(flagged) get_list("base")[!market_id %in% treated_list$market_id[flagged] | treated == 0]
add(refit(without(treated_list$flag_brand_competitor == 1)), "6c", "No treated market with a brand-named competitor")
add(refit(without(treated_list$flag_authorized_generic == 1)), "6d", "No treated market with an authorized generic")
add(refit(without(treated_list$flag_other_form_generic == 1)), "6e", "No treated market with an earlier generic in another form")
add(refit(without(treated_list$flag_form_judged == 1)), "6f", "No treated market that rests on a form ruling")
add(refit(without(treated_list$both_builds == 0)), "6g", "Only treated markets that both builds of the list found")
add(refit(get_list("no_approved_generic_rows")), "6h", "No comparison brand in a stack where a generic is approved but not sold")
add(refit(get_list("no_approved_generic_markets")), "6i", "No comparison brand that is ever in 6h")

# 7. Other cut-offs for the list
for (x in list(c("confirm11", "7a", "Entry confirmed by 11 generic prescriptions"), c("confirm100", "7b", "Entry confirmed by 100"),
               c("both11", "7c", "11 in every rule that uses 50"), c("both100", "7d", "100 in every rule that uses 50"),
               c("size400", "7e", "Brands with 400 prescriptions a year"), c("from2015", "7f", "Entries from 2015Q1"),
               c("late_entries_moved", "7g", "No generic sales seen in quarter 0: start a quarter later"),
               c("comparison_union", "7h", "Comparison brands that either build accepted")))
  add(refit(get_list(x[1])), x[2], x[3])

# 8. Weighted by payments in the year before entry, and the main model without the unit rule
spend <- copy(good)
spend[, w := pre_paid]
one_each <- unique(spend[, .(stack, treated, ndc9, w)])
total <- one_each[, .(w = sum(w)), by = .(stack, treated)]
ratio <- merge(total[treated == 1, .(stack, t = w)], total[treated == 0, .(stack, c = w)], by = "stack")
spend[ratio, scale := i.t / i.c, on = "stack"]
spend[treated == 0, w := w * scale]
add(fit_event_study(spend[w > 0]), "8", "Weighted by payments in the year before")
add(fit_event_study(base), "unit rule off", "Main model without the unit rule")

# Years 1 to 4 for the same markets: entries through 2020Q4, followed for 16 quarters
long <- make_panel(get_list("base")[stack <= 2020 * 4 + 3], last = 16)[bad_units == FALSE]
m16 <- fit_event_study(long)
for (y in 1:4) add(m16, paste("entries to 2020, year", y), sprintf("Quarters +%d to +%d", 4 * y - 3, 4 * y), quarters = (4 * y - 3):(4 * y))

# Added after seeing prices
add(fit_event_study(good[market_rx >= 100]), "C", "No quarter where the market's brand had under 100 prescriptions", added = "yes")
slope <- good[event < 0, .(slope = if (.N > 1) cov(event, log_price) / var(event) else NA_real_), by = .(stack, ndc9)]
add(fit_event_study(good[slope, on = .(stack, ndc9)][!is.na(slope)][, log_price := log_price - slope * event]), "D",
    "Each brand's own trend before entry removed", added = "yes")

fwrite(rbindlist(rows, use.names = TRUE), "outputs/tables/checks.csv")
print(rbindlist(rows, use.names = TRUE)[, .(check, what = substr(what, 1, 45), percent = round(percent, 2), low = round(low, 2), high = round(high, 2),
                                            treated_markets, comparison_markets, rows)])

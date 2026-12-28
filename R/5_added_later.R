# Added after seeing prices. Three plain descriptions that help to read the main result. None of them is a new headline.
source("R/functions.R")
d <- make_panel(get_list("base"))[bad_units == FALSE]

# A. Price paths of the two groups on their own, each package compared with its own quarter -1.
d[, start := log_price[event == -1][1], by = .(stack, ndc9)]
change <- d[!is.na(start), .(change = weighted.mean(log_price - start, pre_rx)), by = .(stack, market_id, treated, event)]
treated <- change[treated == 1]
# each treated market is paired with the comparison brands of its own entry quarter
comparison <- change[treated == 0, .(stack, event, change, w = 1 / .N), by = .(s = stack, e = event)]
comparison <- comparison[treated[, .N, by = .(stack, event)], on = .(stack, event)][, w := w * N]
weighted_median <- function(x, w) x[order(x)][which(cumsum(w[order(x)]) >= sum(w) / 2)[1]]
paths <- merge(
  treated[, .(treated_markets = .N, brand_mean = pct(mean(change)), brand_median = pct(median(change)), brand_share_below_start = mean(change < 0)), by = event],
  comparison[, .(comparison_mean = pct(weighted.mean(change, w)), comparison_median = pct(weighted_median(change, w)),
                 comparison_share_below_start = sum(w[change < 0]) / sum(w)), by = event], by = "event")
fwrite(paths, "outputs/tables/price_paths.csv")

# B. The change in each treated market over the three years, on its own and against its comparison brands.
control <- change[treated == 0, .(control = mean(change)), by = .(stack, event)]
market <- treated[control, on = .(stack, event), nomatch = NULL][event >= 1, .(entry_quarter = sprintf("%dQ%d", stack %/% 4, stack %% 4 + 1),
                  brand_change = pct(mean(change)), relative_change = pct(mean(change - control))), by = .(market_id, stack)][, stack := NULL]
fwrite(market[order(relative_change)], "outputs/tables/market_changes.csv")

# Payment caps. For each package and state, is the payment per unit in a quarter less than half its level in the year before entry?
# A comparison package counts once, with one of its stacks drawn at random.
s <- as.data.table(nanoparquet::read_parquet("data/state_prices.parquet"))[!is.na(paid)]
set.seed(1)
one_stack <- get_list("base")[, .(stack = stack[sample.int(.N, 1)]), by = .(treated, ndc9)]
s <- s[one_stack, on = "ndc9", allow.cartesian = TRUE, nomatch = NULL][, event := q - stack]
s[, before := fifelse(sum(event %in% -4:-1) == 4, sum(paid[event %in% -4:-1]) / sum(units[event %in% -4:-1]), NA_real_), by = .(treated, ndc9, state)]
s <- s[!is.na(before) & event %between% c(1, 12)][, relative := paid / units / before]
caps <- s[, .(pairs = .N, under_half = mean(relative < .5), share_of_prescriptions = sum(rx[relative < .5]) / sum(rx),
              median_change = 100 * (median(relative) - 1)), by = .(treated, event)][order(-treated, event)]
fwrite(caps, "outputs/tables/state_payment_drops.csv")
fwrite(s[treated == 1 & event >= 5, .(pairs = .N, under_half = mean(relative < .5)), by = state][order(-under_half)], "outputs/tables/state_payment_drops_by_state.csv")

print(paths[event %in% c(-12, -4, 4, 8, 12)])
print(market[, .(median_brand = median(brand_change), median_relative = median(relative_change), quarter1 = quantile(relative_change, .25), quarter3 = quantile(relative_change, .75), below = sum(relative_change < 0))])
print(caps[event %in% c(1, 4, 8, 12)])

# Shared by all R scripts: build the rows for a list of brands, fit the event study, average its coefficients.
suppressPackageStartupMessages({
  library(data.table)
  library(fixest)
})
lists <- as.data.table(nanoparquet::read_parquet("data/lists.parquet"))
prices <- as.data.table(nanoparquet::read_parquet("data/prices.parquet"))
treated_list <- fread("data/treated.csv", colClasses = c(brand_ndc9 = "character"))

# Weights, fixed before entry. A treated market has weight 1, split over its packages by prescriptions in the year before.
# Comparison markets in a stack share equal weight that adds up to the number of treated markets in that stack.
add_weights <- function(l) {
  l <- copy(l)
  l[, w := pre_rx / sum(pre_rx), by = .(stack, treated, market_id)]
  l[, `:=`(nt = uniqueN(market_id[treated == 1]), nc = uniqueN(market_id[treated == 0])), by = stack]
  l[treated == 0, w := w * nt / nc]
  l[w > 0, !c("nt", "nc")]
}

# One row for each stack, package (NDC9) and quarter, from 12 quarters before entry to `last` quarters after.
make_panel <- function(l, last = 12) {
  p <- prices[l, on = "ndc9", allow.cartesian = TRUE][, event := q - stack]
  p[, pre_rx := sum(rx[event %in% -4:-1]), by = .(stack, ndc9)]
  p[, pre_paid := sum(paid[event %in% -4:-1], na.rm = TRUE), by = .(stack, ndc9)]
  p[, market_rx := sum(rx), by = .(stack, market_id, q)]
  w <- add_weights(unique(p[, .(stack, treated, market_id, base_ingredient, ndc9, pre_rx, pre_paid)]))
  p <- p[event >= -12 & event <= last & !is.na(paid)]
  p[, log_price := log(paid / units)]
  # Unit rule: some rows report units in the wrong measure. Drop a quarter if units per prescription are over 5 times off the usual.
  p[, usual := median((units / rx_priced)[event <= 12]), by = .(stack, ndc9)]
  p[, bad_units := !between(units / rx_priced, usual / 5, usual * 5)]
  w[, .(stack, ndc9, w)][p, on = .(stack, ndc9), nomatch = NULL]
}
get_list <- function(name) lists[list == name, !"list"]

# The main model. Fixed effects: package by stack, and calendar quarter by stack. Quarter -1 is the reference.
fit_event_study <- function(d) {
  m <- feols(log_price ~ i(event, treated, ref = -1) | ndc9^stack + q^stack, d,
             weights = ~w, cluster = ~base_ingredient, notes = FALSE)
  used <- d[obs(m)]
  b <- coef(m)
  names(b) <- sub("event::(-?\\d+):treated", "\\1", names(b))
  list(b = b, V = vcov(m), used = used, df = uniqueN(used$base_ingredient) - 1)
}

# The average of some quarters, minus the average of the reference quarters, with a 95% interval from the full covariance matrix.
average_effect <- function(m, quarters = 1:12, ref = -1) {
  event <- as.integer(names(m$b))
  k <- (event %in% quarters) / length(quarters) - (event %in% ref) / length(ref)
  b <- sum(k * m$b)
  se <- sqrt(drop(k %*% m$V %*% k))
  half <- qt(.975, m$df) * se
  data.table(log_points = b, se, percent = pct(b), low = pct(b - half), high = pct(b + half))
}
pct <- function(x) 100 * (exp(x) - 1)

# Joint test that all 11 quarters from -12 to -2 equal quarter -1.
test_before <- function(m) {
  j <- which(as.integer(names(m$b)) %in% -12:-2)
  F <- drop(m$b[j] %*% solve(m$V[j, j], m$b[j])) / length(j)
  c(F = F, p = pf(F, length(j), m$df, lower.tail = FALSE))
}

# One line for the results table.
summarise_fit <- function(m, check, what, quarters = 1:12, ref = -1) {
  data.table(check, what, average_effect(m, quarters, ref), treated_markets = m$used[treated == 1, uniqueN(market_id)],
             comparison_markets = m$used[treated == 0, uniqueN(market_id)], rows = nrow(m$used), p_before = test_before(m)[["p"]],
             early_gap = average_effect(m, -12:-5, ref)$log_points)
}

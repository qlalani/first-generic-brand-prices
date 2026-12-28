# Check 2: the same model inside each state. Each package's weight is split over states by its prescriptions there in the year before.
# Hidden small counts are missing, so this uses only sales that a state reports openly.
source("R/functions.R")
states <- as.data.table(nanoparquet::read_parquet("data/state_prices.parquet"))
l <- unique(make_panel(get_list("base"))[, .(stack, treated, market_id, base_ingredient, ndc9, pre_rx)])
s <- states[l, on = "ndc9", allow.cartesian = TRUE, nomatch = NULL][, event := q - stack][event %between% c(-12, 12)]

before <- s[event %in% -4:-1, .(state_rx = sum(rx)), by = .(stack, ndc9, state)]
w <- add_weights(l[unique(before[, .(stack, ndc9)]), on = .(stack, ndc9)])
before[w, w := i.w, on = .(stack, ndc9)]
before[, w := w * state_rx / sum(state_rx), by = .(stack, ndc9)]

s <- s[!is.na(paid)][, log_price := log(paid / units)][, usual := median(units / rx_priced), by = .(stack, ndc9, state)]
s <- s[between(units / rx_priced, usual / 5, usual * 5)]
s <- before[w > 0, .(stack, ndc9, state, w)][s, on = .(stack, ndc9, state), nomatch = NULL]
s[, `:=`(package = .GRP), by = .(stack, ndc9, state)][, `:=`(time = .GRP), by = .(stack, q, state)]
s <- s[, .(log_price, event, treated, package, time, w, base_ingredient, market_id)]
gc(verbose = FALSE)
m <- feols(log_price ~ i(event, treated, ref = -1) | package + time, s, weights = ~w, cluster = ~base_ingredient, notes = FALSE)
b <- coef(m)
names(b) <- sub("event::(-?\\d+):treated", "\\1", names(b))
fit <- list(b = b, V = vcov(m), used = s[obs(m)], df = uniqueN(s$base_ingredient) - 1)
out <- summarise_fit(fit, "2", "Same state only")
fwrite(out, "outputs/tables/state_check.csv")
print(out)

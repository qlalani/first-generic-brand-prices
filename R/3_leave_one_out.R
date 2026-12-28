# Check 6, first part: leave out one ingredient at a time, 407 refits. Takes about two minutes.
source("R/functions.R")
good <- make_panel(get_list("base"))[bad_units == FALSE]
packages <- unique(good[, .(stack, treated, market_id, base_ingredient, ndc9, pre_rx)])
setDTthreads(1)
setFixest_nthreads(1)

without <- function(i) {
  w <- add_weights(packages[base_ingredient != i])[, .(stack, ndc9, w)]
  m <- fit_event_study(w[good[base_ingredient != i, !"w"], on = .(stack, ndc9)])
  data.table(left_out = tolower(i), was_treated = as.integer(i %in% packages[treated == 1, base_ingredient]), average_effect(m))
}
out <- rbindlist(parallel::mclapply(sort(unique(packages$base_ingredient)), without, mc.cores = 4))
setorder(out, log_points)
fwrite(out[, .(left_out, was_treated, percent, low, high)], "outputs/tables/leave_one_out.csv")
print(out[c(1, .N)])

# The main result: log payment per unit of brands with a first generic, against brands without one.
source("R/functions.R")
panel <- make_panel(get_list("base"))
m <- fit_event_study(panel[bad_units == FALSE])

# One estimate per quarter, for the event study figure.
half <- qt(.975, m$df) * sqrt(diag(m$V))
quarters <- rbind(data.table(quarter = as.integer(names(m$b)), log_points = m$b, percent = pct(m$b), low = pct(m$b - half), high = pct(m$b + half)),
                  data.table(quarter = -1L, log_points = 0, percent = 0, low = 0, high = 0))
quarters <- m$used[treated == 1, .(treated_markets = uniqueN(market_id)), by = .(quarter = event)][quarters, on = "quarter"][order(quarter)]
fwrite(quarters, "outputs/tables/event_study.csv")

headline <- rbind(summarise_fit(m, "main", "Average of quarters +1 to +12"),
                  summarise_fit(m, "year 1", "Quarters +1 to +4", 1:4),
                  summarise_fit(m, "year 2", "Quarters +5 to +8", 5:8),
                  summarise_fit(m, "year 3", "Quarters +9 to +12", 9:12))
fwrite(headline, "outputs/tables/main_result.csv")

# The rule set in advance: if this holds, we may not call the result an effect of generics.
cat(sprintf("Main result: %.1f%% (%.1f to %.1f). Test before entry: F = %.2f, p = %.3f. Early gap is %.0f%% of the main result.\n",
            headline$percent[1], headline$low[1], headline$high[1], test_before(m)["F"], test_before(m)["p"],
            100 * headline$early_gap[1] / headline$log_points[1]))

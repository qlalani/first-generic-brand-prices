# The four figures, drawn from the tables in outputs/tables/.
suppressPackageStartupMessages({
  library(ggplot2)
  library(data.table)
})
read <- function(name) fread(sprintf("outputs/tables/%s.csv", name))
blue <- "#257de0"
orange <- "#f47230"
ink <- "#191919"
grey <- "#666666"
rebates <- "Payments are before rebates, so this is not what Medicaid paid in the end."

style <- theme_minimal(base_size = 12) + theme(
  text = element_text(colour = ink), axis.text = element_text(colour = grey), axis.title = element_text(colour = grey, size = 10.5),
  plot.title = element_text(face = "bold", size = 14), plot.subtitle = element_text(colour = grey, size = 11, margin = margin(b = 10)),
  plot.caption = element_text(colour = grey, size = 9, hjust = 0, margin = margin(t = 10)), plot.title.position = "plot",
  plot.caption.position = "plot", strip.text = element_text(face = "bold", hjust = 0, size = 11.5), panel.grid.minor = element_blank(),
  panel.grid.major.x = element_blank(), panel.grid.major.y = element_line(colour = "#e6e6e6", linewidth = .3), panel.spacing = unit(26, "pt"),
  plot.margin = margin(12, 14, 10, 12))
quarters <- scale_x_continuous("Quarters from the first generic sale", breaks = seq(-12, 12, 4), labels = function(x) ifelse(x > 0, paste0("+", x), x),
                               expand = expansion(add = c(.4, 7.4)))
entry <- geom_vline(xintercept = 0, colour = grey, linetype = "42", linewidth = .5)
save <- function(name, plot, width = 7.5) ggsave(sprintf("outputs/figures/%s.png", name), plot, width = width, height = 4.6, dpi = 200, bg = "white")
end_label <- function(data, ...) geom_text(aes(label = label), data, hjust = 0, nudge_x = .4, size = 3.5, colour = ink, lineheight = .95, ...)

# 1. Price paths of the two groups, average and typical (median)
p <- read("price_paths")
paths <- rbindlist(list(
  p[, .(event, value = brand_mean, group = "With a generic", kind = "Average brand")],
  p[, .(event, value = comparison_mean, group = "No generic", kind = "Average brand")],
  p[, .(event, value = brand_median, group = "With a generic", kind = "Typical (median) brand")],
  p[, .(event, value = comparison_median, group = "No generic", kind = "Typical (median) brand")]))[, value := value + 100]
ends <- paths[event == 12][, label := sprintf("%s\n%+.1f%%", group, value - 100)]
save("1_price_paths", ggplot(paths, aes(event, value, colour = group)) + entry + geom_line(linewidth = .9) + geom_point(data = ends, size = 2.2) +
       end_label(ends) + facet_wrap(~kind) + quarters + scale_colour_manual(values = c("With a generic" = blue, "No generic" = orange), guide = "none") +
       labs(title = "After a first generic, brand prices slowed sharply, but most did not fall",
            subtitle = "Medicaid payment per unit of the brand, quarter before the generic = 100", y = NULL,
            caption = paste0(rebates, "\n141 brand markets still seen at quarter +12. This figure was added after seeing prices.")) + style, 9.5)

# 2. Event study
e <- read("event_study")
save("2_event_study", ggplot(e, aes(quarter, percent)) + entry + geom_hline(yintercept = 0, colour = grey, linewidth = .4) +
       geom_ribbon(aes(ymin = low, ymax = high), fill = blue, alpha = .18) + geom_line(colour = blue, linewidth = .9) + geom_point(colour = blue, size = 1.7) +
       scale_x_continuous("Quarters from the first generic sale", breaks = seq(-12, 12, 4), labels = function(x) ifelse(x > 0, paste0("+", x), x)) +
       labs(title = "The gap to comparison brands kept growing for three years",
            subtitle = "Payment per unit for the brand against brands with no generic, % difference, quarter -1 = 0", y = NULL,
            caption = paste0("Shaded: 95% interval. The gap was already moving before entry, so this is not proof that generics caused it.\n", rebates)) + style)

# 3. Brand share of prescriptions
s <- read("prescription_shares")
save("3_brand_share", ggplot(s, aes(quarter, 100 * brand_share)) + entry +
       geom_ribbon(aes(ymin = 100 * brand_p25, ymax = 100 * brand_p75), fill = blue, alpha = .18) + geom_line(colour = blue, linewidth = .9) +
       geom_point(data = s[quarter %in% c(1, 4, 12)], colour = blue, size = 2.2) +
       geom_text(aes(label = sprintf("%.0f%%", 100 * brand_share)), s[quarter %in% c(1, 4, 12)], nudge_x = .9, nudge_y = 3.5, size = 3.5, colour = ink) +
       scale_x_continuous("Quarters from the first generic sale", breaks = seq(-12, 12, 4), labels = function(x) ifelse(x > 0, paste0("+", x), x)) +
       scale_y_continuous(limits = c(0, 101), labels = function(x) paste0(x, "%")) +
       labs(title = "Half of prescriptions had left the brand one quarter later", subtitle = "Brand share of the market's prescriptions, typical (median) drug", y = NULL,
            caption = "Shaded: the middle half of 157 markets. These are prescriptions, not patients.\nRebates are not in the data, so this says nothing about net cost.") + style)

# 4. Payment index
i <- read("payment_index")
index <- rbind(i[, .(quarter, value = brand_alone, group = "Brand alone")], i[, .(quarter, value = combined, group = "Brand and generic together")])
ends <- index[quarter == 12][, label := sprintf("%s\n%.0f", sub(" together", "\ntogether", group), value)]
save("4_payment_index", ggplot(index, aes(quarter, value, colour = group)) + entry + geom_line(linewidth = .9) + geom_point(data = ends, size = 2.2) +
       end_label(ends) + quarters + scale_y_continuous(limits = c(0, 115), breaks = seq(0, 100, 25)) +
       scale_colour_manual(values = c("Brand alone" = blue, "Brand and generic together" = orange), guide = "none") +
       labs(title = "For the typical drug, combined payment per unit roughly halved", subtitle = "Median payment per unit, same strengths and fixed mix, quarter before the generic = 100",
            y = NULL, caption = paste0(rebates, "\n", i[quarter == 12, markets], " markets still have both prices at quarter +12.")) + style)

# 04_figure.R: price gap by quarter from the corrected model.

# Percent price gap against 2022 Q1, with a 95% interval.
price_gaps <- function(model) {
  ci <- as.data.frame(confint(model))
  pct <- function(x) 100 * (exp(x) - 1)
  tibble(quarter = paste(rep(2022:2023, each = 4), paste0("Q", 1:4)),
         gap  = c(0, pct(unname(coef(model)))),
         low  = c(0, pct(ci[[1]])),
         high = c(0, pct(ci[[2]])))
}

make_figure <- function(gaps) {
  p <- ggplot2::ggplot(gaps, ggplot2::aes(quarter, gap)) +
    ggplot2::geom_hline(yintercept = 0, colour = "grey60") +
    ggplot2::geom_errorbar(ggplot2::aes(ymin = low, ymax = high), width = .12,
                           colour = "#0f766e") +
    ggplot2::geom_point(size = 2.6, colour = "#0f766e") +
    ggplot2::scale_y_continuous(labels = \(x) paste0(x, "%")) +
    ggplot2::labs(x = NULL, y = "Price gap vs. 2022 Q1",
                  title = "Brand prices did not clearly fall after a first generic was approved",
                  subtitle = "Brands with a 2022 first generic compared with other brands; 95% intervals",
                  caption = "Medicaid State Drug Utilization Data. Payments are before rebates.") +
    ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(panel.grid.minor = ggplot2::element_blank(),
                   panel.grid.major.x = ggplot2::element_blank(),
                   plot.title.position = "plot")
  ggplot2::ggsave(file.path(fig_dir, "price_gap_by_quarter.png"), p, width = 8, height = 4.5,
                  dpi = 160, bg = "white")
}

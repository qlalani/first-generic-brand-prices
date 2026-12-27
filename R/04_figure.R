# 04_figure.R: price gap by quarter from the corrected model.
make_figure <- function(model) {
  z <- as.data.frame(confint(model))
  names(z) <- c("low", "high")
  z$estimate <- coef(model)
  z <- rbind(data.frame(low = 0, high = 0, estimate = 0), z)
  z$quarter <- factor(paste(rep(2022:2023, each = 4), paste0("Q", 1:4)))
  pct <- function(x) exp(x) - 1
  p <- ggplot2::ggplot(z, ggplot2::aes(quarter, pct(estimate))) +
    ggplot2::geom_hline(yintercept = 0, colour = "grey60") +
    ggplot2::geom_errorbar(ggplot2::aes(ymin = pct(low), ymax = pct(high)), width = .12,
                           colour = "#0f766e") +
    ggplot2::geom_point(size = 2.6, colour = "#0f766e") +
    ggplot2::scale_y_continuous(labels = scales::percent) +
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

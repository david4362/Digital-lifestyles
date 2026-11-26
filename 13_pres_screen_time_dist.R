# Screen-time distribution with mean/SD, plus the index-SD band for scale.
# ILLUSTRATIVE: E4 moments not yet exported from TRE; lognormal with mean 3.4 h,
# SD 1.8 h (Swedish adult benchmarks). Replace with real stats when exported.

library(ggplot2)

m <- 3.4; s <- 1.8                       # illustrative mean/SD, hours/day
sigma <- sqrt(log(1 + (s / m)^2)); mu <- log(m) - sigma^2 / 2
idx_sd_h <- 0.336                        # 1 digital-index SD in anchored hours (per_sd/per_hour)

x <- seq(0, 10, 0.02)
d <- data.frame(x = x, y = dlnorm(x, mu, sigma))
ymax <- max(d$y)

p <- ggplot(d, aes(x, y)) +
  geom_area(fill = "#0072B2", alpha = 0.25) +
  geom_line(color = "#0072B2", linewidth = 1.1) +
  geom_vline(xintercept = m, linewidth = 1.1, color = "grey15") +
  geom_segment(aes(x = m - s, xend = m + s, y = ymax * 0.45, yend = ymax * 0.45),
               color = "grey15", linewidth = 0.9,
               arrow = arrow(ends = "both", length = unit(0.15, "cm"))) +
  geom_segment(aes(x = m, xend = m + idx_sd_h, y = ymax * 0.75, yend = ymax * 0.75),
               color = "#D55E00", linewidth = 2) +
  annotate("text", x = m + 0.1, y = ymax * 0.99, hjust = 0, size = 4, fontface = "bold",
           label = sprintf("mean \u2248 %.1f h/day", m), color = "grey15") +
  annotate("text", x = m + s + 0.15, y = ymax * 0.45, hjust = 0, size = 3.8,
           label = sprintf("\u00b11 SD \u2248 %.1f h", s), color = "grey15") +
  annotate("text", x = m + idx_sd_h + 0.15, y = ymax * 0.75, hjust = 0, size = 3.8,
           fontface = "bold", color = "#D55E00",
           label = "1 SD of digital index \u2248 20 min\n(anchored units)") +
  annotate("text", x = 9.8, y = ymax * 0.06, hjust = 1, size = 3.2, fontface = "italic",
           color = "grey45", label = "Illustrative distribution \u2014 pending TRE export") +
  scale_x_continuous(breaks = 0:10, expand = expansion(mult = c(0, 0.01))) +
  labs(x = "Device-reported screen time (hours/day)", y = NULL) +
  theme_minimal(base_size = 13) +
  theme(axis.text.y = element_blank(), panel.grid.minor = element_blank(),
        panel.grid.major.y = element_blank(), plot.margin = margin(6, 8, 4, 4))

ggsave("output/output/pres_screen_time_dist.png", p, width = 7.2, height = 4.2, dpi = 220)
message("wrote output/output/pres_screen_time_dist.png")

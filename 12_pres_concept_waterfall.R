# Conceptual waterfall: optimists' substitution gains vs skeptics' rebounds.
# Illustrative magnitudes only — no data. Writes output/output/pres_concept_waterfall.png

library(ggplot2)

steps <- data.frame(
  label = c("Telework",
            "E-shopping\n(fewer trips)",
            "Streaming",
            "Video calls",
            "Re-spent\nsavings",
            "Time\nrebound",
            "Induced\ndemand",
            "ICT\nfootprint",
            "NET"),
  delta = c(-2.5, -2, -1.5, -1,  2, 1.5, 2, 1,  NA),
  side  = c(rep("opt", 4), rep("skep", 4), "net")
)

n <- nrow(steps)
cum <- cumsum(c(0, steps$delta[-n]))
steps$ymin <- pmin(cum, cum + ifelse(is.na(steps$delta), 0, steps$delta))
steps$ymax <- pmax(cum, cum + ifelse(is.na(steps$delta), 0, steps$delta))
# net bar runs from 0 to the cumulative end point
steps$ymin[n] <- min(0, cum[n]); steps$ymax[n] <- max(0, cum[n])
steps$x <- seq_len(n)

conn <- data.frame(x = steps$x[-n] + 0.45, xend = steps$x[-1] - 0.45,
                   y = cum[-1] + c(steps$delta[-n]) * 0)  # end level of each bar
conn$y <- cumsum(steps$delta[-n]) ; conn$yend <- conn$y

cols <- c(opt = "#009E73", skep = "#D55E00", net = "grey45")

p <- ggplot(steps) +
  geom_hline(yintercept = 0, linetype = "dashed", color = "grey30") +
  geom_rect(aes(xmin = x - 0.45, xmax = x + 0.45, ymin = ymin, ymax = ymax,
                fill = side), show.legend = FALSE) +
  geom_segment(data = conn, aes(x = x, xend = xend, y = y, yend = yend),
               linetype = "dotted", color = "grey55") +
  annotate("text", x = 0.6, y = 0.45, label = "CF = 0", hjust = 0, size = 3.4,
           color = "grey30") +
  annotate("text", x = 2.5, y = 1.6, hjust = 0.5, size = 4, fontface = "bold",
           color = cols["opt"],
           label = "Optimists: substitution & efficiency") +
  annotate("text", x = 6.5, y = -8.3, hjust = 0.5, size = 4, fontface = "bold",
           color = cols["skep"],
           label = "Skeptics: rebound & induced demand") +
  annotate("text", x = n, y = steps$ymin[n] - 0.55, label = "?", size = 7,
           fontface = "bold", color = "grey30") +
  scale_fill_manual(values = cols) +
  scale_x_continuous(breaks = steps$x, labels = steps$label, expand = expansion(add = 0.4)) +
  scale_y_continuous(limits = c(-9.2, 2.2)) +
  labs(x = NULL, y = "Carbon footprint effect (illustrative)") +
  theme_minimal(base_size = 13) +
  theme(panel.grid = element_blank(),
        axis.text.y = element_blank(),
        axis.text.x = element_text(size = 10, lineheight = 0.9),
        axis.title.y = element_text(size = 11),
        plot.margin = margin(6, 8, 4, 4))

ggsave("output/output/pres_concept_waterfall.png", p, width = 8.6, height = 4.4, dpi = 220)
message("wrote output/output/pres_concept_waterfall.png")

# --- Stacked variant: two columns, effect labels on either side ---------------

opt <- data.frame(label = c("Telework", "E-shopping", "Streaming", "Video calls"),
                  delta = c(-2.5, -2, -1.5, -1))
skep <- data.frame(label = c("Re-spent savings", "Time rebound",
                             "Induced demand", "ICT footprint"),
                   delta = c(2.2, 1.8, 2.4, 1.4))   # sums past the reductions -> net positive

opt$ymax <- cumsum(c(0, opt$delta[-nrow(opt)])); opt$ymin <- opt$ymax + opt$delta
bottom   <- min(opt$ymin)
skep$ymin <- bottom + cumsum(c(0, skep$delta[-nrow(skep)]))
skep$ymax <- skep$ymin + skep$delta
net <- max(skep$ymax)

opt$x <- 1; skep$x <- 2
opt$ylab  <- (opt$ymin + opt$ymax) / 2
skep$ylab <- (skep$ymin + skep$ymax) / 2

p2 <- ggplot() +
  geom_hline(yintercept = 0, linetype = "dashed", color = "grey15", linewidth = 1.1) +
  geom_rect(data = opt, fill = cols["opt"], color = "white", linewidth = 0.6,
            aes(xmin = x - 0.45, xmax = x + 0.45, ymin = ymin, ymax = ymax)) +
  geom_rect(data = skep, fill = cols["skep"], color = "white", linewidth = 0.6,
            aes(xmin = x - 0.45, xmax = x + 0.45, ymin = ymin, ymax = ymax)) +
  geom_segment(aes(x = 1.45, xend = 1.55, y = bottom, yend = bottom),
               linetype = "dotted", color = "grey35", linewidth = 0.9) +
  geom_segment(aes(x = 2.45, xend = 2.66, y = net, yend = net),
               color = "grey15", linewidth = 1.1) +
  annotate("text", x = opt$x, y = opt$ylab, label = opt$label,
           size = 3.9, fontface = "bold", color = "white") +
  annotate("text", x = skep$x, y = skep$ylab, label = skep$label,
           size = 3.9, fontface = "bold", color = "white") +
  annotate("text", x = 2.7, y = net, label = "NET = ?", hjust = 0,
           size = 6.5, fontface = "bold", color = "grey10") +
  annotate("text", x = 0.28, y = 0.4, label = "CF = 0", hjust = 0,
           size = 4.2, fontface = "bold", color = "grey15") +
  annotate("text", x = 1, y = 1.0, label = "Optimists:\nsubstitution & efficiency",
           size = 3.8, fontface = "bold", color = cols["opt"], lineheight = 0.95) +
  annotate("text", x = 2, y = bottom - 0.75, label = "Skeptics:\nrebound & induced demand",
           size = 3.8, fontface = "bold", color = cols["skep"], lineheight = 0.95) +
  scale_x_continuous(limits = c(0.25, 3.15)) +
  scale_y_continuous(limits = c(bottom - 1.3, 1.7)) +
  theme_void()

ggsave("output/output/pres_concept_waterfall_stacked.png", p2,
       width = 7.2, height = 4.4, dpi = 220)
message("wrote output/output/pres_concept_waterfall_stacked.png")

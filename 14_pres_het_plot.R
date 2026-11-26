# Heterogeneity figure for slide 9: clean labels, one panel per moderator.
# Reads TRE-exported het_margins.csv.

library(ggplot2)

d <- read.csv("output/output/het_margins.csv", stringsAsFactors = FALSE)

d$group <- c(band = "Age", gender = "Gender", major_city = "Urbanity")[d$mod]
d$level <- ifelse(d$mod == "gender", c(Kvinna = "Women", Man = "Men")[d$level],
           ifelse(d$mod == "major_city",
                  ifelse(d$level == "TRUE", "Major city", "Elsewhere"), d$level))
d$group <- factor(d$group, levels = c("Age", "Gender", "Urbanity"))
d$level <- factor(d$level, levels = rev(c("18-29", "30-44", "45-64", "65+",
                                          "Women", "Men", "Major city", "Elsewhere")))

overall <- 835  # full-controls estimate (M5), for reference line

p <- ggplot(d, aes(x = est, y = level)) +
  geom_vline(xintercept = 0, color = "grey80") +
  geom_vline(xintercept = overall, linetype = "dashed", color = "grey40") +
  geom_errorbar(aes(xmin = lo, xmax = hi), orientation = "y",
                width = 0.25, linewidth = 0.7, color = "#0072B2") +
  geom_point(size = 2.6, color = "#0072B2") +
  facet_grid(group ~ ., scales = "free_y", space = "free_y", switch = "y") +
  scale_x_continuous(labels = function(x) format(x, big.mark = ","),
                     limits = c(0, NA)) +
  labs(x = expression("kg CO"[2]*"e/yr per +1 h/day"), y = NULL,
       caption = "Dashed line: full-sample estimate (835)") +
  theme_minimal(base_size = 13) +
  theme(panel.grid.minor = element_blank(),
        strip.placement = "outside",
        strip.text.y.left = element_text(angle = 0, face = "bold", size = 11),
        axis.title.x = element_text(size = 11, margin = margin(t = 4)),
        plot.caption = element_text(size = 9, color = "grey40"),
        plot.margin = margin(4, 8, 4, 4))

ggsave("output/output/pres_het_relabeled.png", p, width = 7.2, height = 4.2, dpi = 220)
message("wrote output/output/pres_het_relabeled.png")

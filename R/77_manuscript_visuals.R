library(ggplot2)

arguments = commandArgs(trailingOnly = TRUE)
export_dir = if (length(arguments)) arguments[[1]] else "output/2026-10-22"
preview_dir = if (length(arguments) >= 2) arguments[[2]] else NULL

read_table = function(filename) {
  read.csv(file.path(export_dir, filename), stringsAsFactors = FALSE,
    check.names = FALSE)
}

select_row = function(table, column, value) {
  selected = table[table[[column]] == value, , drop = FALSE]
  stopifnot(nrow(selected) == 1L)
  selected
}

save_figure = function(plot, filename, width, height) {
  ggsave(file.path(export_dir, paste0(filename, ".pdf")), plot,
    device = grDevices::pdf, width = width, height = height,
    useDingbats = FALSE, bg = "white")
  if (!is.null(preview_dir)) {
    dir.create(preview_dir, recursive = TRUE, showWarnings = FALSE)
    ggsave(file.path(preview_dir, paste0(filename, ".png")), plot,
      width = width, height = height, dpi = 170, bg = "white")
  }
}

figure_theme = theme_minimal(base_size = 11) + theme(
  panel.grid.minor = element_blank(),
  panel.grid.major.y = element_blank(),
  axis.title.y = element_blank(),
  axis.text = element_text(colour = "#303030"),
  strip.text = element_text(face = "bold", size = 11),
  legend.position = "bottom",
  plot.margin = margin(12, 16, 10, 12)
)

social = read_table("social_cultural_group.csv")
spending = read_table("sek_table.csv")
carbon = read_table("decomp_table.csv")
groups = c("social_cultural", "transport", "ecom", "digital")
group_labels = c("Social and cultural\nExpected: lower",
  "Transport\nExpected: lower", "E-commerce-intensive goods\nExpected: higher",
  "Digital services\nExpected: higher")
group_colours = c(social_cultural = "#007C83", transport = "#1F4E79",
  ecom = "#C44E52", digital = "#56843D")

directions = do.call(rbind, lapply(c("spending", "carbon"), function(metric) {
  do.call(rbind, lapply(seq_along(groups), function(position) {
    group = groups[[position]]
    if (group == "social_cultural") {
      unit = if (metric == "spending") "SEK/yr" else "kg CO2e/yr"
      row = social[social$outcome == group & social$unit == unit &
        social$spec == "M5", , drop = FALSE]
      source = "social_cultural_group.csv"
    } else {
      row = select_row(if (metric == "spending") spending else carbon, "cat", group)
      source = if (metric == "spending") "sek_table.csv" else "decomp_table.csv"
    }
    stopifnot(nrow(row) == 1L, row$n == 4250, row$mean > 0,
      row$lo <= row$per_sd, row$per_sd <= row$hi)
    data.frame(figure = "directions", exposure = "Digital-practice composite",
      outcome = group, specification = "Fully adjusted", n = row$n,
      estimate = row$per_sd, lower = row$lo, upper = row$hi, mean = row$mean,
      unit = if (metric == "spending") "SEK/year per index SD" else
        "kg CO2e/year per index SD", source = source, metric = metric,
      expected = if (position <= 2) "lower" else "higher",
      plot_estimate = 100 * row$per_sd / row$mean,
      plot_lower = 100 * row$lo / row$mean,
      plot_upper = 100 * row$hi / row$mean, row = 5 - position)
  }))
}))
stopifnot(nrow(directions) == 8L, all(is.finite(directions$plot_estimate)))
directions$metric = factor(directions$metric, levels = c("spending", "carbon"),
  labels = c("Observed spending", "Assigned emissions"))
extent = ceiling(max(abs(c(directions$plot_lower, directions$plot_upper)))) + 1

direction_plot = ggplot(directions, aes(x = plot_estimate, y = row,
  colour = outcome)) +
  geom_vline(xintercept = 0, colour = "#777777", linewidth = 0.5) +
  geom_errorbar(aes(xmin = plot_lower, xmax = plot_upper),
    orientation = "y", width = 0.12, linewidth = 0.65) +
  geom_point(size = 2.8) +
  geom_text(aes(x = extent + 0.4, label = sprintf("%+.1f%%", plot_estimate)),
    hjust = 0, colour = "#303030", size = 3.3) +
  facet_grid(. ~ metric) +
  scale_colour_manual(values = group_colours, guide = "none") +
  scale_y_continuous(breaks = 4:1, labels = group_labels,
    limits = c(0.5, 4.5)) +
  scale_x_continuous(breaks = c(-10, -5, 0, 5, 10),
    labels = function(values) paste0(values, "%")) +
  coord_cartesian(xlim = c(-extent, extent + 3.5)) +
  labs(x = "Adjusted association per index SD (% of category mean)") +
  figure_theme
save_figure(direction_plot, "publication_expected_directions", 9.1, 4.5)

index_models = read_table("e1_leisure_mechanism.csv")
calls_models = read_table("calls_social_activity_adjustment.csv")
adjustment = do.call(rbind, lapply(c("index", "calls"), function(exposure) {
  do.call(rbind, lapply(c("co2e", "transport_co2e"), function(outcome) {
    table = if (exposure == "index") index_models else calls_models
    baseline_spec = if (exposure == "index") "M5" else "M5, calls only"
    adjusted_spec = if (exposure == "index")
      "M5 + out-of-home + at-home leisure" else "M5, calls + out-of-home leisure"
    selected = table[table$outcome == outcome &
      table$specification %in% c(baseline_spec, adjusted_spec), , drop = FALSE]
    selected = selected[match(c(baseline_spec, adjusted_spec),
      selected$specification), , drop = FALSE]
    stopifnot(nrow(selected) == 2L, !anyNA(selected$specification),
      length(unique(selected$n)) == 1L,
      all(selected$lo <= selected$per_sd & selected$per_sd <= selected$hi))
    data.frame(figure = "adjustment", exposure = exposure, outcome = outcome,
      specification = c("Socioeconomic controls", "Plus reported leisure"),
      n = selected$n, estimate = selected$per_sd, lower = selected$lo,
      upper = selected$hi, mean = NA_real_, unit = "kg CO2e/year per exposure SD",
      source = if (exposure == "index") "e1_leisure_mechanism.csv" else
        "calls_social_activity_adjustment.csv", row = if (outcome == "co2e") 2 else 1,
      plot_row = (if (outcome == "co2e") 2 else 1) + c(0.11, -0.11))
  }))
}))
adjustment$specification = factor(adjustment$specification,
  levels = c("Socioeconomic controls", "Plus reported leisure"))
adjustment$exposure = factor(adjustment$exposure, levels = c("index", "calls"),
  labels = c("Digital-practice composite\nN = 2,392; both leisure scores",
    "Calls frequency\nN = 2,389; out-of-home/social score"))
before = adjustment[adjustment$specification == "Socioeconomic controls", ]
after = adjustment[adjustment$specification == "Plus reported leisure", ]
stopifnot(identical(as.character(before$exposure), as.character(after$exposure)),
  identical(before$outcome, after$outcome), identical(before$n, after$n))
connections = data.frame(exposure = before$exposure, start = before$estimate,
  end = after$estimate, start_row = before$plot_row, end_row = after$plot_row)

adjustment_plot = ggplot(adjustment, aes(x = estimate, y = plot_row,
  colour = specification, shape = specification)) +
  geom_vline(xintercept = 0, colour = "#777777", linewidth = 0.5) +
  geom_segment(data = connections, aes(x = start, xend = end,
    y = start_row, yend = end_row), inherit.aes = FALSE,
    colour = "#B5B5B5", linewidth = 0.8) +
  geom_errorbar(aes(xmin = lower, xmax = upper), orientation = "y",
    width = 0.09, linewidth = 0.6) +
  geom_point(size = 2.7) +
  geom_text(aes(x = 445, label = sprintf("%.1f", estimate)),
    hjust = 0, size = 3.1, show.legend = FALSE) +
  facet_grid(. ~ exposure) +
  scale_colour_manual(values = c("Socioeconomic controls" = "#C44E52",
    "Plus reported leisure" = "#007C83")) +
  scale_shape_manual(values = c("Socioeconomic controls" = 16,
    "Plus reported leisure" = 17)) +
  scale_y_continuous(breaks = c(2, 1),
    labels = c("Total emissions", "Transport emissions"), limits = c(0.6, 2.4)) +
  scale_x_continuous(breaks = seq(0, 400, 100)) +
  coord_cartesian(xlim = c(0, 505)) +
  labs(x = "Adjusted coefficient (kg CO2e/year per exposure SD)",
    colour = NULL, shape = NULL) + figure_theme
save_figure(adjustment_plot, "publication_leisure_adjustment", 9.1, 3.8)

audit = rbind(directions[, c("figure", "exposure", "outcome", "specification",
    "n", "estimate", "lower", "upper", "mean", "unit", "source")],
  adjustment[, c("figure", "exposure", "outcome", "specification", "n",
    "estimate", "lower", "upper", "mean", "unit", "source")])
stopifnot(nrow(audit) == 16L, all(is.finite(audit$estimate)),
  all(is.finite(audit$lower)), all(is.finite(audit$upper)))
write.csv(audit, file.path(export_dir, "publication_visual_audit.csv"),
  row.names = FALSE)
cat("Validated", nrow(audit), "plotted estimates from frozen aggregate exports.\n")
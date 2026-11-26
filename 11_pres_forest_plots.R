# Presentation forest plots: relabeled + color-coded by pre-registered channel.
# Reads the TRE-exported decomp_table.csv / sek_table.csv, writes *_relabeled.png.

library(ggplot2)

out_dir <- "output/output"  # run from Digital-lifestyles/
stopifnot(dir.exists(out_dir))

# --- Label and channel maps ---------------------------------------------------

LABELS <- c(
  total                 = "TOTAL",
  transport             = "Transport",
  ecom                  = "E-commerce goods",
  digital               = "Digital services",
  vehicles              = "Vehicles",
  placebo_rent          = "Rent (placebo)",
  placebo_insurance     = "Insurance (placebo)",
  top_fuel              = "Fuel",
  top_aviation          = "Air travel",
  top_public_trans      = "Public transport",
  top_travel            = "Vacation travel",
  top_clothing          = "Clothing",
  top_shopping_other    = "Other shopping",
  top_groceries         = "Groceries",
  top_alcohol           = "Alcohol",
  top_restaurant        = "Restaurants",
  top_uncategorized     = "Uncategorized",
  top_financial_service = "Financial services",
  top_services          = "Other services"
)

# Channel per pre-registered groupings in 00_constants.R
CHANNEL <- c(
  total                 = "Total",
  transport             = "Transport",
  vehicles              = "Transport",
  top_fuel              = "Transport",
  top_aviation          = "Transport",
  top_public_trans      = "Transport",
  ecom                  = "E-com goods",
  top_clothing          = "E-com goods",
  top_shopping_other    = "E-com goods",
  digital               = "Digital",
  placebo_rent          = "Placebo",
  placebo_insurance     = "Placebo",
  top_travel            = "Other",
  top_groceries         = "Other",
  top_alcohol           = "Other",
  top_restaurant        = "Other",
  top_uncategorized     = "Other",
  top_financial_service = "Other",
  top_services          = "Other"
)

COMPOSITES <- c("total", "transport", "ecom", "digital")

CHANNEL_COLORS <- c(
  "Total"       = "black",
  "Transport"   = "#D55E00",   # vermillion
  "E-com goods" = "#0072B2",   # blue
  "Digital"     = "#009E73",   # green
  "Placebo"     = "grey55",
  "Other"       = "grey30"
)

# --- Plot builder ---------------------------------------------------------------

make_forest <- function(csv, unit_suffix, x_lab, drop = character(), keep = NULL,
                        file_out, height = 4.6) {
  d <- read.csv(file.path(out_dir, csv), stringsAsFactors = FALSE)
  d$key <- sub(paste0(unit_suffix, "$"), "", d$cat)   # strip _kr / _co2e
  d <- d[!d$key %in% drop & !duplicated(d$key), ]
  if (!is.null(keep)) d <- d[d$key %in% keep, ]

  d$label     <- LABELS[d$key]
  d$channel   <- factor(CHANNEL[d$key], levels = names(CHANNEL_COLORS))
  d$composite <- d$key %in% COMPOSITES
  stopifnot(!anyNA(d$label), !anyNA(d$channel))

  d <- d[order(d$key != "total", -d$per_hour), ]      # TOTAL on top, then by size
  d$label <- factor(d$label, levels = rev(d$label))

  ggplot(d, aes(x = per_hour, y = label, color = channel)) +
    geom_vline(xintercept = 0, linetype = "dashed", color = "grey70") +
    geom_errorbarh(aes(xmin = lo, xmax = hi), height = 0.25, linewidth = 0.7) +
    geom_point(aes(shape = composite, size = composite)) +
    scale_shape_manual(values = c(`FALSE` = 16, `TRUE` = 18), guide = "none") +
    scale_size_manual(values = c(`FALSE` = 2.4, `TRUE` = 4), guide = "none") +
    scale_color_manual(values = CHANNEL_COLORS, name = NULL, drop = TRUE) +
    scale_x_continuous(labels = function(x) format(x, big.mark = ",", scientific = FALSE)) +
    guides(color = guide_legend(nrow = 1)) +
    labs(x = x_lab, y = NULL) +
    theme_minimal(base_size = 13) +
    theme(
      legend.position = "bottom",
      legend.text = element_text(size = 10),
      legend.key.size = unit(0.9, "lines"),
      legend.margin = margin(t = -6),
      axis.title.x = element_text(size = 11, margin = margin(t = 4)),
      panel.grid.minor = element_blank(),
      plot.margin = margin(4, 8, 4, 4),
      axis.text.y = element_text(
        face = ifelse(d$composite[order(as.integer(d$label))], "bold", "plain"))
    ) -> p

  ggsave(file.path(out_dir, file_out), p, width = 7.2, height = height, dpi = 220)
  message("wrote ", file.path(out_dir, file_out))
}

# CO2e: drop rent (no CO2e mapped -> degenerate zero row)
make_forest("decomp_table.csv", "_co2e",
            expression("kg CO"[2]*"e/yr per +1 h/day"),
            drop = "placebo_rent",
            file_out = "pres_decomp_relabeled.png")

# SEK: drop rows duplicating the composites (rent==placebo_rent, internet_tele==digital)
make_forest("sek_table.csv", "_kr",
            "SEK/yr per +1 h/day",
            drop = c("top_rent", "top_internet_tele"),
            file_out = "pres_sek_relabeled.png")

# Slide 7: composites + placebo only, rent dropped
make_forest("decomp_table.csv", "_co2e",
            expression("kg CO"[2]*"e/yr per +1 h/day"),
            keep = c("transport", "ecom", "digital", "vehicles", "placebo_insurance"),
            file_out = "pres_decomp_composites.png", height = 3.4)

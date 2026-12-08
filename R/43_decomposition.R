library(data.table)
library(sandwich)
library(lmtest)
library(ggplot2)

source("05_labels.R")

# Estimate the M5 emissions slope for each hypothesis group, total emissions, and the ten largest emissions categories.
cat_annual = annualise(monthly_co2e, "co2e")
targets = decomp_targets(cat_annual, list(
  transport = transport_co2e, ecom = ecom_co2e, digital = digital_co2e,
  placebo_insurance = placebo_co2e, vehicles = vehicles_co2e))

base = control_data[, .(aid, age, gender, income, income_scb, income_bank, density,
  index, hh_size, children, education, major_city)]

res = rbindlist(lapply(names(targets), function(nm) {
  cats = targets[[nm]]
  yy = group_annual(cat_annual, cats)
  d = base[yy, on = "aid", nomatch = 0]
  m = lm(form0, d)
  ct = coeftest(m, vcov. = vcovHC(m, type = "HC3"))
  e = ct["index", ]
  data.table(cat = nm, n = nobs(m), df = df.residual(m), mean = mean(d$y),
    per_sd = e[["Estimate"]], pct_of_mean = 100 * e[["Estimate"]] / mean(d$y),
    se = e[["Std. Error"]], p = e[["Pr(>|t|)"]],
    per_hour = e[["Estimate"]] / h_per_sd, se_hour = e[["Std. Error"]] / h_per_sd)
}))
res[, `:=`(lo = per_sd - 1.96 * se, hi = per_sd + 1.96 * se,
  lo_hour = per_hour - 1.96 * se_hour, hi_hour = per_hour + 1.96 * se_hour)]
setorder(res, per_sd)
fwrite(res, file.path(out_dir, "decomp_table.csv"))

ggsave(file.path(out_dir, "decomp_forest.png"),
  forest_plot(res[, .(label = fulllab(cat), est = per_sd, lo = lo, hi = hi)],
    "kg CO2e per index SD (HC3 95% CI, M5 controls)",
    "Decomposition: groups + top-10 (annual CO2e)",
    point_col = ifelse(res$p < 0.05, "steelblue", "grey50")),
  width = 8.33, height = 5.83, dpi = 120)

bar_chart = function(d, xlab, title) {
  d = copy(d)
  d$label = factor(d$label, levels = d$label)
  ggplot(d, aes(x = value, y = label)) +
    geom_col(fill = "steelblue") +
    labs(x = xlab, y = NULL, title = title) +
    theme_minimal()
}

wf = res[cat %in% c("transport", "ecom", "digital", "placebo_insurance", "vehicles")]
ggsave(file.path(out_dir, "waterfall.png"),
  bar_chart(wf[, .(label = fulllab(cat), value = per_sd)],
      "kg CO2e per index SD", "Contribution per group (M5)") +
    geom_vline(xintercept = 0, color = "black"),
  width = 7.5, height = 5, dpi = 120)

show = c("total", "transport", "ecom", "digital", "placebo_insurance", "vehicles")
d_pres = res[cat %in% show]
ggsave(file.path(out_dir, "pres_decomp.png"),
  forest_plot(d_pres[, .(label = unname(grouplab[cat]), est = per_sd, lo = lo, hi = hi)],
    "kg CO2e per index SD", "Decomposition: where is the gradient?",
    point_col = ifelse(d_pres$p < 0.05, "#1f4e79", "grey60"), ci_col = "grey40",
    ci_lwd = 1.6, point_size = 3, base_size = 14),
  width = 8, height = 4.67, dpi = 150)

# Estimate the M5 spending slope in SEK for each hypothesis group, total spending, and the ten largest spending categories.
kr_annual = annualise(monthly_kr[category %notin% excluded_kr], "kr")
targets_kr = decomp_targets(kr_annual, list(
  transport = transport_kr, ecom = ecom_kr, digital = digital_kr,
  rent = "rent_kr", placebo_insurance = "insurance_kr", vehicles = vehicles_kr))

res_kr = rbindlist(lapply(names(targets_kr), function(nm) {
  cats = targets_kr[[nm]]
  yy = group_annual(kr_annual, cats)
  dd = base[yy, on = "aid", nomatch = 0]
  m = lm(form0, dd)
  ct = coeftest(m, vcov. = vcovHC(m, type = "HC3"))
  e = ct["index", ]
  data.table(cat = nm, n = nobs(m), df = df.residual(m), mean = mean(dd$y),
    per_sd = e[["Estimate"]], se = e[["Std. Error"]], p = e[["Pr(>|t|)"]],
    per_hour = e[["Estimate"]] / h_per_sd, se_hour = e[["Std. Error"]] / h_per_sd)
}))
res_kr[, `:=`(lo = per_sd - 1.96 * se, hi = per_sd + 1.96 * se,
  lo_hour = per_hour - 1.96 * se_hour, hi_hour = per_hour + 1.96 * se_hour)]
setorder(res_kr, per_sd)
fwrite(res_kr, file.path(out_dir, "sek_table.csv"))

ggsave(file.path(out_dir, "sek_forest.png"),
  forest_plot(res_kr[, .(label = fulllab(cat), est = per_sd, lo = lo, hi = hi)],
    "SEK per index SD (HC3 95% CI, M5 controls)",
    "Decomposition in SEK: groups + top-10 (annual spending)",
    point_col = ifelse(res_kr$p < 0.05, "steelblue", "grey50")),
  width = 8.33, height = 5.83, dpi = 120)

# Test equivalence on the insurance placebo using the smaller of 1 percent of the category mean or 10 percent of the expected transport slope.
D_NOCAR = 90.5
K_GAP = 2

pl = fread(file.path(out_dir, "decomp_table.csv"))[cat %in% c("placebo_insurance")]
pl[, delta1 := 0.01 * mean]
pl[, delta2 := 0.10 * D_NOCAR / (K_GAP * h_per_sd)]
pl[, delta := pmin(delta1, delta2)]
pl[, `:=`(t1 = (per_hour + delta) / se_hour, t2 = (delta - per_hour) / se_hour)]
pl[, p_tost := pmax(1 - pt(t1, df), 1 - pt(t2, df))]
pl[, `:=`(lo90 = per_hour - 1.645 * se_hour, hi90 = per_hour + 1.645 * se_hour)]
pl[, pass := abs(lo90) < delta & abs(hi90) < delta]
pl[, feasible := se_hour < delta / 1.645]
pl[, mde80 := (1.96 + 0.84) * se_hour]
pl[, `:=`(mde80_sd = mde80 * h_per_sd, delta_sd = delta * h_per_sd)]
pl[, `:=`(lo90_sd = lo90 * h_per_sd, hi90_sd = hi90 * h_per_sd)]
fwrite(pl, file.path(out_dir, "equivalence_table.csv"))
cat(sprintf("h/SD=%.2f delta2=%.2f\n", h_per_sd, 0.10 * D_NOCAR / (K_GAP * h_per_sd)))
print(pl[, .(cat, mean, per_hour, se_hour, delta, p_tost, pass, feasible)])

fig_eq = pl[, .(label = fulllab(cat), est = per_hour, lo = lo90, hi = hi90,
  delta = delta)]
ggsave(file.path(out_dir, "equivalence_plot.png"),
  forest_plot(fig_eq,
    "kg CO2e per extra hour/day (90% CI, shaded = equivalence bounds)",
    "Placebo equivalence (TOST)", point_col = "#1f4e79", ci_col = "#1f4e79",
    ci_lwd = 1.6, point_size = 3, zero_linetype = "solid") +
    geom_segment(data = fig_eq, aes(x = -delta, xend = delta, y = label,
        yend = label),
      color = "grey40", linetype = "dashed"),
  width = 7.5, height = 4.17, dpi = 120)

# Estimate M5 emissions and spending slopes for the out-of-home social and cultural group and its four component categories.
group_rows = function(annual, cats, unit) {
  targets_sc = c(list(social_cultural = cats), setNames(as.list(cats), cats))
  base_sc = analysis_data[, .(aid, age, gender, income, income_scb, income_bank, density,
    index, hh_size, children, education, major_city)]
  rbindlist(lapply(names(targets_sc), function(nm) {
    d = base_sc[group_annual(annual, targets_sc[[nm]]), on = "aid", nomatch = 0]
    row = fit_row(d, nm, "M5")
    row[, `:=`(unit = unit, lo = per_sd - 1.96 * se, hi = per_sd + 1.96 * se,
      pct_of_mean = 100 * per_sd / mean)]
    row
  }))
}

social_cultural = rbind(
  group_rows(cat_annual, social_co2e, "kg CO2e/yr"),
  group_rows(kr_annual, social_kr, "SEK/yr"))
fwrite(social_cultural, file.path(out_dir, "social_cultural_group.csv"))

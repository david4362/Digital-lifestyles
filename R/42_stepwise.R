library(data.table)
library(sandwich)
library(lmtest)
library(ggplot2)

source("05_labels.R")

# Estimate the total emissions slope across models M0 to M5 for the main 11-item index and the 10-item index without calls.
stepwise_n = data.table(
  sample = "M0-M5 common complete-case sample",
  n_rows = nrow(analysis_data),
  n_aid = uniqueN(analysis_data$aid)
)
fwrite(stepwise_n, file.path(out_dir, "stepwise_sample.csv"))

specs = list(
  M0_bivariate = "co2e ~ index",
  M1_sex_age = "co2e ~ index + gender + age",
  M2_income_educ = "co2e ~ index + gender + age + income + income_scb + income_bank + education",
  M3_household = "co2e ~ index + gender + age + income + income_scb + income_bank + education + hh_size + children",
  M4_density = "co2e ~ index + gender + age + income + income_scb + income_bank + education + hh_size + children + density",
  M5_city = lm_formula)

ladder = function(expo, variant) {
  rbindlist(lapply(names(specs), function(nm) {
    m = lm(as.formula(sub("index", expo, specs[[nm]], fixed = TRUE)), data = analysis_data)
    ct = coeftest(m, vcov. = vcovHC(m, type = "HC3"))
    e = ct[expo, ]
    data.table(index_variant = variant, model = nm, n = nobs(m),
      r2 = summary(m)$r.squared,
      per_sd = e[["Estimate"]], se = e[["Std. Error"]], p = e[["Pr(>|t|)"]],
      per_hour = e[["Estimate"]] / h_per_sd, se_hour = e[["Std. Error"]] / h_per_sd)
  }))
}
stepwise = rbind(
  ladder("index", variantlab[["main"]]),
  ladder("index_nocalls", variantlab[["nocalls"]]))
stepwise[, `:=`(lo_sd = per_sd - 1.96 * se, hi_sd = per_sd + 1.96 * se,
  lo_hour = per_hour - 1.96 * se_hour, hi_hour = per_hour + 1.96 * se_hour)]
setcolorder(stepwise, c("index_variant", "model", "n", "r2", "per_sd", "se", "p",
  "lo_sd", "hi_sd", "per_hour", "se_hour", "lo_hour", "hi_hour"))
fwrite(stepwise, file.path(out_dir, "stepwise_table.csv"))

forest_plot = function(d, xlab, title, point_col = "steelblue", ci_col = "grey40",
    ci_lwd = 0.7, point_size = 2.2, base_size = 11, zero_linetype = "dashed") {
  d = copy(d)
  d$label = factor(d$label, levels = d$label)
  ggplot(d, aes(x = est, y = label)) +
    geom_segment(aes(x = lo, xend = hi), color = rep_len(ci_col, nrow(d)),
      linewidth = ci_lwd) +
    geom_point(color = rep_len(point_col, nrow(d)), size = point_size) +
    geom_vline(xintercept = 0, linetype = zero_linetype, color = "grey") +
    labs(x = xlab, y = NULL, title = title) +
    theme_minimal(base_size = base_size)
}

s = stepwise[index_variant == variantlab[["main"]]]
ggsave(file.path(out_dir, "stepwise_coef.png"),
  forest_plot(s[, .(label = unname(modellab[model]), est = per_sd, lo = lo_sd,
      hi = hi_sd)],
    "kg CO2e per index SD (HC3 95% CI)",
    "Main model: stepwise addition of covariates") +
    labs(caption = sprintf("index SD = %.2f h/day (anchor, see calibration_check.csv)",
      h_per_sd)),
  width = 7.5, height = 5, dpi = 120)

ggsave(file.path(out_dir, "pres_stepwise.png"),
  forest_plot(s[, .(label = unname(modellab[model]), est = per_sd, lo = lo_sd,
      hi = hi_sd)],
    "kg CO2e per index SD", "How does the digital measure respond to covariates?",
    point_col = "#1f4e79", ci_col = "#1f4e79", ci_lwd = 1.6, point_size = 3,
    base_size = 14),
  width = 8, height = 4.67, dpi = 150)

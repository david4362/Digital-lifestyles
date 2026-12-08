library(data.table)
library(sandwich)
library(lmtest)
library(ggplot2)

# Compare the bivariate screen-time regression against specifications that add age, sex, and city controls.
device_city = merge(device_time, control_data[, .(aid, major_city, density)], by = "aid")
dt_lm_city = lm(time ~ index + age + gender + major_city, data = device_city)

r2_row = function(m, name, used) {
  s = summary(m)
  ct = coeftest(m, vcov. = vcovHC(m, type = "HC3"))
  data.table(model = name, used_in_pipeline = used, n = nobs(m), r2 = s$r.squared,
    adj_r2 = s$adj.r.squared, b_index = ct["index", "Estimate"],
    se = ct["index", "Std. Error"], p = ct["index", "Pr(>|t|)"])
}
anchor_check = rbind(
  r2_row(dt_lm, "bivariate", TRUE),
  r2_row(dt_lm_controls, "+sex+age", FALSE),
  r2_row(dt_lm_city, "+major_city", FALSE))
fwrite(anchor_check, file.path(out_dir, "anchor_check.csv"))

# Verify that dividing the per-SD estimate by the screen-time slope matches a direct regression on predicted screen-time hours.
m5 = lm(as.formula(lm_formula), data = analysis_data)
ct5 = coeftest(m5, vcov. = vcovHC(m5, type = "HC3"))["index", ]
m5_hours = lm(as.formula(sub("index", "hours_est", lm_formula, fixed = TRUE)),
  data = analysis_data)
ct5h = coeftest(m5_hours, vcov. = vcovHC(m5_hours, type = "HC3"))["hours_est", ]
sd_raw = sd(analysis_data$index_raw)
b_z = dt_coefs[["index"]]
per_sd = ct5[["Estimate"]]
calibration_check = data.table(
  anchor_model = "bivariate lm(time ~ index), valid E4 reporters with a valid index (see anchor_check.csv)",
  anchor_n = nobs(dt_lm),
  anchor_b_per_index_sd = b_z,
  anchor_se = anchor_check[model == "bivariate", se],
  anchor_r2 = anchor_check[model == "bivariate", r2],
  index_sd_analysis = sd(analysis_data$index),
  index_sd_anchor_sample = sd(device_time$index),
  index_raw_sd_analysis = sd_raw,
  anchor_b_per_raw_unit = b_z / sd_raw,
  hours_per_index_sd = (b_z / sd_raw) * sd_raw,
  m5_per_raw_unit = per_sd / sd_raw,
  m5_per_index_sd = per_sd,
  m5_per_hour_derived = per_sd / h_per_sd,
  m5_per_hour_direct = ct5h[["Estimate"]])
calibration_check[, check_hours_per_sd :=
  abs(hours_per_index_sd - anchor_b_per_index_sd) < 1e-10]
calibration_check[, check_m5_per_sd :=
  abs(m5_per_raw_unit * index_raw_sd_analysis - m5_per_index_sd) < 1e-10]
calibration_check[, check_per_hour :=
  abs(m5_per_hour_derived - m5_per_hour_direct) < 1e-8]
fwrite(calibration_check, file.path(out_dir, "calibration_check.csv"))
cat(sprintf("anchor b=%.3f h/index SD (n=%d, R2=%.3f) | M5=%.1f kg/SD, %.1f kg/h (derived) vs %.1f (direct)\n",
  b_z, nobs(dt_lm), anchor_check[model == "bivariate", r2],
  per_sd, calibration_check$m5_per_hour_derived, calibration_check$m5_per_hour_direct))

scatter_fit = function(d, xlab, ylab, title) {
  ggplot(d, aes(x = x, y = y)) +
    geom_point(color = rgb(0, 0, 0, 0.25), size = 1.5) +
    geom_smooth(method = "lm", se = FALSE, color = "red", linewidth = 1) +
    labs(x = xlab, y = ylab, title = title) +
    theme_minimal()
}

ggsave(file.path(out_dir, "anchor_plot.png"),
  scatter_fit(device_time[, .(x = index, y = time)],
    "Digital index (z, pre-registered minus e-commerce items)",
    "Screen time (hours/day, E4)",
    sprintf("Anchor: E4 vs index (R2=%.2f, b=%.2f h per index SD)",
      anchor_check$r2[1], b_z)),
  width = 7.5, height = 5, dpi = 120)

# Summarize the distribution, hour-heaping, and index correlations of the E4 screen-time reports.
parsed = screen_raw[!is.na(time)]
m_e4 = lm(sub("index", "time", lm_formula, fixed = TRUE), data = e4_data)
ct_e4 = coeftest(m_e4, vcov. = vcovHC(m_e4, type = "HC3"))["time", ]

e4_diagnostics = rbind(
  data.table(check = "E4 mean (hours/day, valid reports)", value = mean(screen_valid$time),
    n = nrow(screen_valid), note = "screen_time: parsed h:mm, 0-18 h/day rule applied"),
  data.table(check = "E4 median (hours/day)", value = median(screen_valid$time),
    n = nrow(screen_valid), note = ""),
  data.table(check = "E4 SD (hours/day)", value = sd(screen_valid$time),
    n = nrow(screen_valid), note = ""),
  data.table(check = "E4 95th percentile (hours/day)", value = unname(quantile(screen_valid$time, .95)),
    n = nrow(screen_valid), note = ""),
  data.table(check = "E4 vs main index: anchor slope b (hours per index SD)",
    value = b_z, n = nobs(dt_lm),
    note = "bivariate lm(time ~ index) on valid E4 reporters with a valid index; see anchor_check.csv / calibration_check.csv"),
  data.table(check = "E4 vs main index: HC3 SE of b", value = anchor_check[model == "bivariate", se],
    n = nobs(dt_lm), note = ""),
  data.table(check = "E4 vs main index: anchor R2", value = anchor_check[model == "bivariate", r2],
    n = nobs(dt_lm), note = "weak anchor: per-SD is the headline scale, per-hour is derived"),
  data.table(check = "E4 vs main index: anchor p", value = anchor_check[model == "bivariate", p],
    n = nobs(dt_lm), note = ""),
  data.table(check = "Pearson r, E4 vs main index", value = cor(device_time$time, device_time$index),
    n = nrow(device_time), note = "sqrt of the bivariate anchor R2"),
  data.table(check = "Pearson r, E4 vs age", value = cor(device_time$time, device_time$age, use = "complete.obs"),
    n = sum(!is.na(device_time$time) & !is.na(device_time$age)), note = "younger report more screen time if negative"),
  data.table(check = "Share of reports with minutes == 0 (h:mm heaping)",
    value = mean(screen_valid$minutes == 0), n = nrow(screen_valid), note = "transcription heaping at whole hours"),
  data.table(check = "Share of reports with minutes in {0, 30}",
    value = mean(screen_valid$minutes %in% c(0, 30)), n = nrow(screen_valid), note = ""),
  data.table(check = "Share of reports with minutes in {15, 30, 45}",
    value = mean(screen_valid$minutes %in% c(15, 30, 45)), n = nrow(screen_valid), note = ""),
  data.table(check = "Share reporting exactly 18:00",
    value = mean(screen_valid$hours == 18 & screen_valid$minutes == 0), n = nrow(screen_valid),
    note = "reports at the plausibility cap"),
  data.table(check = "N reports dropped by the > 18 h/day rule",
    value = parsed[, sum(time > 18 | time < 0, na.rm = TRUE)], n = nrow(parsed), note = ""),
  data.table(check = "N endline respondents with parsed h:mm",
    value = nrow(parsed), n = nrow(screen_raw), note = "opt-outs (not activated / skipped) have no h:mm text"),
  data.table(check = "E4 vs total CO2e, M5 slope (kg per measured hour)",
    value = ct_e4[["Estimate"]], n = nobs(m_e4),
    note = "same model as the E4_M5_city row of e4_rq1_robustness.csv; difference vs the index tested in e4_index_test.csv")
)
fwrite(e4_diagnostics, file.path(out_dir, "e4_diagnostics.csv"))

e4_batt = screen_time[item_battery, on = "aid", nomatch = 0]
e4_item_correlations = rbindlist(lapply(q11_cols, function(cn) {
  data.table(item = cn, r = cor(e4_batt$time, e4_batt[[cn]], use = "complete.obs"),
    n = sum(!is.na(e4_batt$time) & !is.na(e4_batt[[cn]])))
}))
e4_item_correlations[, in_main_index := item %in% index_main_items]
setorder(e4_item_correlations, -r)
fwrite(e4_item_correlations, file.path(out_dir, "e4_item_correlations.csv"))

library(data.table)
library(sandwich)
library(lmtest)

source("05_labels.R")

# Compare M5 emissions slopes across index variants that change the sample used to standardize items, include all 13 items, or drop calls.
run_variant = function(d, index_variant, label) {
  d = copy(d)
  d[, index_variant := as.vector(scale(index_variant))]
  m = lm(sub("index", "index_variant", lm_formula, fixed = TRUE), data = d)
  ct = coeftest(m, vcov. = vcovHC(m, type = "HC3"))["index_variant", ]
  data.table(variant = label, n = nobs(m),
    per_sd = ct[["Estimate"]], se = ct[["Std. Error"]], p = ct[["Pr(>|t|)"]])
}

base_row = run_variant(analysis_data, analysis_data$index, variantlab[["main"]])

mu_gate = unlist(answered_survey[, lapply(.SD, mean, na.rm = TRUE), .SDcols = index_main_items])
sd_gate = unlist(answered_survey[, lapply(.SD, sd, na.rm = TRUE), .SDcols = index_main_items])
zb = copy(item_battery[aid %in% analysis_data$aid])
zb[, (index_main_items) := Map(function(x, m, s) (x - m) / s,
  .SD, mu_gate, sd_gate), .SDcols = index_main_items]
zb[, index_b := rowMeans(.SD, na.rm = TRUE), .SDcols = index_main_items]
d_b = zb[, .(aid, index_b)][analysis_data, on = "aid"]
b_row = run_variant(d_b, d_b$index_b, "Items z-scaled on the battery sample")

n13 = rowSums(!is.na(analysis_data[, ..q11_cols]))
d13 = copy(analysis_data)
d13[, index_13 := fifelse(n13 >= length(q11_cols) - battery_tol,
  rowMeans(.SD, na.rm = TRUE), NA_real_), .SDcols = q11_cols]
row_13 = run_variant(d13, d13$index_13,
  "All 13 items incl. e-commerce & online selling (>= 10 of 13)")

nocalls_row = run_variant(analysis_data, analysis_data$index_nocalls, variantlab[["nocalls"]])

index_variants = rbind(base_row, b_row, row_13, nocalls_row)
index_variants[, `:=`(lo = per_sd - 1.96 * se, hi = per_sd + 1.96 * se)]
fwrite(index_variants, file.path(out_dir, "index_variants.csv"))

# Compare M5 emissions slopes for the device-use half, the activity half, and the first principal component of the main index items.
d = copy(analysis_data)
d[, index_device := rowMeans(.SD, na.rm = TRUE), .SDcols = index_device_items]
d[, index_activity := rowMeans(.SD, na.rm = TRUE), .SDcols = index_activity_items]

pc_items = as.matrix(d[, ..index_main_items])
pc_ok = complete.cases(pc_items)
pc = prcomp(pc_items[pc_ok, ], center = FALSE, scale. = FALSE)
d[, index_pc1 := NA_real_]
d[pc_ok, index_pc1 := pc$x[, 1]]
if (cor(d$index_pc1, d$index, use = "complete.obs") < 0) d[, index_pc1 := -index_pc1]

index_weightings = rbind(
  run_variant(d, d$index_device, "Device-use half (5 items)"),
  run_variant(d, d$index_activity, "Digital-activity half (6 items)"),
  run_variant(d, d$index_pc1, "First principal component (complete items)")
)
index_weightings[, `:=`(lo = per_sd - 1.96 * se, hi = per_sd + 1.96 * se)]
fwrite(index_weightings, file.path(out_dir, "index_weightings.csv"))

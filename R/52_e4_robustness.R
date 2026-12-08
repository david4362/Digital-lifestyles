library(data.table)
library(sandwich)
library(lmtest)

# Compare per-hour emissions slopes from measured E4 screen time against predicted screen-time hours on the E4 subsample.
e4_specs = list(
  E4_M0_bivariate = "co2e ~ time",
  E4_M1_sex_age = "co2e ~ time + gender + age",
  E4_M2_income_educ = "co2e ~ time + gender + age + income + income_scb + income_bank + education",
  E4_M3_household = "co2e ~ time + gender + age + income + income_scb + income_bank + education + hh_size + children",
  E4_M4_density = "co2e ~ time + gender + age + income + income_scb + income_bank + education + hh_size + children + density",
  E4_M5_city = sub("index", "time", lm_formula, fixed = TRUE),
  Index_same_E4_M0_bivariate = "co2e ~ hours_est",
  Index_same_E4_M1_sex_age = "co2e ~ hours_est + gender + age",
  Index_same_E4_M2_income_educ = "co2e ~ hours_est + gender + age + income + income_scb + income_bank + education",
  Index_same_E4_M3_household = "co2e ~ hours_est + gender + age + income + income_scb + income_bank + education + hh_size + children",
  Index_same_E4_M4_density = "co2e ~ hours_est + gender + age + income + income_scb + income_bank + education + hh_size + children + density",
  Index_same_E4_M5_city = sub("index", "hours_est", lm_formula, fixed = TRUE)
)

rq1_e4 = rbindlist(lapply(names(e4_specs), function(nm) {
  m = lm(as.formula(e4_specs[[nm]]), data = e4_data)
  ct = coeftest(m, vcov. = vcovHC(m, type = "HC3"))
  exposure = if (grepl("^E4_", nm)) "E4 screen time" else "Index, same E4 sample"
  variable = if (grepl("^E4_", nm)) "time" else "hours_est"
  e = ct[variable, ]
  data.table(
    model = nm,
    exposure = exposure,
    n = nobs(m),
    r2 = summary(m)$r.squared,
    per_hour = e[["Estimate"]],
    se = e[["Std. Error"]],
    p = e[["Pr(>|t|)"]]
  )
}))
rq1_e4[, `:=`(lo = per_hour - 1.96 * se, hi = per_hour + 1.96 * se)]
fwrite(rq1_e4, file.path(out_dir, "e4_rq1_robustness.csv"))

cat_annual = annualise(monthly_co2e, "co2e")
targets = decomp_targets(cat_annual, list(
  transport = transport_co2e, ecom = ecom_co2e, digital = digital_co2e,
  placebo_insurance = placebo_co2e, vehicles = vehicles_co2e))

base = e4_data[, .(aid, age, gender, income, income_scb, income_bank,
  density, time, hours_est, hh_size, children, education, major_city)]
form_e4 = sub("^co2e", "y", sub("index", "time", lm_formula, fixed = TRUE))
form_index = sub("^co2e", "y", sub("index", "hours_est", lm_formula, fixed = TRUE))

rq2_e4 = rbindlist(lapply(names(targets), function(nm) {
  cats = targets[[nm]]
  yy = group_annual(cat_annual, cats)
  d = base[yy, on = "aid", nomatch = 0]

  e4_model = lm(as.formula(form_e4), data = d)
  e4_ct = coeftest(e4_model, vcov. = vcovHC(e4_model, type = "HC3"))["time", ]
  index_model = lm(as.formula(form_index), data = d)
  index_ct = coeftest(index_model, vcov. = vcovHC(index_model, type = "HC3"))["hours_est", ]

  data.table(
    cat = nm,
    n_e4 = nobs(e4_model),
    per_hour_e4 = e4_ct[["Estimate"]],
    se_e4 = e4_ct[["Std. Error"]],
    p_e4 = e4_ct[["Pr(>|t|)"]],
    n_index_same_e4 = nobs(index_model),
    per_hour_index_same_e4 = index_ct[["Estimate"]],
    se_index_same_e4 = index_ct[["Std. Error"]],
    p_index_same_e4 = index_ct[["Pr(>|t|)"]]
  )
}))
rq2_e4[, `:=`(
  lo_e4 = per_hour_e4 - 1.96 * se_e4,
  hi_e4 = per_hour_e4 + 1.96 * se_e4,
  lo_index_same_e4 = per_hour_index_same_e4 - 1.96 * se_index_same_e4,
  hi_index_same_e4 = per_hour_index_same_e4 + 1.96 * se_index_same_e4
)]
fwrite(rq2_e4, file.path(out_dir, "e4_rq2_robustness.csv"))

# Compare the standardized digital index and standardized E4 screen time in separate and joint M5 models on the E4 subsample.
e4 = copy(e4_data)
e4[, z_index := as.vector(scale(index))]
e4[, z_time := as.vector(scale(time))]

m_index = lm(sub("index", "z_index", lm_formula, fixed = TRUE), data = e4)
m_time = lm(sub("index", "z_time", lm_formula, fixed = TRUE), data = e4)
ct_index = coeftest(m_index, vcov. = vcovHC(m_index, type = "HC3"))["z_index", ]
ct_time = coeftest(m_time, vcov. = vcovHC(m_time, type = "HC3"))["z_time", ]

m_joint = lm(sub("index", "z_index + z_time", lm_formula, fixed = TRUE), data = e4)
ct_joint = coeftest(m_joint, vcov. = vcovHC(m_joint, type = "HC3"))
V = vcovHC(m_joint, type = "HC3")[c("z_index", "z_time"), c("z_index", "z_time")]
b = coef(m_joint)[c("z_index", "z_time")]
diff = unname(b["z_index"] - b["z_time"])
se_diff = unname(sqrt(V[1, 1] + V[2, 2] - 2 * V[1, 2]))
p_diff = 2 * pnorm(-abs(diff / se_diff))

e4_index_test = rbind(
  data.table(specification = "Separate M5", exposure = "Index (per SD)",
    estimate = ct_index[["Estimate"]], se = ct_index[["Std. Error"]],
    p = ct_index[["Pr(>|t|)"]]),
  data.table(specification = "Separate M5", exposure = "E4 screen time (per SD)",
    estimate = ct_time[["Estimate"]], se = ct_time[["Std. Error"]],
    p = ct_time[["Pr(>|t|)"]]),
  data.table(specification = "Joint M5", exposure = "Index (per SD)",
    estimate = ct_joint["z_index", "Estimate"], se = ct_joint["z_index", "Std. Error"],
    p = ct_joint["z_index", "Pr(>|t|)"]),
  data.table(specification = "Joint M5", exposure = "E4 screen time (per SD)",
    estimate = ct_joint["z_time", "Estimate"], se = ct_joint["z_time", "Std. Error"],
    p = ct_joint["z_time", "Pr(>|t|)"]),
  data.table(specification = "Joint M5", exposure = "Difference (index - E4)",
    estimate = diff, se = se_diff, p = p_diff)
)
e4_index_test[, n := nobs(m_joint)]
e4_index_test[, `:=`(lo = estimate - 1.96 * se, hi = estimate + 1.96 * se)]
fwrite(e4_index_test, file.path(out_dir, "e4_index_test.csv"))

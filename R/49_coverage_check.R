library(data.table)
library(sandwich)
library(lmtest)
library(ggplot2)

# Estimate M5 associations of the digital index with observed annual spending, register disposable income in SEK, and connected bank accounts.
cov_data = users_latest[, .(aid, bank_accounts = `nr-of-bank-accounts`)][
  analysis_data, on = "aid"]
cov_data = person_coverage[, .(aid, n_months, observed_annual_spending)][
  cov_data, on = "aid"]
cov_data = scb[, .(aid, register_income = DispInk04 * 100)][cov_data, on = "aid"]

coverage_specs = list(
  observed_annual_spending = as.formula(
    sub("^co2e", "observed_annual_spending", lm_formula)),
  register_income = as.formula(
    sub("^co2e", "register_income", lm_formula)),
  bank_accounts = as.formula(
    sub("^co2e", "bank_accounts", lm_formula))
)

coverage_results = rbindlist(lapply(names(coverage_specs), function(outcome) {
  m = lm(coverage_specs[[outcome]], data = cov_data)
  ct = coeftest(m, vcov. = vcovHC(m, type = "HC3"))
  e = ct["index", ]
  data.table(
    outcome = outcome,
    n = nobs(m),
    mean = mean(cov_data[[outcome]]),
    per_sd = e[["Estimate"]],
    se = e[["Std. Error"]],
    p = e[["Pr(>|t|)"]],
    per_hour = e[["Estimate"]] / h_per_sd
  )
}))
coverage_results[, se_hour := se / h_per_sd]
coverage_results[, `:=`(
  lo = per_sd - 1.96 * se,
  hi = per_sd + 1.96 * se,
  lo_hour = per_hour - 1.96 * se_hour,
  hi_hour = per_hour + 1.96 * se_hour
)]
fwrite(coverage_results, file.path(out_dir, "coverage_check.csv"))

ggsave(file.path(out_dir, "coverage_accounts.png"),
  scatter_fit(cov_data[, .(x = hours_est, y = bank_accounts)],
    "Anchored digital measure (hours/day)", "Number of connected bank accounts",
    "Connected bank accounts and digital intensity"),
  width = 7.5, height = 5, dpi = 120)

# Re-estimate the M5 emissions slope on participants who have at least 6 or at least 12 valid spending months.
coverage_robustness = rbindlist(lapply(c(6, 12), function(min_obs) {
  d = cov_data[n_months >= min_obs]
  m = lm(lm_formula, data = d)
  ct = coeftest(m, vcov. = vcovHC(m, type = "HC3"))["index", ]
  data.table(
    restriction = paste0(">= ", min_obs, " observed months"),
    n = nobs(m),
    mean_months = mean(d$n_months),
    per_sd = ct[["Estimate"]],
    se = ct[["Std. Error"]],
    p = ct[["Pr(>|t|)"]],
    per_hour = ct[["Estimate"]] / h_per_sd)
}))
coverage_robustness[, se_hour := se / h_per_sd]
coverage_robustness[, `:=`(lo = per_sd - 1.96 * se, hi = per_sd + 1.96 * se,
  lo_hour = per_hour - 1.96 * se_hour, hi_hour = per_hour + 1.96 * se_hour)]
fwrite(coverage_robustness, file.path(out_dir, "coverage_robustness.csv"))

# Test whether the number of connected bank accounts or the ratio of observed spending to register income accounts for the M5 emissions slope.
cov_data[, account_group := fcase(
  bank_accounts == 1, "1", bank_accounts == 2, "2", bank_accounts == 3, "3",
  bank_accounts >= 4, "4+")]
cov_data[, spending_income := fifelse(register_income > 0,
  observed_annual_spending / register_income, NA_real_)]
cov_data[, co2e_income := fifelse(register_income > 0,
  co2e / (register_income / 1e5), NA_real_)]

account_groups_desc = cov_data[, .(n = .N, share = .N / nrow(cov_data),
  mean_index = mean(index), mean_n_months = mean(n_months),
  mean_bank_accounts = mean(bank_accounts), mean_co2e = mean(co2e),
  mean_observed_annual_spending = mean(observed_annual_spending),
  mean_register_income = mean(register_income),
  n_income_positive = sum(register_income > 0),
  mean_spending_income = mean(spending_income, na.rm = TRUE)), by = account_group]
setorder(account_groups_desc, account_group)
fwrite(account_groups_desc, file.path(out_dir, "account_groups_desc.csv"))

account_row = function(d, form, analysis, outcome, spec, ref) {
  m = lm(form, data = d)
  ct = coeftest(m, vcov. = vcovHC(m, type = "HC3"))["index", ]
  est = ct[["Estimate"]]
  se = ct[["Std. Error"]]
  data.table(analysis = analysis, outcome = outcome, spec = spec, n = nobs(m),
    per_sd = est, se = se, p = ct[["Pr(>|t|)"]],
    lo = est - 1.96 * se, hi = est + 1.96 * se,
    per_hour = est / h_per_sd, se_hour = se / h_per_sd,
    pct_change_vs_reference = 100 * (est - ref) / ref)
}

ref_co2e = coef(lm(as.formula(lm_formula), data = analysis_data))[["index"]]
ref_spending = coef(lm(as.formula(sub("^co2e", "spending_income", lm_formula)),
  data = cov_data))[["index"]]
ref_co2e_income = coef(lm(as.formula(sub("^co2e", "co2e_income", lm_formula)),
  data = cov_data))[["index"]]

account_strata = rbindlist(lapply(c("1", "2", "3", "4+"), function(g) {
  d = cov_data[account_group == g]
  lab = if (g == "4+") "M5, 4+ accounts" else paste0("M5, exactly ", g, " account", if (g != "1") "s")
  account_row(d, lm_formula, "Account strata", "total CO2e", lab, ref_co2e)
}))

band_row = function(lo, hi) {
  d = cov_data[!is.na(spending_income) & spending_income >= lo & spending_income <= hi]
  account_row(d, lm_formula, "Spending-plausible sample", "total CO2e",
    paste0("M5, observed spending ", lo * 100, "-", hi * 100, "% of register income"),
    ref_co2e)
}

account_coverage = rbind(
  account_row(analysis_data, lm_formula, "Reference", "total CO2e",
    "M5 (reference)", ref_co2e),
  account_row(cov_data, update(as.formula(lm_formula), . ~ . + bank_accounts),
    "Account control", "total CO2e", "M5 + bank accounts (linear)", ref_co2e),
  account_row(cov_data, update(as.formula(lm_formula), . ~ . + factor(account_group)),
    "Account control", "total CO2e", "M5 + account-group fixed effects (1/2/3/4+)", ref_co2e),
  account_strata,
  account_row(cov_data, sub("^co2e", "spending_income", lm_formula),
    "Income-normalised outcome", "observed spending / register income",
    "M5, income > 0 (reference for ratio outcomes)", ref_spending),
  account_row(cov_data, sub("^co2e", "co2e_income", lm_formula),
    "Income-normalised outcome", "total CO2e / register income (kg per 100k SEK)",
    "M5, income > 0 (reference for ratio outcomes)", ref_co2e_income),
  band_row(0.5, 1.5),
  band_row(0.25, 2))
fwrite(account_coverage, file.path(out_dir, "account_coverage.csv"))

s = account_coverage[analysis == "Account strata"]
ggsave(file.path(out_dir, "account_coverage.png"),
  forest_plot(s[, .(label = paste0(spec, " (n=", n, ")"), est = per_sd, lo = lo,
      hi = hi)],
    "kg CO2e per index SD (HC3 95% CI)",
    "M5 gradient by number of connected accounts") +
    geom_vline(xintercept = account_coverage[spec == "M5 (reference)", per_sd],
      linetype = "dashed", color = "grey"),
  width = 7.5, height = 5, dpi = 120)

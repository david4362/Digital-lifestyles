library(data.table)
library(sandwich)
library(lmtest)

# Estimate M5 associations of the digital index with endline work from home, overtime, financial strain, and buy-now-pay-later use.
e1_data = analysis_data[endline_latest[, .(
  aid,
  work_home = F88_2,
  overtime = F88_3,
  unaffordable = F88_10,
  bnpl = F88_19
)], on = "aid", nomatch = 0]

e1_data[, `:=`(
  work_home_ever = as.integer(work_home > 1),
  overtime_ever = as.integer(overtime > 1),
  unaffordable_ever = as.integer(unaffordable > 1),
  bnpl_ever = as.integer(bnpl > 1)
)]

e1_outcomes = c(
  "work_home", "overtime", "unaffordable", "bnpl",
  "work_home_ever", "overtime_ever", "unaffordable_ever", "bnpl_ever"
)

e1_index = rbindlist(lapply(e1_outcomes, function(outcome) {
  m = lm(as.formula(sub("^co2e", outcome, lm_formula)), data = e1_data)
  ct = coeftest(m, vcov. = vcovHC(m, type = "HC3"))["index", ]
  data.table(
    outcome = outcome,
    n = nobs(m),
    per_sd = ct[["Estimate"]],
    se = ct[["Std. Error"]],
    p = ct[["Pr(>|t|)"]],
    per_hour = ct[["Estimate"]] / h_per_sd
  )
}))
e1_index[, `:=`(lo = per_sd - 1.96 * se, hi = per_sd + 1.96 * se)]
fwrite(e1_index, file.path(out_dir, "e1_index_outcomes.csv"))

# Compare the transport emissions slope with and without controlling for work from home on the same participants.
cat_annual = annualise(monthly_co2e, "co2e")
transport_annual = group_annual(cat_annual, transport_co2e)
setnames(transport_annual, "y", "transport_co2e")
transport_data = e1_data[transport_annual, on = "aid", nomatch = 0][!is.na(work_home)]

transport_formula = as.formula(sub("^co2e", "transport_co2e", lm_formula))
transport_without_work = lm(transport_formula, data = transport_data)
transport_with_work = lm(update(transport_formula, . ~ . + work_home), data = transport_data)

ct_without = coeftest(transport_without_work, vcov. = vcovHC(transport_without_work, type = "HC3"))["index", ]
ct_with = coeftest(transport_with_work, vcov. = vcovHC(transport_with_work, type = "HC3"))["index", ]

transport_results = rbind(
  data.table(
    specification = "Without work from home",
    n = nobs(transport_without_work),
    per_sd = ct_without[["Estimate"]],
    se = ct_without[["Std. Error"]],
    p = ct_without[["Pr(>|t|)"]],
    per_hour = ct_without[["Estimate"]] / h_per_sd
  ),
  data.table(
    specification = "With work from home",
    n = nobs(transport_with_work),
    per_sd = ct_with[["Estimate"]],
    se = ct_with[["Std. Error"]],
    p = ct_with[["Pr(>|t|)"]],
    per_hour = ct_with[["Estimate"]] / h_per_sd
  )
)
transport_results[, `:=`(lo = per_sd - 1.96 * se, hi = per_sd + 1.96 * se)]
fwrite(transport_results, file.path(out_dir, "e1_transport_work_home.csv"))

# Compare the e-commerce share slope with and without controlling for financial strain and buy-now-pay-later use on the same participants.
co2e_wide = cat_annual[category %in% ecom_co2e, .(ecom = sum(y, na.rm = TRUE)), by = aid][
  cat_annual[, .(total = sum(y, na.rm = TRUE)), by = aid], on = "aid"]
co2e_wide[, share_co2e := ecom / total]

kr_annual = annualise(monthly_kr[category %notin% excluded_kr], "kr")
kr_wide = kr_annual[category %in% ecom_kr, .(ecom = sum(y, na.rm = TRUE)), by = aid][
  kr_annual[, .(total = sum(y, na.rm = TRUE)), by = aid], on = "aid"]
kr_wide[, share_kr := ecom / total]

share_data = e1_data[co2e_wide[, .(aid, share_co2e)], on = "aid", nomatch = 0]
share_data = share_data[kr_wide[, .(aid, share_kr)], on = "aid", nomatch = 0]
share_data = share_data[!is.na(unaffordable) & !is.na(bnpl)]

share_results = rbindlist(lapply(c("share_co2e", "share_kr"), function(outcome) {
  formula_without = as.formula(sub("^co2e", outcome, lm_formula))
  formula_with = update(formula_without, . ~ . + unaffordable + bnpl)
  model_without = lm(formula_without, data = share_data)
  model_with = lm(formula_with, data = share_data)
  ct_without = coeftest(model_without, vcov. = vcovHC(model_without, type = "HC3"))["index", ]
  ct_with = coeftest(model_with, vcov. = vcovHC(model_with, type = "HC3"))["index", ]

  rbind(
    data.table(
      outcome = outcome,
      specification = "Without affordability/BNPL controls",
      n = nobs(model_without),
      per_sd = ct_without[["Estimate"]],
      se = ct_without[["Std. Error"]],
      p = ct_without[["Pr(>|t|)"]],
      per_hour = ct_without[["Estimate"]] / h_per_sd
    ),
    data.table(
      outcome = outcome,
      specification = "With affordability/BNPL controls",
      n = nobs(model_with),
      per_sd = ct_with[["Estimate"]],
      se = ct_with[["Std. Error"]],
      p = ct_with[["Pr(>|t|)"]],
      per_hour = ct_with[["Estimate"]] / h_per_sd
    )
  )
}))
share_results[, `:=`(lo = per_sd - 1.96 * se, hi = per_sd + 1.96 * se)]
fwrite(share_results, file.path(out_dir, "e1_ecommerce_share_controls.csv"))

# Split transport emissions into short-distance ground travel, long-distance travel, and ambiguous categories, and test adjustment for work from home.
base = control_data[, .(aid, age, gender, income, income_scb, income_bank, density,
  index, hh_size, children, education, major_city)]

split_m5 = rbind(
  fit_row(base[group_annual(cat_annual, short_co2e), on = "aid", nomatch = 0], "short", "M5"),
  fit_row(base[group_annual(cat_annual, long_co2e), on = "aid", nomatch = 0], "long", "M5"),
  fit_row(base[group_annual(cat_annual, ambiguous_co2e), on = "aid", nomatch = 0], "ambiguous", "M5"))

e1_wfh = e1_data[!is.na(work_home)]

fit_wfh = function(cats, outcome) {
  d = e1_wfh[group_annual(cat_annual, cats), on = "aid", nomatch = 0]
  m0 = lm(form0, d)
  m1 = lm(update(form0, . ~ . + work_home), d)
  ct0 = coeftest(m0, vcov. = vcovHC(m0, type = "HC3"))["index", ]
  ct1 = coeftest(m1, vcov. = vcovHC(m1, type = "HC3"))["index", ]
  rbind(
    data.table(outcome = outcome, spec = "M5 endline, without WFH", n = nobs(m0),
      mean = mean(d$y), per_sd = ct0[["Estimate"]], se = ct0[["Std. Error"]],
      p = ct0[["Pr(>|t|)"]], per_hour = ct0[["Estimate"]] / h_per_sd),
    data.table(outcome = outcome, spec = "M5 endline, with WFH", n = nobs(m1),
      mean = mean(d$y), per_sd = ct1[["Estimate"]], se = ct1[["Std. Error"]],
      p = ct1[["Pr(>|t|)"]], per_hour = ct1[["Estimate"]] / h_per_sd))
}

split_wfh = rbind(fit_wfh(short_co2e, "short"), fit_wfh(long_co2e, "long"))

transport_split = rbind(split_m5, split_wfh)
transport_split[, `:=`(lo = per_sd - 1.96 * se, hi = per_sd + 1.96 * se)]
fwrite(transport_split, file.path(out_dir, "transport_split.csv"))

# Summarize coverage and means for the baseline commute fields on the analysis sample.
commute_cols = c("profile.field_profile_commute_distance",
  "profile.field_profile_commute_public", "profile.field_profile_commute_bike",
  "profile.field_profile_commute_car")
commute = users_latest[, c("aid", commute_cols), with = FALSE][
  analysis_data[, .(aid)], on = "aid", nomatch = 0]
commute_diag = rbindlist(lapply(commute_cols, function(cn) {
  x = commute[[cn]]
  data.table(field = cn, n = sum(!is.na(x)), share = mean(!is.na(x)),
    mean = mean(x, na.rm = TRUE))
}))
fwrite(commute_diag, file.path(out_dir, "commute_diag.csv"))

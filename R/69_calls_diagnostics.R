library(data.table)
library(sandwich)
library(lmtest)

# Compare the M5 emissions slope for calls across linear, categorical, and spline age specifications.
calls_linear_formula = as.formula(sub("index", "q11b_2", lm_formula, fixed = TRUE))
calls_spline_formula = update(
  calls_linear_formula,
  . ~ . - age + splines::ns(age_years, df = 4)
)

calls_data = copy(analysis_data)
calls_data[, age_band := cut(
  age_years,
  breaks = c(-Inf, 29, 39, 49, 59, 69, Inf),
  labels = c("18-29", "30-39", "40-49", "50-59", "60-69", "70+")
)]
calls_band_formula = update(calls_linear_formula, . ~ . - age + age_band)

calls_models = list(
  "M5 linear age" = lm(calls_linear_formula, data = calls_data),
  "M5 age bands" = lm(calls_band_formula, data = calls_data),
  "M5 natural spline age (4 df)" = lm(calls_spline_formula, data = calls_data)
)

calls_age_specs = rbindlist(lapply(names(calls_models), function(spec) {
  model = calls_models[[spec]]
  ct = coeftest(model, vcov. = vcovHC(model, type = "HC3"))["q11b_2", ]
  data.table(
    specification = spec,
    n = nobs(model),
    r2 = summary(model)$r.squared,
    estimate = ct[["Estimate"]],
    se = ct[["Std. Error"]],
    p = ct[["Pr(>|t|)"]]
  )
}))
calls_age_specs[, `:=`(
  lo = estimate - 1.96 * se,
  hi = estimate + 1.96 * se
)]
fwrite(calls_age_specs, file.path(out_dir, "calls_age_specs.csv"))

calls_age_desc = calls_data[, .(
  n = sum(!is.na(q11b_2)),
  mean_calls_z = mean(q11b_2, na.rm = TRUE),
  sd_calls_z = sd(q11b_2, na.rm = TRUE)
), by = age_band]
fwrite(calls_age_desc, file.path(out_dir, "calls_age_desc.csv"))

# Estimate the M0 to M5 covariate ladder and the joint 11-item model with calls as the exposure.
calls_stepwise = rbindlist(lapply(names(specs), function(spec) {
  model = lm(as.formula(sub("index", "q11b_2", specs[[spec]], fixed = TRUE)),
    data = calls_data)
  ct = coeftest(model, vcov. = vcovHC(model, type = "HC3"))["q11b_2", ]
  data.table(
    model = spec,
    n = nobs(model),
    r2 = summary(model)$r.squared,
    estimate = ct[["Estimate"]],
    se = ct[["Std. Error"]],
    p = ct[["Pr(>|t|)"]]
  )
}))
calls_stepwise[, `:=`(
  lo = estimate - 1.96 * se,
  hi = estimate + 1.96 * se
)]
fwrite(calls_stepwise, file.path(out_dir, "calls_stepwise.csv"))

joint_complete = calls_data[complete.cases(calls_data[, ..index_main_items])]
joint_formula = reformulate(c(index_main_items, covariate_vars), response = "co2e")
joint_model = lm(joint_formula, data = joint_complete)
joint_ct = coeftest(joint_model, vcov. = vcovHC(joint_model, type = "HC3"))

calls_separate_complete = lm(calls_linear_formula, data = joint_complete)
calls_separate_ct = coeftest(
  calls_separate_complete,
  vcov. = vcovHC(calls_separate_complete, type = "HC3")
)["q11b_2", ]

calls_joint_comparison = rbind(
  data.table(
    specification = "Calls separately, complete 11-item sample",
    n = nobs(calls_separate_complete),
    estimate = calls_separate_ct[["Estimate"]],
    se = calls_separate_ct[["Std. Error"]],
    p = calls_separate_ct[["Pr(>|t|)"]]
  ),
  data.table(
    specification = "Calls conditional on other 10 items",
    n = nobs(joint_model),
    estimate = joint_ct["q11b_2", "Estimate"],
    se = joint_ct["q11b_2", "Std. Error"],
    p = joint_ct["q11b_2", "Pr(>|t|)"]
  )
)
calls_joint_comparison[, `:=`(
  lo = estimate - 1.96 * se,
  hi = estimate + 1.96 * se
)]
fwrite(calls_joint_comparison, file.path(out_dir, "calls_joint_comparison.csv"))

joint_items = data.table(
  item = index_main_items,
  estimate = joint_ct[index_main_items, "Estimate"],
  se = joint_ct[index_main_items, "Std. Error"],
  p = joint_ct[index_main_items, "Pr(>|t|)"]
)
joint_items[, `:=`(
  n = nobs(joint_model),
  lo = estimate - 1.96 * se,
  hi = estimate + 1.96 * se,
  p_bh = p.adjust(p, method = "BH")
)]
fwrite(joint_items, file.path(out_dir, "item_level_joint.csv"))

# Decompose the separate and mutually adjusted calls slopes across all leaf categories so that the leaf slopes sum to the total slope.
cat_annual = annualise(monthly_co2e, "co2e")
leaf_categories = sort(unique(cat_annual$category))
calls_category_targets = c(
  list(
    total = leaf_categories,
    transport = transport_co2e,
    ecom = ecom_co2e,
    digital = digital_co2e,
    restaurant = "restaurant_co2e"
  ),
  setNames(
    as.list(leaf_categories),
    paste0("leaf_", leaf_categories)
  )
)

cat_wide = dcast(cat_annual, aid ~ category, value.var = "y", fill = 0)

calls_category = rbindlist(lapply(names(calls_category_targets), function(outcome) {
  categories = calls_category_targets[[outcome]]
  yy = cat_wide[, .(
    aid,
    y = rowSums(.SD)
  ), .SDcols = categories]
  d = joint_complete[yy, on = "aid", nomatch = 0]

  separate_model = lm(update(calls_linear_formula, y ~ .), data = d)
  separate_ct = coeftest(
    separate_model,
    vcov. = vcovHC(separate_model, type = "HC3")
  )["q11b_2", ]

  conditional_model = lm(update(joint_formula, y ~ .), data = d)
  conditional_ct = coeftest(
    conditional_model,
    vcov. = vcovHC(conditional_model, type = "HC3")
  )["q11b_2", ]

  rbind(
    data.table(
      outcome = outcome,
      specification = "Calls separately",
      n = nobs(separate_model),
      mean = mean(d$y),
      estimate = separate_ct[["Estimate"]],
      se = separate_ct[["Std. Error"]],
      p = separate_ct[["Pr(>|t|)"]]
    ),
    data.table(
      outcome = outcome,
      specification = "Calls conditional on other 10 items",
      n = nobs(conditional_model),
      mean = mean(d$y),
      estimate = conditional_ct[["Estimate"]],
      se = conditional_ct[["Std. Error"]],
      p = conditional_ct[["Pr(>|t|)"]]
    )
  )
}))
calls_category[, scope := fcase(
  outcome == "total", "total",
  startsWith(outcome, "leaf_"), "leaf",
  default = "group"
)]
calls_category[, `:=`(
  lo = estimate - 1.96 * se,
  hi = estimate + 1.96 * se,
  pct_of_mean = 100 * estimate / mean,
  p_bh = p.adjust(p, method = "BH")
), by = .(specification, scope)]
calls_category = calls_category[
  calls_category[outcome == "total", .(
    specification,
    total_estimate = estimate
  )],
  on = "specification"
]
calls_category[, share_of_total_pct := 100 * estimate / total_estimate]
calls_category[, total_estimate := NULL]

setorder(calls_category, scope, specification, estimate)
fwrite(calls_category, file.path(out_dir, "calls_category.csv"))

# Estimate M5 associations of calls with endline work from home and overtime.
calls_e1 = joint_complete[endline_latest[, .(
  aid, work_home = F88_2, overtime = F88_3
)], on = "aid", nomatch = 0]
calls_e1_outcomes = rbindlist(lapply(c("work_home", "overtime"), function(outcome) {
  model = lm(reformulate(c("q11b_2", covariate_vars), response = outcome),
    data = calls_e1)
  ct = coeftest(model, vcov. = vcovHC(model, type = "HC3"))["q11b_2", ]
  data.table(
    outcome = outcome,
    n = nobs(model),
    estimate = ct[["Estimate"]],
    se = ct[["Std. Error"]],
    p = ct[["Pr(>|t|)"]],
    lo = ct[["Estimate"]] - 1.96 * ct[["Std. Error"]],
    hi = ct[["Estimate"]] + 1.96 * ct[["Std. Error"]]
  )
}))
fwrite(calls_e1_outcomes, file.path(out_dir, "calls_e1_outcomes.csv"))

# Estimate M5 associations between calls and endline social activities, and compare the calls emissions slope with and without controlling for out-of-home leisure.
ooh_items = c("library", "sports_event", "culture_event", "dinner_guests",
  "dancing", "exercised", "nature")
calls_e1_soc = analysis_data[endline_latest[, .(
  aid,
  library = F88_4, sports_event = F88_5, culture_event = F88_6,
  dinner_guests = F88_7, dancing = F88_8, exercised = F88_18, nature = F88_21
)], on = "aid", nomatch = 0]
calls_e1_soc = calls_e1_soc[!is.na(q11b_2)]
calls_e1_soc[, ooh_leisure := rowMeans(.SD, na.rm = TRUE), .SDcols = ooh_items]

calls_social_activity_associations = rbindlist(lapply(c(ooh_items, "ooh_leisure"),
  function(outcome) {
    m = lm(as.formula(sub("^co2e", outcome, sub("index", "q11b_2", lm_formula,
      fixed = TRUE))), data = calls_e1_soc)
    ct = coeftest(m, vcov. = vcovHC(m, type = "HC3"))["q11b_2", ]
    data.table(outcome = outcome, n = nobs(m),
      estimate = ct[["Estimate"]], se = ct[["Std. Error"]], p = ct[["Pr(>|t|)"]],
      lo = ct[["Estimate"]] - 1.96 * ct[["Std. Error"]],
      hi = ct[["Estimate"]] + 1.96 * ct[["Std. Error"]])
  }))
fwrite(calls_social_activity_associations,
  file.path(out_dir, "calls_social_activity_associations.csv"))

adj = calls_e1_soc[!is.na(ooh_leisure)]
transport_annual = group_annual(cat_annual, transport_co2e)
setnames(transport_annual, "y", "transport_co2e")
restaurant_annual = group_annual(cat_annual, "restaurant_co2e")
setnames(restaurant_annual, "y", "restaurant_co2e")
adj = transport_annual[adj, on = "aid"]
adj = restaurant_annual[adj, on = "aid"]

fit_calls = function(outcome, specification, extra = NULL) {
  f = sub("^co2e", outcome, sub("index", "q11b_2", lm_formula, fixed = TRUE))
  form = as.formula(f)
  if (!is.null(extra)) form = update(form, as.formula(paste(". ~ . +", extra)))
  m = lm(form, data = adj)
  ct = coeftest(m, vcov. = vcovHC(m, type = "HC3"))
  med = if ("ooh_leisure" %in% rownames(ct)) ct["ooh_leisure", ] else
    c(Estimate = NA_real_, `Std. Error` = NA_real_, `Pr(>|t|)` = NA_real_)
  data.table(outcome = outcome, specification = specification, n = nobs(m),
    per_sd = ct["q11b_2", "Estimate"], se = ct["q11b_2", "Std. Error"],
    p = ct["q11b_2", "Pr(>|t|)"],
    lo = ct["q11b_2", "Estimate"] - 1.96 * ct["q11b_2", "Std. Error"],
    hi = ct["q11b_2", "Estimate"] + 1.96 * ct["q11b_2", "Std. Error"],
    ooh_coef = med[["Estimate"]], ooh_se = med[["Std. Error"]],
    ooh_p = med[["Pr(>|t|)"]])
}

calls_social_activity_adjustment = rbindlist(lapply(
  c("co2e", "transport_co2e", "restaurant_co2e"), function(outcome) {
    rbind(
      fit_calls(outcome, "M5, calls only"),
      fit_calls(outcome, "M5, calls + out-of-home leisure", "ooh_leisure"))
  }))
ref = calls_social_activity_adjustment[specification == "M5, calls only",
  .(outcome, ref_per_sd = per_sd)]
calls_social_activity_adjustment[ref, pct_gradient_shared :=
  (ref_per_sd - per_sd) / ref_per_sd * 100, on = "outcome"]
fwrite(calls_social_activity_adjustment,
  file.path(out_dir, "calls_social_activity_adjustment.csv"))

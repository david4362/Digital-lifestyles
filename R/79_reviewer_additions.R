library(data.table)
library(sandwich)
library(lmtest)

add_model = function(data, outcome, exposure, covariates, label, status) {
  data = droplevels(data[is.finite(data[[outcome]])])
  model = lm(reformulate(c(exposure, covariates), response = outcome), data = data)
  est = review_hc3(model, exposure)
  data.table(label = label, outcome = outcome, exposure = exposure, n = nobs(model),
    estimate = est[["Estimate"]], se = est[["Std. Error"]], p = est[["Pr(>|t|)"]],
    lo = est[["Estimate"]] - 1.96 * est[["Std. Error"]],
    hi = est[["Estimate"]] + 1.96 * est[["Std. Error"]],
    mean_outcome = mean(data[[outcome]], na.rm = TRUE),
    analysis_status = status, model_status = "Fitted")
}

add_item_labels = c(q11_1 = "Computer", q11_2 = "Smartphone", q11_3 = "TV",
  q11_4 = "Game console", q11_5 = "Tablet", q11b_1 = "Streaming",
  q11b_2 = "Calls", q11b_3 = "Social media", q11b_4 = "Information search",
  q11b_5 = "Gaming", q11b_6 = "Digital reading")

# Estimate M5 item slopes in the green-area oversample and test whether positive items replicate in the random frame.
add_soc_cols = c("aid", "co2e", review_covariates, index_main_items)
add_soc = merge(analysis_data[, ..add_soc_cols],
  review_base[, .(aid, stream)], by = "aid", all = FALSE, sort = FALSE)
add_soc = add_soc[complete.cases(add_soc[, c("co2e", review_covariates, index_main_items),
  with = FALSE])]
add_green = add_soc[stream == "Green-area oversample"]
add_random = add_soc[stream == "Random frame"]

add_sociality = rbindlist(lapply(index_main_items, function(item) {
  g = add_model(add_green, "co2e", item, review_covariates, "Green-area oversample",
    "Exploratory cross-stream comparison")
  r = add_model(add_random, "co2e", item, review_covariates, "Random-frame subsample",
    "Exploratory cross-stream comparison")
  data.table(item = item,
    label = add_item_labels[[item]],
    green_n = g$n, green_estimate = g$estimate, green_lo = g$lo, green_hi = g$hi,
    green_p = g$p,
    random_n = r$n, random_estimate = r$estimate, random_lo = r$lo,
    random_hi = r$hi, random_p = r$p)
}))
add_sociality[, selected_in_green := is.finite(green_estimate) &
  green_estimate > 0 & green_p < 0.05]
add_sociality[, confirmed_in_random := selected_in_green &
  is.finite(random_estimate) & random_estimate > 0 & random_p < 0.05]
add_sociality[, analysis_status := "Exploratory cross-stream comparison; not an independent holdout"]
review_write(add_sociality, "review_sociality_split_sample.csv")

# Compare communicative (calls and social media) and solitary (streaming and gaming) composites in the green-area and random-frame streams.
add_std = function(x) (x - mean(x, na.rm = TRUE)) / sd(x, na.rm = TRUE)
add_soc[, communicative := add_std(rowMeans(.SD)), .SDcols = c("q11b_2", "q11b_3")]
add_soc[, solitary := add_std(rowMeans(.SD)), .SDcols = c("q11b_1", "q11b_5")]
add_green_ps = add_soc[stream == "Green-area oversample"]
add_random_ps = add_soc[stream == "Random frame"]
add_composite = rbindlist(list(
  add_model(add_green_ps, "co2e", "communicative", review_covariates,
    "Green-area oversample", "Exploratory communicative composite (calls + social media)"),
  add_model(add_green_ps, "co2e", "solitary", review_covariates,
    "Green-area oversample", "Exploratory solitary composite (streaming + gaming)"),
  add_model(add_random_ps, "co2e", "communicative", review_covariates,
    "Random-frame subsample", "Exploratory communicative composite (calls + social media)"),
  add_model(add_random_ps, "co2e", "solitary", review_covariates,
    "Random-frame subsample", "Exploratory solitary composite (streaming + gaming)"),
  add_model(add_random_ps, "co2e", "communicative", c("solitary", review_covariates),
    "Random frame (mutually adjusted)", "Exploratory composites entered jointly"),
  add_model(add_random_ps, "co2e", "solitary", c("communicative", review_covariates),
    "Random frame (mutually adjusted)", "Exploratory composites entered jointly")
))
add_composite[, analysis_status := "Exploratory cross-stream comparison; not an independent holdout"]
review_write(add_composite, "review_sociality_composite.csv")

# Estimate M5 slopes without income controls for the spending-to-income ratio, the savings proxy, and emissions per 100,000 SEK of income.
add_spend = kr_annual[, .(spend_total = sum(y, na.rm = TRUE)), by = aid]
add_income = review_controls[, .(aid, disp_income = DispInk04 * 100)]
add_fin_cols = c("aid", "co2e", "index", review_covariates)
add_fin = merge(analysis_data[, ..add_fin_cols], add_spend, by = "aid",
  all = FALSE, sort = FALSE)
add_fin = merge(add_fin, add_income, by = "aid", all = FALSE, sort = FALSE)
add_fin = add_fin[is.finite(disp_income) & disp_income > 0]
add_fin[, `:=`(
  spend_income_ratio = spend_total / disp_income,
  savings_proxy = disp_income - spend_total,
  co2e_per_100k_income = co2e / disp_income * 1e5
)]
add_fin_cov = setdiff(review_covariates, c("income", "income_scb", "income_bank"))
add_financial = rbindlist(list(
  add_model(add_fin, "spend_income_ratio", "index", add_fin_cov,
    "M5 excl. income covariates (income > 0)",
    "Reviewer outcome: observed spending / disposable income"),
  add_model(add_fin, "savings_proxy", "index", add_fin_cov,
    "M5 excl. income covariates (income > 0)",
    "Reviewer outcome: disposable income minus observed spending (savings proxy)"),
  add_model(add_fin, "co2e_per_100k_income", "index", add_fin_cov,
    "M5 excl. income covariates (income > 0)",
    "Reviewer outcome: emissions per 100,000 SEK disposable income")
))
review_write(add_financial, "review_financial_outcomes.csv")

# Regress disposable income in SEK on the digital index with and without non-income controls.
add_scale_cols = c("aid", "index", review_covariates)
add_scale = merge(analysis_data[, ..add_scale_cols], add_income, by = "aid",
  all = FALSE, sort = FALSE)
add_scale = add_scale[is.finite(disp_income)]
add_scale_cov = setdiff(review_covariates, c("income", "income_scb", "income_bank"))
add_income_scale = rbind(
  add_model(add_scale, "disp_income", "index", add_scale_cov,
    "Adjusted (M5 excl. income covariates)",
    "Interpretable scale: SEK disposable income per index SD"),
  add_model(add_scale, "disp_income", "index", character(), "Unadjusted",
    "Interpretable scale: SEK disposable income per index SD")
)
review_write(add_income_scale, "review_income_scale.csv")

# Estimate the primary headline and category-group slopes within the random-frame subset.
add_rf_ids = review_base[stream == "Random frame", aid]
add_rf_base = analysis_data[aid %in% add_rf_ids]
add_rf_head = merge(add_rf_base[, c("aid", "co2e", "index", review_covariates),
  with = FALSE], add_spend, by = "aid", all = FALSE, sort = FALSE)
add_random_primary = rbind(
  add_model(add_rf_head, "co2e", "index", review_covariates, "Random frame",
    "Random-frame primary headline"),
  add_model(add_rf_head, "spend_total", "index", review_covariates, "Random frame",
    "Random-frame primary headline")
)
review_write(add_random_primary, "review_random_primary_headline.csv")

add_cat_annual = annualise(monthly_co2e, "co2e")
add_groups = list(transport = transport_co2e, ecom = ecom_co2e,
  digital = digital_co2e, restaurant = "restaurant_co2e")
add_random_decomp = rbindlist(lapply(names(add_groups), function(group) {
  yy = group_annual(add_cat_annual, add_groups[[group]])
  d = merge(add_rf_base[, c("aid", "index", review_covariates), with = FALSE],
    yy, by = "aid", all = FALSE, sort = FALSE)
  row = add_model(d, "y", "index", review_covariates, paste("Random frame:", group),
    "Random-frame primary grouped decomposition")
  row[, `:=`(group = group,
    pct_of_mean = 100 * estimate / mean_outcome)]
  row[]
}))
review_write(add_random_decomp, "review_random_primary_decomposition.csv")

# Estimate communicative and solitary slopes within household and age strata, and test interactions with children and young adulthood.
add80_fit = function(data, response, term, covariates, label, status) {
  data = droplevels(data[is.finite(data[[response]])])
  bad = covariates[vapply(covariates, function(variable) is.factor(data[[variable]]) &&
    nlevels(data[[variable]]) < 2L, logical(1))]
  if (nrow(data) < 50L || length(bad)) {
    return(data.table(label = label, response = response, term = term, n = nrow(data),
      estimate = NA_real_, se = NA_real_, p = NA_real_, lo = NA_real_, hi = NA_real_,
      analysis_status = status, model_status = if (nrow(data) < 50L)
        "Not fit: fewer than 50 observations" else
        paste("Not fit: single-level factor", paste(bad, collapse = ","))))
  }
  model = lm(reformulate(covariates, response = response), data = data)
  ct = coeftest(model, vcov. = vcovHC(model, type = "HC3"))
  hit = grep(term, rownames(ct), value = TRUE, fixed = TRUE)[1]
  if (is.na(hit)) {
    return(data.table(label = label, response = response, term = term, n = nobs(model),
      estimate = NA_real_, se = NA_real_, p = NA_real_, lo = NA_real_, hi = NA_real_,
      analysis_status = status, model_status = "Term not found"))
  }
  e = ct[hit, ]
  data.table(label = label, response = response, term = hit, n = nobs(model),
    estimate = e[["Estimate"]], se = e[["Std. Error"]], p = e[["Pr(>|t|)"]],
    lo = e[["Estimate"]] - 1.96 * e[["Std. Error"]],
    hi = e[["Estimate"]] + 1.96 * e[["Std. Error"]],
    analysis_status = status, model_status = "Fitted")
}

add80_items = c("q11b_1", "q11b_2", "q11b_3", "q11b_5")
add80 = merge(analysis_data[, c("aid", "co2e", review_covariates, add80_items), with = FALSE],
  review_base[, .(aid, age_years)], by = "aid", all = FALSE, sort = FALSE)
add80 = add80[complete.cases(add80[, c("co2e", review_covariates, add80_items), with = FALSE])]
add80[, communicative := add_std(rowMeans(cbind(q11b_2, q11b_3)))]
add80[, solitary := add_std(rowMeans(cbind(q11b_1, q11b_5)))]
add80[, social_media := q11b_3]
add80[, age_band := cut(age_years, breaks = c(-Inf, 29, 44, 64, Inf),
  labels = c("18-29", "30-44", "45-64", "65+"))]
add80[, young := factor(age_band == "18-29")]

add80_child_cov = setdiff(review_covariates, "children")
add80_strata = rbindlist(c(
  lapply(c("FALSE", "TRUE"), function(k) {
    sub = add80[as.character(children) == k]
    rbind(
      add80_fit(sub, "co2e", "communicative", c("communicative", add80_child_cov),
        paste0("Children = ", k), "Sociality gradient within household strata"),
      add80_fit(sub, "co2e", "solitary", c("solitary", add80_child_cov),
        paste0("Children = ", k), "Sociality gradient within household strata")
    )
  }),
  lapply(levels(add80$age_band), function(a) {
    sub = add80[age_band == a]
    rbind(
      add80_fit(sub, "co2e", "communicative", c("communicative", review_covariates),
        paste0("Age ", a), "Sociality gradient within age strata"),
      add80_fit(sub, "co2e", "solitary", c("solitary", review_covariates),
        paste0("Age ", a), "Sociality gradient within age strata")
    )
  })
), use.names = TRUE, fill = TRUE)
review_write(add80_strata, "review_sociality_strata.csv")

add80_moderation = function(exposure, moderator, label, status) {
  cov = setdiff(review_covariates, moderator)
  add80_fit(add80, "co2e", paste0(exposure, ":"),
    c(sprintf("%s * %s", exposure, moderator), cov), label, status)
}
add80_interactions = rbindlist(list(
  add80_moderation("communicative", "children", "Communicative x children",
    "Exploratory sociality moderation test"),
  add80_moderation("solitary", "children", "Solitary x children",
    "Exploratory sociality moderation test"),
  add80_moderation("communicative", "young", "Communicative x young (18-29)",
    "Exploratory sociality moderation test"),
  add80_moderation("social_media", "young", "Social media x young (dating-age test)",
    "Exploratory dating-channel moderation test")
))
review_write(add80_interactions, "review_sociality_moderation.csv")

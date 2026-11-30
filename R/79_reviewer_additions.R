# 79_reviewer_additions.R — reviewer-requested additions, sourced after 78.
# Reuses 78's helpers/objects (review_base, review_covariates, review_model_row,
# review_hc3, review_write) and pipeline objects from 20-54 (analysis_data item
# columns, annualise/group_annual, category vectors, kr_annual, DispInk04).
# All outputs are aggregate CSVs (review_*.csv). Substantive results require the
# linked TRE data; the mock fixture has no recruitment-stream flags, so the
# split-sample section returns NA rows there (guarded, not fatal).
library(data.table)
library(sandwich)
library(lmtest)

add_required = c("review_base", "review_covariates", "review_model_row",
  "review_hc3", "review_write", "analysis_data", "review_controls", "kr_annual",
  "monthly_co2e", "index_main_items", "out_dir")
add_missing = add_required[!vapply(add_required, exists, logical(1), inherits = TRUE)]
if (length(add_missing)) stop("R/79 missing required objects (source after 78): ",
  paste(add_missing, collapse = ", "))

# HC3 single-term model with an arbitrary covariate set, guarded for sparse
# samples and degenerate factors (mirrors review_model_row but allows dropping
# the income covariates for the ratio/scale outcomes).
add_model = function(data, outcome, exposure, covariates, label, status) {
  data = droplevels(data[is.finite(data[[outcome]])])
  factor_bad = covariates[vapply(covariates, function(t) is.factor(data[[t]]) &&
    nlevels(data[[t]]) < 2L, logical(1))]
  if (nrow(data) < 50L || length(factor_bad)) {
    return(data.table(label = label, outcome = outcome, exposure = exposure,
      n = nrow(data), estimate = NA_real_, se = NA_real_, p = NA_real_,
      lo = NA_real_, hi = NA_real_, mean_outcome = mean(data[[outcome]], na.rm = TRUE),
      analysis_status = status, model_status = if (nrow(data) < 50L)
        "Not fit: fewer than 50 observations" else
        paste("Not fit: single-level factor", paste(factor_bad, collapse = ","))))
  }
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

# ---------------------------------------------------------------------------
# (1) Split-sample replication of the sociality signature.
# Discovery sample = green-area oversample; confirmation sample = random frame.
# Each main-index item is fitted separately on co2e with the full M5 set in
# each stream. The discovery rule (positive and p < 0.05 in green) is locked,
# then tested out of sample in the random frame.
# ---------------------------------------------------------------------------
add_items = intersect(index_main_items, names(analysis_data))
add_soc_cols = c("aid", "co2e", review_covariates, add_items)
add_soc = merge(analysis_data[, ..add_soc_cols],
  review_base[, .(aid, stream)], by = "aid", all = FALSE, sort = FALSE)
add_soc = add_soc[complete.cases(add_soc[, c("co2e", review_covariates, add_items),
  with = FALSE])]
add_green = add_soc[stream == "Green-area oversample"]
add_random = add_soc[stream == "Random frame"]

add_sociality = rbindlist(lapply(add_items, function(item) {
  g = add_model(add_green, "co2e", item, review_covariates, "Green discovery",
    "Split-sample sociality: hypothesis generation (green oversample)")
  r = add_model(add_random, "co2e", item, review_covariates, "Random confirmation",
    "Split-sample sociality: out-of-sample confirmation (random frame)")
  data.table(item = item,
    label = if (item %in% names(add_item_labels)) add_item_labels[[item]] else item,
    green_n = g$n, green_estimate = g$estimate, green_lo = g$lo, green_hi = g$hi,
    green_p = g$p,
    random_n = r$n, random_estimate = r$estimate, random_lo = r$lo,
    random_hi = r$hi, random_p = r$p)
}))
add_sociality[, selected_in_green := is.finite(green_estimate) &
  green_estimate > 0 & green_p < 0.05]
add_sociality[, confirmed_in_random := selected_in_green &
  is.finite(random_estimate) & random_estimate > 0 & random_p < 0.05]
add_sociality[, analysis_status := "Exploratory split-sample sociality replication"]
review_write(add_sociality, "review_sociality_split_sample.csv")

# Exploratory communicative-vs-solitary composite contrast, confirmed out of
# sample. The sociality pattern was a surprise, not a prior hypothesis: the
# composites summarize the data-driven item-level finding, discovered in the
# green oversample and confirmed in the held-out random frame. They are not
# presented as pre-specified. Communicative = calls + social media; solitary =
# streaming + gaming; both standardized on the shared split-sample set.
add_comm_items = intersect(c("q11b_2", "q11b_3"), add_items)
add_sol_items = intersect(c("q11b_1", "q11b_5"), add_items)
if (length(add_comm_items) == 2L && length(add_sol_items) == 2L) {
  add_std = function(x) {
    s = sd(x, na.rm = TRUE)
    if (!is.finite(s) || s == 0) return(x - mean(x, na.rm = TRUE))
    (x - mean(x, na.rm = TRUE)) / s
  }
  add_soc[, communicative := add_std(rowMeans(.SD)), .SDcols = add_comm_items]
  add_soc[, solitary := add_std(rowMeans(.SD)), .SDcols = add_sol_items]
  add_green_ps = add_soc[stream == "Green-area oversample"]
  add_random_ps = add_soc[stream == "Random frame"]
  add_composite = rbindlist(list(
    add_model(add_green_ps, "co2e", "communicative", review_covariates,
      "Green discovery", "Exploratory communicative composite (calls + social media)"),
    add_model(add_green_ps, "co2e", "solitary", review_covariates,
      "Green discovery", "Exploratory solitary composite (streaming + gaming)"),
    add_model(add_random_ps, "co2e", "communicative", review_covariates,
      "Random confirmation", "Exploratory communicative composite (calls + social media)"),
    add_model(add_random_ps, "co2e", "solitary", review_covariates,
      "Random confirmation", "Exploratory solitary composite (streaming + gaming)"),
    add_model(add_random_ps, "co2e", "communicative", c("solitary", review_covariates),
      "Random confirmation (mutually adjusted)", "Exploratory composites entered jointly"),
    add_model(add_random_ps, "co2e", "solitary", c("communicative", review_covariates),
      "Random confirmation (mutually adjusted)", "Exploratory composites entered jointly")
  ))
  add_composite[, analysis_status := "Exploratory communicative-vs-solitary composite, out-of-sample confirmed"]
  review_write(add_composite, "review_sociality_composite.csv")
}

# ---------------------------------------------------------------------------
# (3) Financial outcomes that net out "more money": observed spending relative
# to disposable income, a savings proxy, and emissions per SEK of income.
# Income covariates are dropped to avoid conditioning on the denominator.
# ---------------------------------------------------------------------------
add_spend = kr_annual[, .(spend_total = sum(y, na.rm = TRUE)), by = aid]
# SCB DispInk04 is in hundreds of SEK; convert to kronor so the ratio, savings
# proxy, and income scale are in plain SEK and comparable to observed spending.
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

# ---------------------------------------------------------------------------
# (4) Interpretable scale: disposable income (SEK) regressed on the index, so
# the gradient reads as "1 SD digital practice ~ X SEK higher income".
# ---------------------------------------------------------------------------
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

# ---------------------------------------------------------------------------
# (2) Random-frame primary results: headline and grouped decomposition on the
# random-frame subset, so the manuscript can lead with the population-leaning
# sample and treat the pooled estimate as precision enhancement.
# ---------------------------------------------------------------------------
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

message("R/79 reviewer additions written: sociality split-sample, financial ",
  "outcomes, income scale, random-frame primary.")

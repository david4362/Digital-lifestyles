library(data.table)
library(lmtest)
library(sandwich)
library(ggplot2)

required_objects = c("answered_survey", "analysis_data", "control_data",
  "covariate_vars", "demographics_unique", "endline_latest", "excluded_kr",
  "index_activity_items", "index_device_items", "index_main_items",
  "index_nocalls_items", "item_battery", "lm_formula", "monthly_co2e",
  "monthly_kr", "ooh_items", "home_items", "out_dir", "person_bank", "pers",
  "scb", "survey_latest", "users_latest", "z_items",
  "mech_data", "d_tr", "adj", "e1_all", "e4_data")
missing_objects = required_objects[!vapply(required_objects, exists, logical(1),
  inherits = TRUE)]
if (length(missing_objects)) stop("Missing required pipeline objects: ",
  paste(missing_objects, collapse = ", "))
review_aviation_factor = if (exists("aviation_co2e_per_sek", inherits = TRUE)) {
  get("aviation_co2e_per_sek", inherits = TRUE)
} else {
  (0.08 * 1.5 + 0.08 * 0.20) / 0.82
}

review_thresholds = as.numeric(strsplit(Sys.getenv("DIGITAL_REVIEW_THRESHOLDS",
  "2000,2500,3000,3500,4000"), ",", fixed = TRUE)[[1]])
review_thresholds = sort(unique(review_thresholds))
if (!3000 %in% review_thresholds || any(!is.finite(review_thresholds)) ||
    any(review_thresholds <= 0)) {
  stop("DIGITAL_REVIEW_THRESHOLDS must include 3000 and positive numeric thresholds.")
}
review_bootstraps = as.integer(Sys.getenv("DIGITAL_REVIEW_BOOTSTRAPS", "1000"))
review_probability_grid_n = as.integer(Sys.getenv("DIGITAL_REVIEW_PROBABILITY_GRID_N", "21"))
review_seed = as.integer(Sys.getenv("DIGITAL_REVIEW_SEED", "20261125"))
if (is.na(review_bootstraps) || review_bootstraps < 20L || is.na(review_seed) ||
    is.na(review_probability_grid_n) || review_probability_grid_n < 5L) {
  stop("Bootstrap count must be >=20, probability grid >=5, and seed must be an integer.")
}

review_write = function(x, filename) {
  fwrite(as.data.table(x), file.path(out_dir, filename), na = "")
}
review_current_export = list(
  "stepwise_table.csv" = fread(file.path(out_dir, "stepwise_table.csv")),
  "volume_margins.csv" = fread(file.path(out_dir, "volume_margins.csv")),
  "decomp_table.csv" = fread(file.path(out_dir, "decomp_table.csv")),
  "sek_table.csv" = fread(file.path(out_dir, "sek_table.csv")))
review_debug = function(section) {
  if (identical(Sys.getenv("DIGITAL_REVIEW_DEBUG"), "1")) {
    message("R/78 review section: ", section)
  }
}

review_covariates = setdiff(all.vars(as.formula(lm_formula)), c("co2e", "index"))
review_demo_fields = c("aid", "age", "gender", "postort", "randomsample", "greensample")
review_missing_demo = setdiff(review_demo_fields, names(demographics_unique))
if (length(review_missing_demo)) stop("Recruitment comparison requires demographics fields: ",
  paste(review_missing_demo, collapse = ", "))
review_profile_fields = c("aid", "income-level", "profile.field_profile_household_adults",
  "profile.field_profile_household_children")
review_missing_profile = setdiff(review_profile_fields, names(users_latest))
if (length(review_missing_profile)) stop("M5 controls require user fields: ",
  paste(review_missing_profile, collapse = ", "))
review_scb_fields = c("aid", "density", "Sun2020Niva", "DispInk04")
review_missing_scb = setdiff(review_scb_fields, names(scb))
if (length(review_missing_scb)) stop("M5 controls require register fields: ",
  paste(review_missing_scb, collapse = ", "))

review_ids = unique(answered_survey$aid)
review_controls = merge(data.table(aid = review_ids),
  demographics_unique[, ..review_demo_fields], by = "aid", all = FALSE, sort = FALSE)
review_controls = merge(review_controls,
  scb[, ..review_scb_fields], by = "aid", all = FALSE, sort = FALSE)
review_users = users_latest[, .(
  aid,
  app_income = `income-level`,
  household_adults = profile.field_profile_household_adults,
  household_children = profile.field_profile_household_children
)]
review_controls = merge(review_controls, review_users, by = "aid", all = FALSE,
  sort = FALSE)
review_controls = merge(review_controls,
  person_bank[, .(aid, income_bank_raw)], by = "aid", all = FALSE, sort = FALSE)
stopifnot(!anyDuplicated(review_controls$aid))

review_controls[, `:=`(
  age_years = age,
  age = age,
  density = log(density),
  education = factor(fcase(
    Sun2020Niva < 300, "Grundskola",
    Sun2020Niva < 400, "Gymnasium",
    Sun2020Niva < 500, "Eftergymnasial <2 år",
    Sun2020Niva < 600, "Eftergymnasial >=2 år",
    Sun2020Niva >= 600, "Forskare"
  ), levels = c("Grundskola", "Gymnasium", "Eftergymnasial <2 år",
    "Eftergymnasial >=2 år", "Forskare")),
  hh_size = household_adults + household_children,
  children = factor(household_children > 0),
  major_city = postort %in% c("Stockholm", "Göteborg", "Malmö"),
  income = log1p(app_income),
  income_scb = log1p(pmax(DispInk04, 0)),
  income_bank = log1p(income_bank_raw)
)]
review_center_terms = c("age", "density", "income", "income_scb", "income_bank")
review_center_reference = review_controls[aid %in% analysis_data$aid,
  lapply(.SD, mean, na.rm = TRUE), .SDcols = review_center_terms]
for (term in review_center_terms) {
  review_controls[, (term) := get(term) - review_center_reference[[term]]]
}

review_index = z_items[, .(aid, index)]
review_base = merge(review_controls, review_index, by = "aid", all = FALSE,
  sort = FALSE)
review_base[, m5_complete := complete.cases(.SD), .SDcols = review_covariates]
review_base[, `:=`(random_flag = as.numeric(randomsample) == 1,
  green_flag = as.numeric(greensample) == 1)]
review_base[is.na(random_flag), random_flag := FALSE]
review_base[is.na(green_flag), green_flag := FALSE]
review_base[, stream := fcase(
  random_flag, "Random frame",
  green_flag, "Green-area oversample",
  default = "Unclassified"
)]
review_base[, both_frame_flags := random_flag & green_flag]

review_hc3 = function(model, term) {
  table = coeftest(model, vcov. = vcovHC(model, type = "HC3"))
  if (!term %in% rownames(table)) stop("Model term not found: ", term)
  table[term, ]
}

review_model_row = function(data, outcome, exposure = "index", specification = "M5",
    extra = character()) {
  factor_terms = c(review_covariates, extra)[vapply(c(review_covariates, extra),
    function(term) is.factor(data[[term]]) &&
      nlevels(droplevels(data[[term]])) < 2L, logical(1))]
  if (nrow(data) < 50L || length(factor_terms)) {
    return(data.table(outcome = outcome, specification = specification,
      exposure = exposure, n = nrow(data), mean = mean(data[[outcome]], na.rm = TRUE),
      estimate = NA_real_, se = NA_real_, p = NA_real_, lo = NA_real_, hi = NA_real_,
      model_status = if (nrow(data) < 50L) "Not fit: fewer than 50 observations" else
        paste("Not fit: single-level factor", paste(factor_terms, collapse = ", "))))
  }
  terms = c(exposure, review_covariates, extra)
  formula = reformulate(terms, response = outcome)
  data = droplevels(data)
  model = lm(formula, data = data)
  estimate = review_hc3(model, exposure)
  data.table(outcome = outcome, specification = specification,
    exposure = exposure, n = nobs(model), mean = mean(data[[outcome]], na.rm = TRUE),
    estimate = estimate[["Estimate"]], se = estimate[["Std. Error"]],
    p = estimate[["Pr(>|t|)"]],
    lo = estimate[["Estimate"]] - 1.96 * estimate[["Std. Error"]],
    hi = estimate[["Estimate"]] + 1.96 * estimate[["Std. Error"]],
    model_status = "Fitted")
}

# Recruitment-stream comparison: both stratum estimates use the pooled index
# scale, and the pooled interaction tests the difference in stratum slopes.
review_debug("recruitment streams")
review_main_spending = kr_annual[, .(spend_total = sum(y, na.rm = TRUE)), by = aid]
review_stream_data = merge(analysis_data[, c("aid", "co2e", "index", review_covariates),
  with = FALSE], review_main_spending, by = "aid", all = FALSE, sort = FALSE)
review_stream_data = merge(review_stream_data,
  review_base[, .(aid, stream, random_flag, green_flag, both_frame_flags,
    age_years, household_children)],
  by = "aid", all = FALSE, sort = FALSE)
review_stream_data[, analysis_complete := complete.cases(.SD),
  .SDcols = c("co2e", "spend_total", "index", review_covariates)]
review_stream_data = review_stream_data[analysis_complete == TRUE]

review_stream_descriptives = review_stream_data[, .(
  n = .N,
  mean_age = mean(age_years, na.rm = TRUE),
  share_female = mean(gender == "Kvinna", na.rm = TRUE),
  share_children_home = mean(household_children > 0, na.rm = TRUE),
  n_both_frame_flags = sum(both_frame_flags),
  mean_index = mean(index),
  sd_index = sd(index)
), by = stream]
review_stream_descriptives[, analysis_status := "Exploratory recruitment-stream comparison"]
review_write(review_stream_descriptives, "review_stream_descriptives.csv")

review_stream_samples = list(
  "Pooled sample" = review_stream_data,
  "Random frame" = review_stream_data[stream == "Random frame"],
  "Green-area oversample" = review_stream_data[stream == "Green-area oversample"]
)
review_stream_gradients = rbindlist(lapply(names(review_stream_samples), function(label) {
  data = review_stream_samples[[label]]
  rbind(
    review_model_row(data, "co2e", specification = label),
    review_model_row(data, "spend_total", specification = label)
  )
}))
review_stream_gradients[, analysis_status := "Exploratory recruitment-stream comparison"]
review_write(review_stream_gradients, "review_stream_gradients.csv")

review_interaction_data = review_stream_data[
  stream %in% c("Random frame", "Green-area oversample")]
review_interaction_data[, green_sample := as.integer(stream == "Green-area oversample")]
review_interactions = rbindlist(lapply(c("co2e", "spend_total"), function(outcome) {
  data = droplevels(review_interaction_data)
  missing_factors = c(review_covariates)[vapply(review_covariates, function(term) {
    is.factor(data[[term]]) && nlevels(data[[term]]) < 2L
  }, logical(1))]
  if (nrow(data) < 50L || uniqueN(data$green_sample) < 2L || length(missing_factors)) {
    return(data.table(outcome = outcome,
      contrast = "Green-area minus random-frame slope", n = nrow(data),
      estimate = NA_real_, se = NA_real_, p = NA_real_, lo = NA_real_, hi = NA_real_,
      analysis_status = "Not estimable: sparse strata or single-level M5 factor"))
  }
  model = lm(reformulate(c("index * green_sample", review_covariates), response = outcome),
    data = data)
  term = "index:green_sample"
  estimate = review_hc3(model, term)
  data.table(outcome = outcome, contrast = "Green-area minus random-frame slope",
    n = nobs(model), estimate = estimate[["Estimate"]], se = estimate[["Std. Error"]],
    p = estimate[["Pr(>|t|)"]],
    lo = estimate[["Estimate"]] - 1.96 * estimate[["Std. Error"]],
    hi = estimate[["Estimate"]] + 1.96 * estimate[["Std. Error"]],
    analysis_status = "Exploratory index-by-stream slope test")
}))
review_write(review_interactions, "review_stream_interactions.csv")

review_frame = copy(demographics_unique[, ..review_demo_fields])
review_debug("recruitment age")
review_frame[is.na(randomsample), randomsample := 0]
review_frame[is.na(greensample), greensample := 0]
review_frame[, stream := fcase(
  randomsample == 1, "Random frame",
  greensample == 1, "Green-area oversample",
  default = "Unclassified"
)]
review_frame[, both_frame_flags := randomsample == 1 & greensample == 1]
review_frame[, age_group := cut(age, breaks = c(-Inf, 18, 30, 45, 65, Inf),
  right = FALSE, labels = c("Under 18", "18-29", "30-44", "45-64", "65+"))]
review_stage_ids = list(
  "Invitation frame" = review_frame$aid,
  "Baseline respondents" = unique(survey$aid),
  "Main M5 sample" = unique(analysis_data$aid)
)
review_age_frame = rbindlist(lapply(names(review_stage_ids), function(stage) {
  stage_frame = review_frame[aid %in% review_stage_ids[[stage]]]
  stage_frame[, .(stage = stage, stream, n_records = .N,
    n_both_frame_flags = sum(both_frame_flags),
    n_age_known = sum(!is.na(age)), min_age = if (any(!is.na(age))) min(age, na.rm = TRUE) else NA_real_,
    max_age = if (any(!is.na(age))) max(age, na.rm = TRUE) else NA_real_,
    n_age_45_plus = sum(age >= 45, na.rm = TRUE),
    share_age_45_plus = mean(age >= 45, na.rm = TRUE),
    n_age_65_plus = sum(age >= 65, na.rm = TRUE)), by = stream]
}))
review_age_frame[, age_limit_inferred := FALSE]
review_age_frame[, interpretation := paste(
  "Descriptive age distribution only; verify eligibility in invitation protocol.")]
review_age_frame[, analysis_status := "Recruitment-frame documentation; not an age-cap test"]
review_write(review_age_frame, "review_recruitment_age_distribution.csv")

review_covariate_dictionary = data.table(
  model_term = c("index", "age", "gender", "income", "income_scb", "income_bank",
    "education", "hh_size", "children", "density", "major_city"),
  source = c("Baseline q11/q11b items; 11-item main composite",
    "Demographics register age", "Demographics register gender",
    "Latest user-profile income-level", "SCB DispInk04 disposable income",
    "Konsumtionskollen incoming bank transactions",
    "SCB Sun2020Niva education level", "Latest user-profile adult + child counts",
    "Latest user-profile child count", "SCB population density",
    "Demographics postort"),
  construction = c("Analysis-sample item z-scores, answered-item mean, then sample z-score",
    "Mean-centered age in years; linear in M5", "Categorical factor",
    "log1p(income-level), mean-centered", "log1p(max(DispInk04, 0)), mean-centered",
    "log1p(mean monthly bank inflow), mean-centered",
    "Five-level factor from SUN2020Niva cut points 300, 400, 500, 600",
    "profile.field_profile_household_adults + profile.field_profile_household_children",
    "Factor(profile.field_profile_household_children > 0)",
    "log(SCB density), mean-centered", "Indicator for Stockholm, Gothenburg, or Malmo"),
  role = c("Exposure", rep("M5 adjustment", 10)),
  model_formula = paste(deparse(lm_formula), collapse = ""))
review_write(review_covariate_dictionary, "review_m5_covariate_dictionary.csv")

review_category_map = data.table(
  category = sort(unique(monthly_co2e$category)),
  source = "Konsumtionskollen transaction-category _co2e field; mapped from corresponding category spending upstream",
  emissions_boundary = "Transaction-attributed consumption CO2e; housing rent has no assigned CO2e factor",
  aviation_override = paste0("aviation_kr * ", signif(review_aviation_factor, 8),
    " kg CO2e/SEK; combustion, non-CO2 uplift and upstream terms from R/load_common_data.R"),
  factors_and_exclusions = "Non-aviation category factors are embedded in source _co2e fields; the repo does not contain their numeric lookup. Eligibility spend excludes da_credit_kr, savings_kr, transaction_kr and exclude_kr"
)
review_category_map[, category_group := fcase(
  category %in% transport_co2e, "Transport",
  category %in% ecom_co2e, "E-commerce-intensive goods",
  category %in% social_co2e, "Social/cultural",
  category == digital_co2e, "Digital services",
  category == placebo_co2e, "Low-channel insurance placebo",
  category == "rent_co2e", "Rent; no assigned CO2e",
  default = "Other leaf category")]
review_exclusion_map = data.table(
  item = c(excluded_kr, "rent_kr", "da_credit"),
  role = c(rep("Excluded from qualifying-month spending total", length(excluded_kr)),
    "Excluded from emission-relevant spending denominator; no rent CO2e factor",
    "No CO2e mirror; excluded from CO2e category totals")
)
review_write(review_category_map, "review_transaction_emissions_mapping.csv")
review_write(review_exclusion_map, "review_transaction_exclusions.csv")

# Baseline-to-endline lag and balance of endline-linked samples.
review_endline_dates = endline_latest[, .(
  aid, endline_date = as.Date(submitdate),
  e4_hours = as.numeric(q21_1comment), e4_minutes = as.numeric(q21_2comment),
  F88_4 = as.numeric(F88_4), F88_5 = as.numeric(F88_5),
  F88_6 = as.numeric(F88_6), F88_7 = as.numeric(F88_7),
  F88_8 = as.numeric(F88_8), F88_18 = as.numeric(F88_18),
  F88_21 = as.numeric(F88_21), F88_11 = as.numeric(F88_11),
  F88_12 = as.numeric(F88_12), F88_13 = as.numeric(F88_13),
  F88_14 = as.numeric(F88_14), F88_16 = as.numeric(F88_16)
)]
review_endline_dates[, e4_time := e4_hours + e4_minutes / 60]
review_endline_dates[e4_time < 0 | e4_time > 18, e4_time := NA_real_]
for (item in c(ooh_items, home_items)) {
  source_item = switch(item,
    library = "F88_4", sports_event = "F88_5", culture_event = "F88_6",
    dinner_guests = "F88_7", dancing = "F88_8", exercised = "F88_18",
    nature = "F88_21", audiobook = "F88_11", music = "F88_12",
    book = "F88_13", film = "F88_14", tv_series = "F88_16")
  review_endline_dates[!get(source_item) %in% 1:7, (source_item) := NA_real_]
}
review_endline_dates[, `:=`(sports_event = F88_5, culture_event = F88_6,
  dinner_guests = F88_7)]
review_endline_dates[, ooh_composite := rowMeans(.SD, na.rm = TRUE),
  .SDcols = c("F88_4", "F88_5", "F88_6", "F88_7", "F88_8", "F88_18", "F88_21")]
review_endline_dates[, home_composite := rowMeans(.SD, na.rm = TRUE),
  .SDcols = c("F88_11", "F88_12", "F88_13", "F88_14", "F88_16")]
review_endline_dates[!is.finite(ooh_composite), ooh_composite := NA_real_]
review_endline_dates[!is.finite(home_composite), home_composite := NA_real_]
review_endline_dates[, any_target_activity := rowSums(!is.na(.SD)),
  .SDcols = c("F88_5", "F88_6", "F88_7")]
review_endline_dates[, all_target_activities := complete.cases(.SD),
  .SDcols = c("F88_5", "F88_6", "F88_7")]
review_endline_dates[, leisure_complete := !is.na(ooh_composite) & !is.na(home_composite)]
review_endline_dates = merge(review_endline_dates,
  survey_latest[, .(aid, baseline_date = as.Date(submitdate))],
  by = "aid", all = FALSE, sort = FALSE)
review_endline_dates[, lag_days := as.numeric(endline_date - baseline_date)]
review_endline_dates[, e4_valid := aid %in% e4_data$aid]
review_endline_dates[, endline_linked := TRUE]
review_baseline_endline = merge(review_base[m5_complete == TRUE],
  review_endline_dates[, .(aid, lag_days, e4_valid, endline_linked,
    any_target_activity, all_target_activities, leisure_complete)],
  by = "aid", all.x = TRUE, sort = FALSE)
review_baseline_endline[is.na(endline_linked), `:=`(
  endline_linked = FALSE, e4_valid = FALSE,
  any_target_activity = 0L, all_target_activities = FALSE,
  leisure_complete = FALSE)]
review_endline_flow = rbindlist(lapply(c("All M5", "Endline linked", "Valid E4",
    "Any target activity observed", "All three target activities observed",
    "Both E1 leisure composites observed"), function(label) {
  keep = switch(label,
    "All M5" = rep(TRUE, nrow(review_baseline_endline)),
    "Endline linked" = review_baseline_endline$endline_linked,
    "Valid E4" = review_baseline_endline$e4_valid,
    "Any target activity observed" = review_baseline_endline$any_target_activity > 0,
    "All three target activities observed" = review_baseline_endline$all_target_activities,
    "Both E1 leisure composites observed" = review_baseline_endline$leisure_complete)
  data.table(stage = label, n = sum(keep), share_of_m5 = mean(keep))
}))
review_write(review_endline_flow, "review_endline_sample_flow.csv")
review_endline_lag = review_endline_dates[aid %in% analysis_data$aid &
  is.finite(lag_days), .(n = .N, min_days = min(lag_days),
    p10_days = quantile(lag_days, 0.1), median_days = median(lag_days),
    p90_days = quantile(lag_days, 0.9), max_days = max(lag_days))]
review_write(review_endline_lag, "review_endline_lag.csv")

review_balance_variables = c("age_years", "gender", "income", "income_scb",
  "income_bank", "education", "hh_size", "children", "density", "major_city", "index")
review_endline_balance = rbindlist(lapply(c("e4_valid", "leisure_complete"), function(flag) {
  rbindlist(lapply(review_balance_variables, function(variable) {
    d = review_baseline_endline[!is.na(get(variable))]
    value = d[[variable]]
    if (is.factor(value) || is.character(value)) {
      levels_to_report = if (variable == "education") levels(d$education) else unique(value)
      rbindlist(lapply(levels_to_report, function(level) {
        present = as.numeric(value == level)
        a = present[d[[flag]]]
        b = present[!d[[flag]]]
        pooled = sqrt(((length(a) - 1) * var(a) + (length(b) - 1) * var(b)) /
          max(length(a) + length(b) - 2, 1))
        data.table(sample_flag = flag, variable = variable, level = as.character(level),
          n_yes = length(a), n_no = length(b), mean_yes = mean(a), mean_no = mean(b),
          standardized_difference = if (is.finite(pooled) && pooled > 0)
            (mean(a) - mean(b)) / pooled else NA_real_)
      }))
    } else {
      a = value[d[[flag]]]
      b = value[!d[[flag]]]
      pooled = sqrt(((length(a) - 1) * var(a) + (length(b) - 1) * var(b)) /
        max(length(a) + length(b) - 2, 1))
      data.table(sample_flag = flag, variable = variable, level = "",
        n_yes = length(a), n_no = length(b), mean_yes = mean(a), mean_no = mean(b),
        standardized_difference = if (is.finite(pooled) && pooled > 0)
          (mean(a) - mean(b)) / pooled else NA_real_)
    }
  }))
}))
review_write(review_endline_balance, "review_endline_baseline_balance.csv")

# Item counts and composite construction diagnostics use the frozen M5 sample
# and the item z-scores from R/40_control_vars.R.
review_debug("index diagnostics")
review_item_z = z_items[, c("aid", q11_cols), with = FALSE]
review_item_counts = item_battery[, .(aid)]
review_main_matrix = as.matrix(item_battery[, index_main_items, with = FALSE])
review_13_matrix = as.matrix(item_battery[, q11_cols, with = FALSE])
review_item_counts[, answered_main := rowSums(!is.na(review_main_matrix))]
review_item_counts[, answered_13 := rowSums(!is.na(review_13_matrix))]
review_index_base = merge(analysis_data[, c("aid", "co2e", "index", review_covariates),
  with = FALSE], review_main_spending, by = "aid", all = FALSE, sort = FALSE)
review_index_base = merge(review_index_base, review_item_counts, by = "aid",
  all = FALSE, sort = FALSE)
review_index_base = merge(review_index_base, review_item_z, by = "aid",
  all = FALSE, sort = FALSE)

review_item_missingness = rbindlist(lapply(q11_cols, function(item) {
  x = review_index_base[[item]]
  data.table(item = item, n = sum(!is.na(x)), missing = sum(is.na(x)),
    share_missing = mean(is.na(x)))
}))
review_write(review_item_missingness, "review_index_item_missingness.csv")
review_response_distribution = rbindlist(list(
  review_index_base[, .(n = .N), by = .(items_answered = answered_main)][,
    battery := "Main 11 items"],
  review_index_base[, .(n = .N), by = .(items_answered = answered_13)][,
    battery := "Registered 13 items"]
), use.names = TRUE)
review_write(review_response_distribution, "review_index_response_distribution.csv")

review_variants = list(
  list(name = "Preferred 11-item index", items = index_main_items, min_items = 8,
    status = "Post-registration correction"),
  list(name = "Registered 13-item index", items = q11_cols, min_items = 10,
    status = "Registered specification"),
  list(name = "Index without calls", items = index_nocalls_items, min_items = 7,
    status = "Registered robustness variant"),
  list(name = "Device-use half", items = index_device_items, min_items = 2,
    status = "Registered robustness variant on main 8/11 gate; at least 2/5 by implication"),
  list(name = "Digital-activity half", items = index_activity_items, min_items = 3,
    status = "Registered robustness variant on main 8/11 gate; at least 3/6 by implication"),
  list(name = "Complete 11-item battery", items = index_main_items, min_items = 11,
    status = "Exploratory complete-battery sensitivity")
)

review_variant_scores = lapply(review_variants, function(spec) {
  scores = review_index_base[, c("aid", "answered_main", spec$items), with = FALSE]
  scores[, answered := rowSums(!is.na(.SD)), .SDcols = spec$items]
  scores[, raw_score := rowMeans(.SD, na.rm = TRUE), .SDcols = spec$items]
  scores[answered == 0, raw_score := NA_real_]
  scores[, `:=`(variant = spec$name, min_items = spec$min_items,
    analysis_status = spec$status)]
  scores[, (spec$items) := NULL]
  scores
})
review_variant_scores = rbindlist(review_variant_scores, use.names = TRUE)

review_variant_stats = list()
review_variant_models = list()
for (spec in review_variants) {
  scores = review_variant_scores[variant == spec$name]
  cohorts = list(
    "Variant response gate" = scores[answered >= spec$min_items],
    "Common complete 11-item sample" = scores[answered_main == 11 &
      answered >= spec$min_items]
  )
  for (cohort_name in names(cohorts)) {
    cohort = cohorts[[cohort_name]]
    for (outcome in c("co2e", "spend_total")) {
      model_data = merge(review_index_base, cohort[, .(aid, answered, raw_score)],
        by = "aid", all = FALSE, sort = FALSE)
      complete_cols = c(outcome, "raw_score", review_covariates)
      model_data = model_data[complete.cases(model_data[, ..complete_cols])]
      if (nrow(model_data) < 50L || !is.finite(sd(model_data$raw_score)) ||
          sd(model_data$raw_score) == 0) {
        review_variant_stats[[length(review_variant_stats) + 1L]] = data.table(
          variant = spec$name, analysis_status = spec$status, cohort = cohort_name,
          outcome = outcome, n_gate = nrow(cohort), n_model = nrow(model_data),
          n_items_min = spec$min_items, mean_raw_score = NA_real_,
          sd_raw_score = NA_real_, mean_final_index = NA_real_,
          sd_final_index = NA_real_, estimate_per_sd = NA_real_,
          se_per_sd = NA_real_, lo_per_sd = NA_real_, hi_per_sd = NA_real_,
          estimate_per_raw_unit = NA_real_)
        next
      }
      model_data[, index_variant := as.numeric(scale(raw_score))]
      model = lm(reformulate(c("index_variant", review_covariates), response = outcome),
        data = model_data)
      estimate = review_hc3(model, "index_variant")
      review_variant_stats[[length(review_variant_stats) + 1L]] = data.table(
        variant = spec$name, analysis_status = spec$status, cohort = cohort_name,
        outcome = outcome, n_gate = nrow(cohort), n_model = nobs(model),
        n_items_min = spec$min_items, mean_raw_score = mean(model_data$raw_score),
        sd_raw_score = sd(model_data$raw_score), mean_final_index = mean(model_data$index_variant),
        sd_final_index = sd(model_data$index_variant),
        estimate_per_sd = estimate[["Estimate"]], se_per_sd = estimate[["Std. Error"]],
        lo_per_sd = estimate[["Estimate"]] - 1.96 * estimate[["Std. Error"]],
        hi_per_sd = estimate[["Estimate"]] + 1.96 * estimate[["Std. Error"]],
        estimate_per_raw_unit = estimate[["Estimate"]] / sd(model_data$raw_score))
    }
  }
}
review_write(rbindlist(review_variant_stats, use.names = TRUE, fill = TRUE),
  "review_index_variant_summary.csv")

# Prepare full response-gate covariates so threshold changes can re-admit
# people excluded by the current 3,000 SEK specification.
review_debug("transaction thresholds")
review_dates = answered_survey[, .(aid, submitdate = as.Date(submitdate))]
review_dates[, submit_month := as.Date(format(submitdate, "%Y-%m-01"))]
review_month_totals = monthly_kr[category %notin% excluded_kr,
  .(month_spending = sum(kr, na.rm = TRUE)), by = .(aid, month)]

review_shift_month = function(date, offset) {
  month_index = as.integer(format(date, "%Y")) * 12L +
    as.integer(format(date, "%m")) - 1L + offset
  as.Date(sprintf("%04d-%02d-01", month_index %/% 12L,
    month_index %% 12L + 1L))
}

review_valid_months = function(threshold, window) {
  source = merge(review_month_totals, review_dates, by = "aid", all = FALSE,
    sort = FALSE)
  if (window == "main_12_approx") {
    source = source[month > submitdate - 31 * 12 & month < submitdate]
  } else {
    months = if (window == "calendar_12") 12L else if (window == "calendar_24") 24L else
      stop("Unknown window: ", window)
    source[, window_start := review_shift_month(submit_month, -months)]
    source = source[month >= window_start & month < submit_month]
  }
  source[month_spending > threshold, .(aid, month, month_spending)]
}

review_annualise = function(monthly, valid, ids, method, min_category_months = 3L) {
  if (!nrow(valid) || !length(ids)) return(data.table())
  selected = merge(valid[, .(aid, month)],
    monthly[, .(aid, month, category, amount)], by = c("aid", "month"),
    all = FALSE, sort = FALSE)
  observed = selected[, .(raw_sum = sum(amount, na.rm = TRUE),
    category_months = uniqueN(month)), by = .(aid, category)]
  if (method == "observed_category_months") {
    annual = observed[category_months >= min_category_months]
    annual[, y := raw_sum / category_months * 12]
  } else if (method == "qualifying_month_zero_filled") {
    month_counts = valid[, .(valid_months = uniqueN(month)), by = aid]
    categories = sort(unique(monthly$category))
    annual = CJ(aid = ids, category = categories, unique = TRUE)
    annual = merge(annual, observed[, .(aid, category, raw_sum)],
      by = c("aid", "category"), all.x = TRUE, sort = FALSE)
    annual = merge(annual, month_counts, by = "aid", all.x = TRUE, sort = FALSE)
    annual[is.na(raw_sum), raw_sum := 0]
    annual[, category_months := valid_months]
    annual[, y := raw_sum / valid_months * 12]
  } else {
    stop("Unknown annualization method: ", method)
  }
  annual[, q99 := quantile(y, 0.99, na.rm = TRUE), by = category]
  annual[, y := pmin(y, q99)]
  drop_columns = intersect(c("raw_sum", "q99", "valid_months"), names(annual))
  annual[, (drop_columns) := NULL]
  annual[]
}

review_outcomes = function(annual_kr, annual_co2e, ids, valid, kr_monthly,
    co2e_monthly, method) {
  group_specs = list(
    spend_total = list(metric = "kr", cats = unique(annual_kr$category)),
    spend_goods = list(metric = "kr", cats = setdiff(unique(annual_kr$category), "rent_kr")),
    transport_spend = list(metric = "kr", cats = transport_kr),
    travel_spend = list(metric = "kr", cats = "travel_kr"),
    aviation_spend = list(metric = "kr", cats = "aviation_kr"),
    co2e = list(metric = "co2e", cats = unique(annual_co2e$category)),
    transport_co2e = list(metric = "co2e", cats = transport_co2e),
    travel_co2e = list(metric = "co2e", cats = "travel_co2e"),
    aviation_co2e = list(metric = "co2e", cats = "aviation_co2e")
  )
  result = data.table(aid = ids)
  prevalence = list()
  for (outcome in names(group_specs)) {
    spec = group_specs[[outcome]]
    annual = if (spec$metric == "kr") annual_kr else annual_co2e
    monthly = if (spec$metric == "kr") kr_monthly else co2e_monthly
    cats = intersect(spec$cats, unique(annual$category))
    annual_value = annual[category %in% cats,
      .(value = sum(y, na.rm = TRUE)), by = aid]
    names(annual_value)[2] = outcome
    result = merge(result, annual_value, by = "aid", all.x = TRUE, sort = FALSE)
    raw_months = merge(valid[, .(aid, month)],
      monthly[category %in% cats, .(aid, month, category, amount)],
      by = c("aid", "month"), all = FALSE, sort = FALSE)
    raw_person = raw_months[, .(raw_sum = sum(amount, na.rm = TRUE)), by = aid]
    raw_outcome_months = raw_months[, .(amount = sum(amount, na.rm = TRUE)),
      by = .(aid, month)]
    expected_months = uniqueN(valid[, .(aid, month)])
    prevalence[[outcome]] = data.table(outcome = outcome,
      n_positive_purchase = raw_person[raw_sum > 0, uniqueN(aid)],
      purchase_share = raw_person[raw_sum > 0, uniqueN(aid)] / length(ids),
      n_observed_people = uniqueN(raw_person$aid), n_sample = length(ids),
      expected_qualifying_aid_months = expected_months,
      category_rows_for_qualifying_months = nrow(raw_outcome_months),
      missing_category_aid_months = expected_months - nrow(raw_outcome_months),
      zero_purchase_aid_months = sum(raw_outcome_months$amount == 0),
      positive_purchase_aid_months = sum(raw_outcome_months$amount > 0),
      purchase_month_share = sum(raw_outcome_months$amount > 0) / expected_months,
      method = method)
    if (method == "qualifying_month_zero_filled") {
      result[is.na(get(outcome)), (outcome) := 0]
    }
  }
  list(outcomes = result, prevalence = rbindlist(prevalence))
}

review_kr_monthly = copy(monthly_kr[category %notin% excluded_kr])
setnames(review_kr_monthly, "kr", "amount")
review_co2e_monthly = copy(monthly_co2e)
setnames(review_co2e_monthly, "co2e", "amount")
review_threshold_rows = list()
review_threshold_month_rows = list()
review_common_threshold = max(review_thresholds)
review_common_valid = review_valid_months(review_common_threshold, "main_12_approx")
review_common_counts = review_common_valid[, .(valid_months = uniqueN(month)), by = aid]
review_common_valid = review_common_valid[
  aid %in% review_common_counts[valid_months >= min_months, aid]]
review_common_ids = unique(review_common_valid$aid)

for (threshold in review_thresholds) {
  valid = review_valid_months(threshold, "main_12_approx")
  month_counts_all = valid[, .(valid_months = uniqueN(month)), by = aid]
  eligible_ids = month_counts_all[valid_months >= min_months, aid]
  valid = valid[aid %in% eligible_ids]
  month_counts = month_counts_all[valid_months >= min_months]
  if (!nrow(month_counts)) {
    review_threshold_month_rows[[as.character(threshold)]] = data.table(
      threshold_sek = threshold, n_eligible = 0L,
      mean_qualifying_months = NA_real_, median_qualifying_months = NA_real_,
      q25_qualifying_months = NA_real_, q75_qualifying_months = NA_real_,
      n_common_highest_threshold = length(review_common_ids),
      analysis_status = "No one met the transaction-month gate at this threshold")
    next
  }
  review_threshold_month_rows[[as.character(threshold)]] = data.table(
    threshold_sek = threshold, n_eligible = length(eligible_ids),
    mean_qualifying_months = mean(month_counts$valid_months),
    median_qualifying_months = median(month_counts$valid_months),
    q25_qualifying_months = quantile(month_counts$valid_months, 0.25),
    q75_qualifying_months = quantile(month_counts$valid_months, 0.75),
    n_common_highest_threshold = length(review_common_ids),
    analysis_status = "Post-review exploratory threshold sensitivity")
  cohorts = list(
    changing_sample = eligible_ids,
    common_highest_threshold_sample = review_common_ids
  )
  for (cohort_name in names(cohorts)) {
    ids = cohorts[[cohort_name]]
    valid_cohort = valid[aid %in% ids]
    if (length(ids) < 50L) next
    nvalid = valid_cohort[, .(qualifying_months = uniqueN(month)), by = aid]
    for (method in c("observed_category_months", "qualifying_month_zero_filled")) {
      ann_kr = review_annualise(review_kr_monthly, valid_cohort, ids, method)
      ann_co2e = review_annualise(review_co2e_monthly, valid_cohort, ids, method)
      outcome_result = review_outcomes(ann_kr, ann_co2e, ids, valid_cohort,
        review_kr_monthly, review_co2e_monthly, method)
      data = merge(review_base[aid %in% ids], outcome_result$outcomes,
        by = "aid", all = FALSE, sort = FALSE)
      data = merge(data, nvalid, by = "aid", all = FALSE, sort = FALSE)
      if (identical(Sys.getenv("DIGITAL_REVIEW_DEBUG"), "1") &&
          threshold == 3000 && cohort_name == "changing_sample" &&
          method == "observed_category_months") {
        check_data = merge(data[, .(aid, co2e)], analysis_data[, .(aid, co2e_pipeline = co2e)],
          by = "aid", all = FALSE)
        message("Reference outcome check: n=", nrow(check_data), ", max abs delta=",
          signif(max(abs(check_data$co2e - check_data$co2e_pipeline)), 7))
        covariate_check = merge(data[, c("aid", review_covariates), with = FALSE],
          analysis_data[, c("aid", review_covariates), with = FALSE],
          by = "aid", suffixes = c("_review", "_pipeline"), all = FALSE)
        numeric_terms = review_covariates[vapply(review_base[, ..review_covariates],
          is.numeric, logical(1))]
        deltas = vapply(numeric_terms, function(term) {
          max(abs(covariate_check[[paste0(term, "_review")]] -
            covariate_check[[paste0(term, "_pipeline")]]), na.rm = TRUE)
        }, numeric(1))
        message("Reference numeric covariate deltas: ", paste(names(deltas),
          signif(deltas, 5), sep = "=", collapse = ", "))
      }
      outcome_names = setdiff(names(outcome_result$outcomes), "aid")
      for (outcome in outcome_names) {
        for (specification in c("M5", "M5 + qualifying-month count")) {
          extras = if (specification == "M5") character() else "qualifying_months"
          complete_cols = c(outcome, "index", review_covariates, extras)
          model_data = data[complete.cases(data[, ..complete_cols])]
          if (nrow(model_data) < 50L) next
          row = review_model_row(model_data, outcome, specification = specification,
            extra = extras)
          prevalence_row = match(outcome, outcome_result$prevalence[["outcome"]])
          raw = if (is.na(prevalence_row)) data.table() else
            outcome_result$prevalence[prevalence_row]
          stopifnot(nrow(raw) == 1L)
          review_threshold_rows[[length(review_threshold_rows) + 1L]] = cbind(
            data.table(threshold_sek = threshold, sample_definition = cohort_name,
              annualization = method, n_eligible = length(ids),
              mean_qualifying_months = mean(nvalid$qualifying_months),
              median_qualifying_months = median(nvalid$qualifying_months),
              analysis_status = "Post-review exploratory threshold sensitivity",
              purchase_share = raw$purchase_share,
              purchase_month_share = raw$purchase_month_share,
              expected_qualifying_aid_months = raw$expected_qualifying_aid_months,
              category_rows_for_qualifying_months = raw$category_rows_for_qualifying_months,
              missing_category_aid_months = raw$missing_category_aid_months,
              zero_purchase_aid_months = raw$zero_purchase_aid_months,
              positive_purchase_aid_months = raw$positive_purchase_aid_months), row)
        }
      }
    }
  }
}
review_write(rbindlist(review_threshold_month_rows), "review_threshold_months.csv")
review_write(rbindlist(review_threshold_rows, use.names = TRUE, fill = TRUE),
  "review_threshold_sensitivity.csv")
review_reference = review_threshold_rows[vapply(review_threshold_rows, function(row) {
  row$threshold_sek == 3000 & row$sample_definition == "changing_sample" &
    row$annualization == "observed_category_months" & row$outcome == "co2e" &
    row$specification == "M5"
}, logical(1))]
review_reference = if (length(review_reference)) review_reference[[1]] else NULL
review_current_headline = review_current_export[["stepwise_table.csv"]][
  review_current_export[["stepwise_table.csv"]]$index_variant == variantlab[["main"]] &
    review_current_export[["stepwise_table.csv"]]$model == "M5_city"]
if (identical(Sys.getenv("DIGITAL_REVIEW_DEBUG"), "1")) {
  message("3,000 SEK reference: N=", review_reference$n, ", beta=",
    signif(review_reference$estimate, 8), "; pipeline: N=", review_current_headline$n,
    ", beta=", signif(review_current_headline$per_sd, 8))
}
if (nrow(review_current_headline) == 1L && !is.null(review_reference)) {
  stopifnot(review_reference$n == review_current_headline$n,
    abs(review_reference$estimate - review_current_headline$per_sd) < 1e-5)
} else {
  stop("The 3,000 SEK reference does not reproduce the current M5 sample and coefficient.")
}

# The matched 12/24-month cohort is drawn from the frozen baseline-eligible M5
# sample, with >=18 qualifying months over 24 months and >=3 in the prior 12.
review_debug("12/24-month windows")
review_valid_12 = review_valid_months(3000, "calendar_12")
review_valid_24 = review_valid_months(3000, "calendar_24")
review_count_12 = review_valid_12[, .(valid_months_12 = uniqueN(month)), by = aid]
review_count_24 = review_valid_24[, .(valid_months_24 = uniqueN(month)), by = aid]
review_main_valid = review_valid_months(3000, "main_12_approx")
review_long_common = review_base[m5_complete == TRUE & aid %in% analysis_data$aid, .(aid)]
review_long_common = merge(review_long_common, review_count_12,
  by = "aid", all = FALSE, sort = FALSE)
review_long_common = merge(review_long_common, review_count_24,
  by = "aid", all = FALSE, sort = FALSE)
review_long_common = review_long_common[valid_months_12 >= 3 & valid_months_24 >= 18]
review_long_ids = review_long_common$aid
review_long_eligibility = data.table(
  n_frozen_main_sample = uniqueN(analysis_data$aid),
  n_common_12_24 = length(review_long_ids),
  min_12_month_valid = 3L, min_24_month_valid = 18L,
  median_valid_months_12 = median(review_long_common$valid_months_12),
  median_valid_months_24 = median(review_long_common$valid_months_24))
review_write(review_long_eligibility, "review_window_eligibility.csv")

review_window_rows = list()
review_window_coverage = list()
for (window in c("calendar_12", "calendar_24")) {
  valid = if (window == "calendar_12") review_valid_12 else review_valid_24
  valid = valid[aid %in% review_long_ids]
  if (length(review_long_ids) < 50L) next
  month_counts = valid[, .(valid_months = uniqueN(month)), by = aid]
  for (method in c("observed_category_months", "qualifying_month_zero_filled")) {
    ann_kr = review_annualise(review_kr_monthly, valid, review_long_ids, method)
    ann_co2e = review_annualise(review_co2e_monthly, valid, review_long_ids, method)
    outcome_result = review_outcomes(ann_kr, ann_co2e, review_long_ids, valid,
      review_kr_monthly, review_co2e_monthly, method)
    data = merge(review_base[aid %in% review_long_ids], outcome_result$outcomes,
      by = "aid", all = FALSE, sort = FALSE)
    data = merge(data, month_counts, by = "aid", all = FALSE, sort = FALSE)
    for (outcome in setdiff(names(outcome_result$outcomes), "aid")) {
      for (specification in c("M5", "M5 + qualifying-month count")) {
        extras = if (specification == "M5") character() else "valid_months"
        model_data = data[complete.cases(data[, c(outcome, "index", review_covariates,
          extras), with = FALSE])]
        if (nrow(model_data) < 50L) next
        row = review_model_row(model_data, outcome, specification = specification,
          extra = extras)
        prevalence = outcome_result$prevalence[outcome_result$prevalence$outcome == outcome]
        review_window_rows[[length(review_window_rows) + 1L]] = cbind(
          data.table(window = window, annualization = method,
            mean_valid_months = mean(month_counts$valid_months),
            median_valid_months = median(month_counts$valid_months),
            analysis_status = "Exploratory matched-window sensitivity",
            purchase_share = prevalence$purchase_share,
            purchase_month_share = prevalence$purchase_month_share,
            expected_qualifying_aid_months = prevalence$expected_qualifying_aid_months,
            category_rows_for_qualifying_months = prevalence$category_rows_for_qualifying_months,
            missing_category_aid_months = prevalence$missing_category_aid_months,
            zero_purchase_aid_months = prevalence$zero_purchase_aid_months,
            positive_purchase_aid_months = prevalence$positive_purchase_aid_months), row)
      }
    }
    review_window_coverage[[paste(window, method, sep = "|")]] = outcome_result$prevalence[
      , `:=`(window = window, mean_valid_months = mean(month_counts$valid_months),
        median_valid_months = median(month_counts$valid_months))]
  }
}
if (!length(review_window_rows)) {
  review_window_rows = list(data.table(
    window = character(), annualization = character(), mean_valid_months = numeric(),
    median_valid_months = numeric(), analysis_status = character(), purchase_share = numeric(),
    outcome = character(), specification = character(), exposure = character(),
    n = integer(), mean = numeric(), estimate = numeric(), se = numeric(), p = numeric(),
    lo = numeric(), hi = numeric()))
}
if (!length(review_window_coverage)) {
  review_window_coverage = list(data.table(outcome = character(),
    n_positive_purchase = integer(), purchase_share = numeric(),
    n_observed_people = integer(), n_sample = integer(),
    expected_qualifying_aid_months = integer(),
    category_rows_for_qualifying_months = integer(), missing_category_aid_months = integer(),
    zero_purchase_aid_months = integer(), positive_purchase_aid_months = integer(),
    purchase_month_share = numeric(), method = character(), window = character(),
    mean_valid_months = numeric(), median_valid_months = numeric()))
}
review_write(rbindlist(review_window_rows, use.names = TRUE, fill = TRUE),
  "review_window_sensitivity.csv")
review_write(rbindlist(review_window_coverage, use.names = TRUE, fill = TRUE),
  "review_window_category_coverage.csv")

# Compare refreshed aviation-sensitive estimates with the frozen 2026-10-22 export.
review_debug("aviation comparison")
review_baseline_export = Sys.getenv("DIGITAL_REVIEW_BASELINE_EXPORT",
  file.path(dirname(out_dir), "2026-10-22"))
review_get_one = function(table, filter) {
  if (is.null(table) || !nrow(table)) return(NULL)
  selected = table[filter]
  if (nrow(selected) != 1L) return(NULL)
  selected
}
review_direct_category_model = function(annual, categories) {
  value = group_annual(annual, categories)
  if (!nrow(value)) return(NULL)
  data = merge(analysis_data[, c("aid", "index", review_covariates), with = FALSE],
    value, by = "aid", all = FALSE, sort = FALSE)
  if (nrow(data) < 50L) return(NULL)
  model = lm(form0, data = data)
  estimate = review_hc3(model, "index")
  data.table(n = nobs(model), per_sd = estimate[["Estimate"]],
    se = estimate[["Std. Error"]], p = estimate[["Pr(>|t|)"]],
    lo = estimate[["Estimate"]] - 1.96 * estimate[["Std. Error"]],
    hi = estimate[["Estimate"]] + 1.96 * estimate[["Std. Error"]])
}
review_direct_current_results = list(
  transport_co2e = review_direct_category_model(cat_annual, transport_co2e),
  aviation_co2e = review_direct_category_model(cat_annual, "aviation_co2e"),
  travel_co2e = review_direct_category_model(cat_annual, "travel_co2e"),
  aviation_spending = review_direct_category_model(kr_annual, "aviation_kr"),
  travel_spending = review_direct_category_model(kr_annual, "travel_kr")
)
review_old_tables = list()
review_old_run_info = NULL
if (dir.exists(review_baseline_export)) {
  for (filename in c("stepwise_table.csv", "volume_margins.csv",
      "decomp_table.csv", "sek_table.csv")) {
    path = file.path(review_baseline_export, filename)
    review_old_tables[[filename]] = if (file.exists(path))
      fread(path) else NULL
  }
  old_manifest_path = file.path(review_baseline_export, "run_info.csv")
  if (file.exists(old_manifest_path)) review_old_run_info = fread(old_manifest_path)
}
review_old_factor = if (!is.null(review_old_run_info) &&
    "aviation_override" %in% names(review_old_run_info)) {
  review_old_run_info$aviation_override[[1]]
} else {
  NA_character_
}
review_old_run_date = if (!is.null(review_old_run_info) &&
    "run_date" %in% names(review_old_run_info)) {
  review_old_run_info$run_date[[1]]
} else {
  NA_character_
}
review_current_results = list(
  total_co2e = review_get_one(review_current_export[["stepwise_table.csv"]],
    review_current_export[["stepwise_table.csv"]]$index_variant == variantlab[["main"]] &
      review_current_export[["stepwise_table.csv"]]$model == "M5_city"),
  total_spending = review_get_one(review_current_export[["volume_margins.csv"]],
    review_current_export[["volume_margins.csv"]]$outcome == "spend_total" &
      review_current_export[["volume_margins.csv"]]$spec == "M5"),
  transport_co2e = review_direct_current_results$transport_co2e,
  aviation_co2e = review_direct_current_results$aviation_co2e,
  travel_co2e = review_direct_current_results$travel_co2e,
  aviation_spending = review_direct_current_results$aviation_spending,
  travel_spending = review_direct_current_results$travel_spending
)
review_old_lookup = list(
  total_co2e = c("stepwise_table.csv", "per_sd"),
  total_spending = c("volume_margins.csv", "per_sd"),
  transport_co2e = c("decomp_table.csv", "per_sd"),
  aviation_co2e = c("decomp_table.csv", "per_sd"),
  travel_co2e = c("decomp_table.csv", "per_sd"),
  aviation_spending = c("sek_table.csv", "per_sd"),
  travel_spending = c("sek_table.csv", "per_sd")
)
review_old_filter = list(
  total_co2e = function(x) x$index_variant == variantlab[["main"]] & x$model == "M5_city",
  total_spending = function(x) x$outcome == "spend_total" & x$spec == "M5",
  transport_co2e = function(x) x$cat == "transport",
  aviation_co2e = function(x) x$cat %in% c("top_aviation_co2e", "aviation_co2e"),
  travel_co2e = function(x) x$cat %in% c("top_travel_co2e", "travel_co2e"),
  aviation_spending = function(x) x$cat %in% c("top_aviation_kr", "aviation_kr"),
  travel_spending = function(x) x$cat %in% c("top_travel_kr", "travel_kr")
)
review_refresh_comparison = rbindlist(lapply(names(review_old_lookup), function(outcome) {
  lookup = review_old_lookup[[outcome]]
  old_table = review_old_tables[[lookup[[1]]]]
  old_row = if (is.null(old_table)) NULL else
    review_get_one(old_table, review_old_filter[[outcome]](old_table))
  current_row = review_current_results[[outcome]]
  old_estimate = if (is.null(old_row)) NA_real_ else old_row[[lookup[[2]]]]
  current_estimate = if (is.null(current_row)) NA_real_ else current_row[["per_sd"]]
  old_n = if (is.null(old_row)) NA_integer_ else old_row[["n"]]
  current_n = if (is.null(current_row)) NA_integer_ else current_row[["n"]]
  data.table(outcome = outcome,
    baseline_export = review_baseline_export,
    baseline_run = review_old_run_date,
    old_aviation_override = review_old_factor,
    current_run_date = format(Sys.Date()), current_aviation_override = review_aviation_factor,
    old_n = old_n, old_estimate_per_sd = old_estimate,
    current_n = current_n, current_estimate_per_sd = current_estimate,
    change_per_sd = current_estimate - old_estimate,
    comparison_status = if (is.na(old_estimate)) "Baseline row not found; supply DIGITAL_REVIEW_BASELINE_EXPORT" else
      if (is.na(current_estimate)) "Current row not found in current export" else "Compared")
}))
review_write(review_refresh_comparison, "review_aviation_refresh_comparison.csv")

# Joint participant bootstrap for the spending/intensity accounting identity.
review_debug("accounting bootstrap")
review_account_data = merge(analysis_data[, c("aid", "index", review_covariates),
  with = FALSE], pers[, .(aid, co2e, spend_goods, intensity)],
  by = "aid", all = FALSE, sort = FALSE)
review_account_columns = c("co2e", "spend_goods", "intensity", "index", review_covariates)
review_account_data = review_account_data[
  complete.cases(review_account_data[, ..review_account_columns])]
review_account_data = review_account_data[co2e > 0 & spend_goods > 0]
stopifnot(nrow(review_account_data) >= 50L, !anyDuplicated(review_account_data$aid))

# Mirror 68_volume_composition.R exactly: component regressions use the
# control_data covariates joined onto pers, and the intensity/spend means are
# taken over the full pers sample. This reproduces volume_composition.csv rather
# than drifting on a covariate-complete subset.
review_account_base = control_data[, c("aid", "index", review_covariates), with = FALSE]
review_account_pers = pers[co2e > 0 & spend_goods > 0,
  .(aid, co2e, spend_goods, intensity)]
stopifnot(nrow(review_account_pers) >= 50L)

review_account_components = function(pers_tbl) {
  d = review_account_base[pers_tbl, on = "aid", nomatch = 0]
  index_beta = function(response) unname(coef(lm(
    reformulate(c("index", review_covariates), response = response), data = d))["index"])
  beta_y = index_beta("co2e")
  beta_s = index_beta("spend_goods")
  beta_i = index_beta("intensity")
  mean_i = mean(pers_tbl$intensity) / 1000
  mean_s = mean(pers_tbl$spend_goods)
  volume_component = mean_i * beta_s
  intensity_component = mean_s * beta_i / 1000
  residual_component = beta_y - volume_component - intensity_component
  c(headline = beta_y, spending_component = volume_component,
    intensity_component = intensity_component, residual = residual_component,
    sum_error = beta_y - volume_component - intensity_component - residual_component)
}

review_account_point = review_account_components(review_account_pers)
review_original_components_table = fread(file.path(out_dir, "volume_composition.csv"))
review_original_components = review_original_components_table[
  match(c("headline_gradient", "volume_component", "composition_component",
    "covariance_residual"), component), estimate]
if (identical(Sys.getenv("DIGITAL_REVIEW_DEBUG"), "1")) {
  message("Accounting point check: recomputed=",
    paste(signif(review_account_point[c("headline", "spending_component",
      "intensity_component", "residual")], 6), collapse = ","),
    "; exported=", paste(signif(review_original_components, 6), collapse = ","))
}
stopifnot(length(review_original_components) == 4L,
  abs(review_account_point[["headline"]] - review_original_components[[1]]) < 1e-4,
  max(abs(review_account_point[c("spending_component", "intensity_component",
    "residual")] - review_original_components[2:4])) < 1e-4,
  abs(review_account_point[["sum_error"]]) < 1e-8)

set.seed(review_seed)
review_account_draws = matrix(NA_real_, nrow = review_bootstraps, ncol = 5L,
  dimnames = list(NULL, names(review_account_point)))
review_n_account = nrow(review_account_pers)
for (b in seq_len(review_bootstraps)) {
  sampled_rows = sample.int(review_n_account, review_n_account, replace = TRUE)
  sampled_pers = review_account_pers[sampled_rows]
  review_account_draws[b, ] = tryCatch(review_account_components(sampled_pers),
    error = function(e) rep(NA_real_, 5L))
}
review_account_bootstrap = rbindlist(lapply(c("headline", "spending_component",
    "intensity_component", "residual", "sum_error"), function(component) {
  draws = review_account_draws[, component]
  draws = draws[is.finite(draws)]
  share_draws = if (component %in% c("headline", "sum_error") ||
      !length(draws)) numeric() else {
    numerator = review_account_draws[, component]
    denominator = review_account_draws[, "headline"]
    values = 100 * numerator / denominator
    values[is.finite(values)]
  }
  data.table(component = component,
    point_estimate = review_account_point[[component]],
    bootstrap_median = if (length(draws)) median(draws) else NA_real_,
    lower_95 = if (length(draws)) quantile(draws, 0.025) else NA_real_,
    upper_95 = if (length(draws)) quantile(draws, 0.975) else NA_real_,
    valid_replicates = length(draws), requested_replicates = review_bootstraps,
    analysis_status = "Exploratory uncertainty analysis for spending/intensity accounting",
    share_of_headline_pct = if (component %in% c("headline", "sum_error")) NA_real_ else
      100 * review_account_point[[component]] / review_account_point[["headline"]],
    share_lower_95_pct = if (length(share_draws)) quantile(share_draws, 0.025) else NA_real_,
    share_upper_95_pct = if (length(share_draws)) quantile(share_draws, 0.975) else NA_real_,
    sample_n = review_n_account)
}))
if (any(review_account_bootstrap$valid_replicates < 0.9 * review_bootstraps)) {
  warning("More than 10% of accounting bootstrap fits failed; inspect output before use.")
}
review_write(review_account_bootstrap, "review_accounting_bootstrap.csv")

# Paired participant bootstrap for the change in exposure slopes after adding
# leisure scores; resampling each fixed common sample preserves the pairing.
review_debug("leisure coefficient bootstrap")
review_bootstrap_pair = function(data, outcome, exposure, added_terms, label) {
  formula_before = reformulate(c(exposure, review_covariates), response = outcome)
  formula_after = reformulate(c(exposure, review_covariates, added_terms), response = outcome)
  model_before = lm(formula_before, data = data)
  model_after = lm(formula_after, data = data)
  point_before = unname(coef(model_before)[[exposure]])
  point_after = unname(coef(model_after)[[exposure]])
  point_difference = point_after - point_before
  point_attenuation = 100 * (point_before - point_after) / point_before
  draws = matrix(NA_real_, nrow = review_bootstraps, ncol = 3L,
    dimnames = list(NULL, c("before", "after", "attenuation_pct")))
  n = nrow(data)
  for (b in seq_len(review_bootstraps)) {
    sample_data = data[sample.int(n, n, replace = TRUE)]
    draws[b, ] = tryCatch({
      b0 = unname(coef(lm(formula_before, data = sample_data))[[exposure]])
      b1 = unname(coef(lm(formula_after, data = sample_data))[[exposure]])
      c(before = b0, after = b1,
        attenuation_pct = if (abs(b0) > 1e-8) 100 * (b0 - b1) / b0 else NA_real_)
    }, error = function(e) c(NA_real_, NA_real_, NA_real_))
  }
  valid = complete.cases(draws)
  draws = draws[valid, , drop = FALSE]
  data.table(outcome = outcome, exposure = exposure, comparison = label,
    n = n, before = point_before, after = point_after,
    difference_after_minus_before = point_difference,
    difference_lower_95 = if (nrow(draws)) quantile(draws[, "after"] - draws[, "before"], 0.025) else NA_real_,
    difference_upper_95 = if (nrow(draws)) quantile(draws[, "after"] - draws[, "before"], 0.975) else NA_real_,
    attenuation_pct = point_attenuation,
    attenuation_lower_95 = if (nrow(draws)) quantile(draws[, "attenuation_pct"], 0.025) else NA_real_,
    attenuation_upper_95 = if (nrow(draws)) quantile(draws[, "attenuation_pct"], 0.975) else NA_real_,
    valid_replicates = nrow(draws), requested_replicates = review_bootstraps)
}

review_adjustment_bootstrap = rbindlist(list(
  review_bootstrap_pair(d_tr, "transport_co2e", "index",
    c("ooh_leisure", "home_leisure"), "Index: add both leisure composites"),
  review_bootstrap_pair(mech_data[!is.na(co2e)], "co2e", "index",
    c("ooh_leisure", "home_leisure"), "Index: add both leisure composites"),
  review_bootstrap_pair(adj, "transport_co2e", "q11b_2",
    "ooh_leisure", "Calls: add out-of-home/social composite"),
  review_bootstrap_pair(adj, "co2e", "q11b_2",
    "ooh_leisure", "Calls: add out-of-home/social composite")
), use.names = TRUE)
review_adjustment_bootstrap[, analysis_status := "Bootstrap uncertainty for descriptive/preregistered adjustment comparisons"]
review_write(review_adjustment_bootstrap, "review_leisure_adjustment_bootstrap.csv")

# Proportional-odds predictions and a cutpoint-slope diagnostic for the three
# preselected endline activities. Probability is standardized over the same
# observed covariate rows at every index value; delta-method bands hold X fixed.
review_debug("ordinal leisure probabilities")
review_probability_items = c("sports_event", "culture_event", "dinner_guests")
review_probability_threshold = 5L
review_probability_curves = list()
review_probability_contrasts = list()
review_cutpoint_diagnostics = list()
review_binary_sensitivity = list()

review_probability_at = function(parameter, model, base_data, index_value, threshold) {
  beta_names = names(coef(model))
  zeta_names = names(model$zeta)
  beta = parameter[beta_names]
  zeta = parameter[zeta_names]
  new_data = copy(base_data)
  new_data[, index := index_value]
  x_matrix = model.matrix(delete.response(terms(model)), data = new_data)
  x_matrix = x_matrix[, beta_names, drop = FALSE]
  cut_name = paste0(threshold - 1L, "|", threshold)
  if (!cut_name %in% zeta_names) stop("Ordinal cutpoint missing: ", cut_name)
  mean(plogis(drop(x_matrix %*% beta) - zeta[[cut_name]]))
}

review_probability_estimate = function(model, data, index_value, threshold = 5L) {
  parameter = c(coef(model), model$zeta)
  covariance = vcov(model)
  covariance = covariance[names(parameter), names(parameter), drop = FALSE]
  estimate = review_probability_at(parameter, model, data, index_value, threshold)
  gradient = numeric(length(parameter))
  names(gradient) = names(parameter)
  for (j in seq_along(parameter)) {
    step = 1e-5 * max(1, abs(parameter[[j]]))
    upper = lower = parameter
    upper[[j]] = upper[[j]] + step
    lower[[j]] = lower[[j]] - step
    gradient[[j]] = (review_probability_at(upper, model, data, index_value, threshold) -
      review_probability_at(lower, model, data, index_value, threshold)) / (2 * step)
  }
  standard_error = sqrt(max(drop(t(gradient) %*% covariance %*% gradient), 0))
  c(estimate = estimate, se = standard_error,
    lower = max(0, estimate - 1.96 * standard_error),
    upper = min(1, estimate + 1.96 * standard_error))
}

review_fit_glm = function(formula, data) {
  captured_warnings = character()
  model = withCallingHandlers(glm(formula, data = data, family = binomial()),
    warning = function(condition) {
      captured_warnings <<- c(captured_warnings, conditionMessage(condition))
      invokeRestart("muffleWarning")
    })
  list(model = model, warning = paste(unique(captured_warnings), collapse = " | "))
}

review_probability_base = merge(review_base[m5_complete == TRUE],
  review_endline_dates[, c("aid", review_probability_items), with = FALSE],
  by = "aid", all = FALSE, sort = FALSE)
for (item in review_probability_items) {
  review_probability_base[!get(item) %in% 1:7, (item) := NA_real_]
}
review_probability_base = review_probability_base[
  complete.cases(review_probability_base[, ..review_probability_items])]
if (nrow(review_probability_base) < 100L) {
  stop("Fewer than 100 respondents have all three valid target E1 activities.")
}

for (item in review_probability_items) {
  item_data = copy(review_probability_base)
  item_data[, response := get(item)]
  item_data[, response_ordered := ordered(response, levels = 1:7)]
  if (nrow(item_data) < 100L || uniqueN(item_data$response) < 3L) {
    stop("Insufficient valid support for ordinal model: ", item)
  }
  ordinal_formula = reformulate(c("index", review_covariates), response = "response_ordered")
  ordinal_model = MASS::polr(ordinal_formula, data = item_data,
    method = "logistic", Hess = TRUE, model = TRUE)
  index_quantiles = quantile(item_data$index, c(0.05, 0.95), na.rm = TRUE)
  index_grid = seq(unname(index_quantiles[[1]]), unname(index_quantiles[[2]]),
    length.out = review_probability_grid_n)
  grid_rows = rbindlist(lapply(index_grid, function(index_value) {
    estimate = review_probability_estimate(ordinal_model, item_data,
      index_value, review_probability_threshold)
    data.table(item = item, n = nobs(ordinal_model), index = index_value,
      threshold = review_probability_threshold,
      event = "At least monthly (codes 5-7)", probability = estimate[["estimate"]],
      lower_95 = estimate[["lower"]], upper_95 = estimate[["upper"]],
      analysis_status = "Exploratory marginal prediction",
      interval_method = "Delta method; standardized over observed covariates")
  }))
  review_probability_curves[[item]] = grid_rows

  low_value = unname(index_quantiles[[1]])
  high_value = unname(index_quantiles[[2]])
  low_probability = review_probability_estimate(ordinal_model, item_data,
    low_value, review_probability_threshold)
  high_probability = review_probability_estimate(ordinal_model, item_data,
    high_value, review_probability_threshold)
  parameter = c(coef(ordinal_model), ordinal_model$zeta)
  covariance = vcov(ordinal_model)[names(parameter), names(parameter), drop = FALSE]
  delta = function(parameter) {
    review_probability_at(parameter, ordinal_model, item_data, high_value,
      review_probability_threshold) -
      review_probability_at(parameter, ordinal_model, item_data, low_value,
        review_probability_threshold)
  }
  gradient = vapply(seq_along(parameter), function(j) {
    step = 1e-5 * max(1, abs(parameter[[j]]))
    upper = lower = parameter
    upper[[j]] = upper[[j]] + step
    lower[[j]] = lower[[j]] - step
    (delta(upper) - delta(lower)) / (2 * step)
  }, numeric(1))
  contrast = delta(parameter)
  contrast_se = sqrt(max(drop(t(gradient) %*% covariance %*% gradient), 0))
  review_probability_contrasts[[item]] = data.table(item = item,
    n = nobs(ordinal_model), contrast = "P(Y >= 5) at index P95 minus P5",
    index_p05 = low_value, index_p95 = high_value,
    probability_p05 = low_probability[["estimate"]],
    probability_p05_lower = low_probability[["lower"]],
    probability_p05_upper = low_probability[["upper"]],
    probability_p95 = high_probability[["estimate"]],
    probability_p95_lower = high_probability[["lower"]],
    probability_p95_upper = high_probability[["upper"]],
    difference_probability_points = 100 * contrast,
    difference_lower_95_pp = 100 * (contrast - 1.96 * contrast_se),
    difference_upper_95_pp = 100 * (contrast + 1.96 * contrast_se),
    analysis_status = "Exploratory ordinal-model contrast",
    interval_method = "Delta method; standardized over observed covariates")

  response_integer = as.integer(item_data$response_ordered)
  for (cutpoint in seq_len(6L)) {
    item_data[, above_cutpoint := as.integer(response_integer > cutpoint)]
    glm_result = review_fit_glm(reformulate(c("index", review_covariates),
      response = "above_cutpoint"), data = item_data)
    binary_model = glm_result$model
    if (!binary_model$converged || is.na(coef(binary_model)[["index"]])) {
      review_cutpoint_diagnostics[[length(review_cutpoint_diagnostics) + 1L]] =
        data.table(item = item, cutpoint = cutpoint,
          binary_outcome = paste0("Response > ", cutpoint), n = nobs(binary_model),
          log_odds_per_index_sd = NA_real_, se = NA_real_, p = NA_real_,
          lo = NA_real_, hi = NA_real_, converged = binary_model$converged,
          warnings = glm_result$warning,
          analysis_status = "Exploratory cutpoint diagnostic; inspect convergence")
      next
    }
    estimate = review_hc3(binary_model, "index")
    review_cutpoint_diagnostics[[length(review_cutpoint_diagnostics) + 1L]] = data.table(
      item = item, cutpoint = cutpoint, binary_outcome = paste0("Response > ", cutpoint),
      n = nobs(binary_model), log_odds_per_index_sd = estimate[["Estimate"]],
      se = estimate[["Std. Error"]], p = estimate[["Pr(>|z|)"]],
      lo = estimate[["Estimate"]] - 1.96 * estimate[["Std. Error"]],
      hi = estimate[["Estimate"]] + 1.96 * estimate[["Std. Error"]],
      converged = binary_model$converged, warnings = glm_result$warning,
      analysis_status = "Exploratory cutpoint diagnostic; not a formal proportional-odds test",
      role = "Descriptive proportional-odds slope diagnostic, not a formal test")
  }

  item_data[, at_least_monthly := as.integer(response >= review_probability_threshold)]
  binary_formula = reformulate(c("index", review_covariates), response = "at_least_monthly")
  binary_result = review_fit_glm(binary_formula, data = item_data)
  binary_sensitivity_model = binary_result$model
  binary_estimate = review_hc3(binary_sensitivity_model, "index")
  review_binary_sensitivity[[item]] = data.table(item = item, n = nobs(binary_sensitivity_model),
    threshold = "At least monthly (codes 5-7)",
    odds_ratio_per_index_sd = exp(binary_estimate[["Estimate"]]),
    odds_ratio_lower_95 = exp(binary_estimate[["Estimate"]] -
      1.96 * binary_estimate[["Std. Error"]]),
    odds_ratio_upper_95 = exp(binary_estimate[["Estimate"]] +
      1.96 * binary_estimate[["Std. Error"]]),
    p = binary_estimate[["Pr(>|z|)"]], converged = binary_sensitivity_model$converged,
    warnings = binary_result$warning,
    analysis_status = "Exploratory binary-threshold sensitivity")
}
review_probability_curves = rbindlist(review_probability_curves)
review_probability_contrasts = rbindlist(review_probability_contrasts)
review_cutpoint_diagnostics = rbindlist(review_cutpoint_diagnostics, use.names = TRUE,
  fill = TRUE)
review_binary_sensitivity = rbindlist(review_binary_sensitivity)
review_write(review_probability_curves, "review_leisure_probability_curves.csv")
review_write(review_probability_contrasts, "review_leisure_probability_contrasts.csv")
review_write(review_cutpoint_diagnostics, "review_leisure_proportional_odds_diagnostics.csv")
review_write(review_binary_sensitivity, "review_leisure_monthly_binary_sensitivity.csv")

review_probability_plot = ggplot(review_probability_curves,
  aes(x = index, y = probability, colour = item, fill = item)) +
  geom_ribbon(aes(ymin = lower_95, ymax = upper_95), alpha = 0.13,
    colour = NA) +
  geom_line(linewidth = 0.8) +
  facet_wrap(~ item, nrow = 1, labeller = label_value) +
  scale_colour_manual(values = c(sports_event = "#007C83", culture_event = "#C44E52",
    dinner_guests = "#1F4E79"), guide = "none") +
  scale_fill_manual(values = c(sports_event = "#007C83", culture_event = "#C44E52",
    dinner_guests = "#1F4E79"), guide = "none") +
  scale_y_continuous(labels = scales::label_percent(accuracy = 1),
    limits = c(0, 1)) +
  labs(x = "Digital-practice index (standard deviations)",
    y = "Adjusted probability of activity at least monthly") +
  theme_minimal(base_size = 11) + theme(panel.grid.minor = element_blank(),
    panel.grid.major.x = element_blank(), strip.text = element_text(face = "bold"))
ggsave(file.path(out_dir, "review_leisure_probabilities.pdf"), review_probability_plot,
  width = 9, height = 3.7, device = grDevices::pdf, useDingbats = FALSE, bg = "white")

# Accounting and leisure bootstrap outputs are aggregate summaries only.
review_bootstrap_audit = data.table(
  procedure = c("Accounting component bootstrap", "Paired leisure-adjustment bootstrap"),
  replicates_requested = review_bootstraps,
  seed = review_seed,
  resampling_unit = "Participant",
  interval = "Percentile 95%",
  accounting_valid_replicates = review_account_bootstrap$valid_replicates[1],
  minimum_leisure_valid_replicates = min(review_adjustment_bootstrap$valid_replicates),
  maximum_leisure_valid_replicates = max(review_adjustment_bootstrap$valid_replicates))
review_write(review_bootstrap_audit, "review_bootstrap_run_settings.csv")

review_code_commit = tryCatch({
  git_hash = system2("git", c("rev-parse", "HEAD"), stdout = TRUE, stderr = FALSE)
  if (length(git_hash)) git_hash[[1]] else NA_character_
}, error = function(e) NA_character_)
review_run_info = data.table(
  run_date = format(Sys.Date()), r_version = R.version.string,
  out_dir = out_dir, git_commit_at_run = review_code_commit,
  review_thresholds_sek = paste(review_thresholds, collapse = " "),
  main_threshold_sek = 3000, min_qualifying_months = min_months,
  window_definitions = "main 12-month 372-day window; matched exact 12- and 24-calendar-month windows",
  annualization_methods = "observed category-months; qualifying-month denominator with zero-filled category months",
  review_bootstrap_replicates = review_bootstraps,
  review_probability_grid_points = review_probability_grid_n,
  review_bootstrap_seed = review_seed,
  aviation_co2e_per_sek = review_aviation_factor,
  main_index_scale = "pooled M5 reference index SD from R/40_control_vars.R",
  review_threshold_reference_reproduced = TRUE,
  data_scope = Sys.getenv("DIGITAL_REVIEW_DATA_SCOPE",
    unset = "TRE linked data expected; verify from RUN_TRE.R"),
  person_level_outputs = FALSE)
review_write(review_run_info, "review_run_info.csv")
cat("Review analyses 78 complete: stream, index, threshold, window, bootstrap and probability tables written to ",
  out_dir, "\n", sep = "")
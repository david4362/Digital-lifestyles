library(data.table)

endline_latest = survey_endline[order(aid, submitdate), .SD[.N], by = aid]

# Convert the E4 hours and minutes fields into daily screen time in hours, and drop values above 18 hours per day.
q21_cols = sort(grep("^q21_(1|2)comment", names(endline_latest), value = TRUE))
screen_raw = endline_latest[, c("aid", ..q21_cols)]
setnames(screen_raw, q21_cols, c("hours", "minutes"))
screen_raw[, hours := as.integer(hours)]
screen_raw[, minutes := as.integer(minutes)]
screen_raw[, time := hours + minutes * (1 / 60)]

screen_valid = screen_raw[0 <= time & time <= 18]
screen_time = screen_valid[demographics_unique, on = "aid", nomatch = 0]

item_battery = survey_latest[, c("aid", q11_cols), with = FALSE]
users_latest = users[order(aid, date), .SD[.N], by = aid]

# Join and center the control variables from the register, demographics, and app profile tables, then collapse to one row per participant.
control_data = keep[scb, on = "aid", nomatch = 0]
control_data[, density := log(density) - mean(log(density), na.rm = TRUE)]
control_data[, education := factor(fcase(
  Sun2020Niva < 300, "Grundskola",
  Sun2020Niva < 400, "Gymnasium",
  Sun2020Niva < 500, "Eftergymnasial <2 år",
  Sun2020Niva < 600, "Eftergymnasial >=2 år",
  Sun2020Niva >= 600, "Forskare"
))]

control_data = control_data[demographics_unique, on = "aid", nomatch = 0]
control_data[, age_years := age]
control_data[, age := age - mean(age, na.rm = TRUE)]
control_data[, major_city := fifelse(postort %in% c("Stockholm", "Göteborg", "Malmö"), TRUE, FALSE)]

control_data = control_data[
  users_latest[, .(aid, `income-level`, profile.field_profile_household_adults, profile.field_profile_household_children)],
  on = "aid", nomatch = 0]
control_data[, hh_size := profile.field_profile_household_adults + profile.field_profile_household_children]
control_data[, children := factor(profile.field_profile_household_children > 0)]
control_data[, income := log1p(`income-level`) - mean(log1p(`income-level`), na.rm = TRUE)]
control_data[, income_q := cut(`income-level`,
  quantile(`income-level`, probs = seq(0, 1, 0.2), na.rm = TRUE),
  labels = paste0("Q", 1:5), include.lowest = TRUE)]
control_data[, income_scb := log1p(pmax(DispInk04, 0)) - mean(log1p(pmax(DispInk04, 0)), na.rm = TRUE)]

# Left-join bank income so that participants without bank income remain in the table for the missingness check.
control_data = unique(control_data[, c("aid", "age", "age_years", "gender", "income", "income_q", "income_scb",
  "density", "hh_size", "children", "education", "major_city", "deso"), with = FALSE])
control_data = person_bank[, .(aid, income_bank_raw)][control_data, on = "aid"]
control_data[, income_bank := log1p(income_bank_raw) - mean(log1p(income_bank_raw), na.rm = TRUE)]
control_data[, income_bank_raw := NULL]

# Freeze the complete-case sample on all covariates so that every model from M0 to M5 uses the same participants.
lm_formula = paste("co2e", paste(c("age", "gender", "income", "income_scb",
  "income_bank", "density", "index", "hh_size", "children", "education",
  "major_city"), collapse = "+"), sep = "~")
covariate_vars = setdiff(all.vars(as.formula(lm_formula)), c("co2e", "index"))

lm_data = control_data[emissions, on = "aid", nomatch = 0]

missingness = rbindlist(lapply(covariate_vars, function(v) {
  data.table(variable = v, n_missing = sum(is.na(lm_data[[v]])))
}))
fwrite(missingness, file.path(out_dir, "model_missingness.csv"))

analysis_data = lm_data[complete.cases(lm_data[, ..covariate_vars])]

# Standardize each survey item using the mean and standard deviation from the analysis sample, average the answered items, and re-standardize the composite.
analysis_items = item_battery[analysis_data[, .(aid)], on = "aid", nomatch = 0]
mu_items = unlist(analysis_items[, lapply(.SD, mean, na.rm = TRUE), .SDcols = q11_cols])
sd_items = unlist(analysis_items[, lapply(.SD, sd, na.rm = TRUE), .SDcols = q11_cols])
z_items = copy(item_battery)
z_items[, (q11_cols) := Map(function(x, m, s) (x - m) / s,
  .SD, mu_items, sd_items), .SDcols = q11_cols]
z_items = z_items[aid %in% answered_survey$aid]

z_items[, index_raw := rowMeans(.SD, na.rm = TRUE), .SDcols = index_main_items]
z_items[, index_nocalls_raw := rowMeans(.SD, na.rm = TRUE), .SDcols = index_nocalls_items]

an_join = z_items[, .(aid, index_raw, index_nocalls_raw)][analysis_data, on = "aid"]
z_items[, index := (index_raw - mean(an_join$index_raw)) / sd(an_join$index_raw)]
z_items[, index_nocalls := (index_nocalls_raw - mean(an_join$index_nocalls_raw)) /
  sd(an_join$index_nocalls_raw)]

# Regress daily screen time on the standardized index to obtain the number of screen-time hours per standard deviation of the index.
device_time = screen_time[z_items, on = "aid", nomatch = 0][
  , .(aid, time, index, age, gender)]
dt_lm = lm(time ~ index, data = device_time)
dt_lm_controls = lm(time ~ index + age + gender, data = device_time)
dt_coefs = coef(dt_lm)
h_per_sd = dt_coefs[["index"]]
z_items[, hours_est := dt_coefs[["(Intercept)"]] + dt_coefs[["index"]] * index]

analysis_data = z_items[, c("aid", ..q11_cols, "index", "index_nocalls", "index_raw", "hours_est")][
  analysis_data, on = "aid"]
control_data = z_items[, .(aid, index, hours_est)][control_data, on = "aid"]

item_sds_check = unlist(analysis_data[, lapply(.SD, sd, na.rm = TRUE), .SDcols = q11_cols])
item_scaling_check = data.table(
  item = q11_cols,
  n = unlist(analysis_data[, lapply(.SD, function(x) sum(!is.na(x))), .SDcols = q11_cols]),
  mean = unlist(analysis_data[, lapply(.SD, mean, na.rm = TRUE), .SDcols = q11_cols]),
  sd = item_sds_check
)
fwrite(item_scaling_check, file.path(out_dir, "item_scaling_check.csv"))

e4_data = analysis_data[device_time[, .(aid, time)], on = "aid", nomatch = 0]
form0 = as.formula(sub("^co2e", "y", lm_formula))

m5_row = function(d, ycol, spec = "M5", extra = NULL) {
  f = sub("^co2e", ycol, lm_formula)
  if (!is.null(extra)) f = paste(f, "+", extra)
  m = lm(as.formula(f), d)
  ct = coeftest(m, vcov. = vcovHC(m, type = "HC3"))["index", ]
  data.table(outcome = ycol, spec = spec, n = nobs(m), mean = mean(d[[ycol]]),
    per_sd = ct[["Estimate"]], se = ct[["Std. Error"]], p = ct[["Pr(>|t|)"]],
    per_hour = ct[["Estimate"]] / h_per_sd, se_hour = ct[["Std. Error"]] / h_per_sd)
}

fit_row = function(d, outcome, spec, form = form0) {
  m = lm(form, d)
  ct = coeftest(m, vcov. = vcovHC(m, type = "HC3"))["index", ]
  data.table(outcome = outcome, spec = spec, n = nobs(m), mean = mean(d$y),
    per_sd = ct[["Estimate"]], se = ct[["Std. Error"]], p = ct[["Pr(>|t|)"]],
    per_hour = ct[["Estimate"]] / h_per_sd)
}

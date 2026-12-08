library(data.table)
library(sandwich)
library(lmtest)

# Estimate the M5 rent slope among participants who pay positive rent in every interior valid month, excluding the first and last month.
km = keep[order(aid, month)][, .(aid, month, i = seq_len(.N), m = .N), by = aid]
interior = km[i > 1 & i < m]
n_interior = interior[, .(n_interior = uniqueN(month)), by = aid]

rent_months = monthly_kr[category == "rent_kr" & kr > 0][
  interior, on = .(aid, month), nomatch = 0][, .(n_rent = uniqueN(month)), by = aid]

obs = rent_months[n_interior, on = "aid"]
obs[is.na(n_rent), n_rent := 0]
obs = obs[analysis_data, on = "aid", nomatch = 0]
obs[, share_rent := n_rent / n_interior]
obs[, stable := n_rent == n_interior]

mr = monthly_kr[category == "rent_kr" & kr > 0][keep, on = .(aid, month), nomatch = 0][
  obs[stable == TRUE, .(aid)], on = "aid", nomatch = 0]
cv = mr[, .(cv_rent = sd(kr) / mean(kr)), by = aid]

rent_diag = data.table(
  n = nrow(obs),
  n_stable = obs[, sum(stable)],
  share_stable = obs[, mean(stable)],
  median_share_interior_months = obs[, median(share_rent)],
  median_cv_monthly_rent = median(cv$cv_rent))
fwrite(rent_diag, file.path(out_dir, "rent_stability_diag.csv"))

kr_annual = annualise(monthly_kr[category %notin% excluded_kr], "kr")
rent = kr_annual[category == "rent_kr", .(aid, rent = y)]
d_rent = rent[obs[stable == TRUE], on = "aid"]

m_rent = lm(as.formula(sub("^co2e", "rent", lm_formula)), data = d_rent)
ct_rent = coeftest(m_rent, vcov. = vcovHC(m_rent, type = "HC3"))["index", ]

rent_stable = data.table(
  outcome = "Rent among stable renters (SEK/yr)",
  n = nobs(m_rent), mean = mean(d_rent$rent),
  per_sd = ct_rent[["Estimate"]], se = ct_rent[["Std. Error"]], p = ct_rent[["Pr(>|t|)"]],
  per_hour = ct_rent[["Estimate"]] / h_per_sd)
rent_stable[, `:=`(lo = per_sd - 1.96 * se, hi = per_sd + 1.96 * se)]
fwrite(rent_stable, file.path(out_dir, "rent_stable.csv"))

# Test whether student status, housing allowance, family type, housing type, and car ownership account for the M5 emissions slopes.
tenure_data = analysis_data[
  users_latest[, .(`aid`, hometype = `profile.hometype`, ncars = `profile.ncars`)],
  on = "aid", nomatch = 0][
  scb[, .(aid, FoDelt, HSDelt, StudDelt, BostBidrFam, FamTypF, Civil)],
  on = "aid", nomatch = 0]

tenure_data[, student := as.integer(
  rowSums(cbind(FoDelt == 1, HSDelt == 1, StudDelt > 0), na.rm = TRUE) > 0)]
tenure_data[, bostbidr := as.integer(!is.na(BostBidrFam) & BostBidrFam > 0)]
tenure_data[, carless := as.integer(ncars == 0)]
tenure_data[, FamTypF := factor(FamTypF)]
tenure_data[, hometype := factor(hometype)]

tenure_data = tenure_data[complete.cases(tenure_data[, .(hometype, ncars, FoDelt, HSDelt, FamTypF)])]

tenure_data[, dig_q := cut(index, quantile(index, probs = seq(0, 1, 0.2), na.rm = TRUE),
  labels = paste0("D", 1:5), include.lowest = TRUE)]

tenure_desc = rbindlist(lapply(paste0("D", 1:5), function(q) {
  d = tenure_data[dig_q == q]
  rbind(
    data.table(quintile = q, variable = "n", level = "", value = nrow(d)),
    data.table(quintile = q, variable = "share_student", level = "", value = mean(d$student)),
    data.table(quintile = q, variable = "share_bostbidr", level = "", value = mean(d$bostbidr)),
    data.table(quintile = q, variable = "mean_ncars", level = "", value = mean(d$ncars)),
    data.table(quintile = q, variable = "share_carless", level = "", value = mean(d$carless)),
    d[, .(value = .N / nrow(d)), by = .(level = as.character(hometype))][, `:=`(quintile = q, variable = "hometype")],
    d[, .(value = .N / nrow(d)), by = .(level = as.character(FamTypF))][, `:=`(quintile = q, variable = "famtyp")],
    d[, .(value = .N / nrow(d)), by = .(level = as.character(Civil))][, `:=`(quintile = q, variable = "civil")]
  )
}))
setcolorder(tenure_desc, c("quintile", "variable", "level", "value"))
fwrite(tenure_desc, file.path(out_dir, "tenure_desc.csv"))

cat_annual = annualise(monthly_co2e, "co2e")
outcomes = list(total = NULL, transport = transport_co2e, ecom = ecom_co2e,
  restaurant = "restaurant_co2e")

form_plus = update(form0, . ~ . + student + FamTypF + hometype + ncars + bostbidr)

tenure_sens = rbindlist(lapply(names(outcomes), function(outcome) {
  d = tenure_data[, .(aid, age, gender, income, income_scb, income_bank, density,
    index, hh_size, children, education, major_city,
    student, FamTypF, hometype, ncars, bostbidr)]
  if (is.null(outcomes[[outcome]])) {
    d = d[emissions, on = "aid", nomatch = 0][, y := co2e]
  } else {
    d = d[group_annual(cat_annual, outcomes[[outcome]]), on = "aid", nomatch = 0]
  }
  rbind(fit_row(d, outcome, "M5"),
    fit_row(d, outcome, "M5+tenure", form_plus))
}))
tenure_sens[, `:=`(lo = per_sd - 1.96 * se, hi = per_sd + 1.96 * se)]
fwrite(tenure_sens, file.path(out_dir, "tenure_sensitivity.csv"))

strata = list(student = c("non-student", "student"),
  bostbidr = c("no housing allowance", "housing allowance"),
  carless = c("car owners", "carless"))
strat_outcomes = list(total = NULL, transport = transport_co2e, ecom = ecom_co2e)

tenure_strat = rbindlist(lapply(names(strata), function(s) {
  rbindlist(lapply(names(strat_outcomes), function(outcome) {
    rbindlist(lapply(0:1, function(v) {
      d = tenure_data[get(s) == v]
      d = d[, .(aid, age, gender, income, income_scb, income_bank, density,
        index, hh_size, children, education, major_city)]
      if (is.null(strat_outcomes[[outcome]])) {
        d = d[emissions, on = "aid", nomatch = 0][, y := co2e]
      } else {
        d = d[group_annual(cat_annual, strat_outcomes[[outcome]]), on = "aid", nomatch = 0]
      }
      m = lm(form0, d)
      ct = coeftest(m, vcov. = vcovHC(m, type = "HC3"))["index", ]
      data.table(group = s, level = strata[[s]][v + 1], outcome = outcome,
        n = nobs(m), mean = mean(d$y),
        per_sd = ct[["Estimate"]], se = ct[["Std. Error"]], p = ct[["Pr(>|t|)"]],
        per_hour = ct[["Estimate"]] / h_per_sd)
    }))
  }))
}))
tenure_strat[, `:=`(lo = per_sd - 1.96 * se, hi = per_sd + 1.96 * se)]
fwrite(tenure_strat, file.path(out_dir, "tenure_strat.csv"))

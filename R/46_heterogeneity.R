library(data.table)
library(sandwich)
library(lmtest)
library(ggplot2)
library(patchwork)

# Estimate subgroup slopes by age group, gender, and city status from M5 interaction models using the delta method.
bands = demographics_unique[, .(aid, band = cut(age, c(18, 30, 45, 65, Inf),
  labels = c("18-29", "30-44", "45-64", "65+"), right = FALSE))]
d = analysis_data[bands, on = "aid", nomatch = 0]
d[, gender := factor(gender)]

level_rows = function(m, v, lv) {
  V = vcovHC(m, type = "HC3")
  cf = coef(m)
  rbindlist(lapply(lv, function(l) {
    if (l == lv[1]) {
      est = cf[["index"]]
      se = sqrt(V["index", "index"])
    } else {
      nm = intersect(names(cf), c(paste0(v, l, ":index"), paste0("index:", v, l)))[1]
      est = cf[["index"]] + cf[[nm]]
      se = sqrt(V["index", "index"] + V[nm, nm] + 2 * V["index", nm])
    }
    data.table(mod = v, level = l, n = nobs(m), est = est, se = se,
      p = 2 * pt(-abs(est / se), df = df.residual(m)), per_sd = est,
      per_hour = est / h_per_sd)
  }))
}

m_band = lm(update(as.formula(lm_formula), ". ~ . + index:band"), d)
m_gender = lm(update(as.formula(lm_formula), ". ~ . + index:gender"), d)
m_city = lm(update(as.formula(lm_formula), ". ~ . + index:major_city"), d)

margins = rbind(
  level_rows(m_band, "band", levels(d$band)),
  level_rows(m_gender, "gender", levels(d$gender)),
  level_rows(m_city, "major_city", c("FALSE", "TRUE")))
margins[, `:=`(lo = est - 1.96 * se, hi = est + 1.96 * se)]
fwrite(margins, file.path(out_dir, "het_margins.csv"))

modttl = c(band = "Age group", gender = "Gender", major_city = "Major city")
het_panels = lapply(c("band", "gender", "major_city"), function(v) {
  s = margins[mod == v]
  lvl = s$level
  lvl[lvl == "Man"] <- "Men"
  lvl[lvl == "Kvinna"] <- "Women"
  lvl[lvl == "TRUE"] <- "Major city"
  lvl[lvl == "FALSE"] <- "Outside major cities"
  forest_plot(s[, .(label = lvl, est = est, lo = lo, hi = hi)],
    "kg CO2e per index SD", modttl[[v]], point_col = "#1f4e79",
    ci_col = "#1f4e79", ci_lwd = 1.6)
})
ggsave(file.path(out_dir, "het_plot.png"), wrap_plots(het_panels, nrow = 1),
  width = 10, height = 4.17, dpi = 120)

# Test interaction terms between the digital index and gender, major-city residence, and income quintile.
interaction_rows = function(form, data, spec) {
  m = lm(as.formula(form), data = data)
  ct = coeftest(m, vcov. = vcovHC(m, type = "HC3"))
  i = grep(":", rownames(ct))
  data.table(specification = spec, term = rownames(ct)[i], n = nobs(m),
    estimate = ct[i, "Estimate"], se = ct[i, "Std. Error"], p = ct[i, "Pr(>|t|)"],
    per_sd = ct[i, "Estimate"], per_hour = ct[i, "Estimate"] / h_per_sd)
}

ecom_annual = annualise(monthly_co2e, "co2e")[category %in% ecom_co2e, .(ecom = sum(y)), by = aid]
ecom_data = ecom_annual[analysis_data, on = "aid", nomatch = 0]

het_interactions = rbind(
  interaction_rows(paste0(lm_formula, " + index:gender"), analysis_data,
    "co2e, M5 + index x gender"),
  interaction_rows(paste0(lm_formula, " + index:major_city"), analysis_data,
    "co2e, M5 + index x major city"),
  interaction_rows(sub("co2e", "ecom", paste0(lm_formula, " + index:income_q")), ecom_data,
    "ecom co2e, M5 + index x income quintile"))
fwrite(het_interactions, file.path(out_dir, "het_interactions.csv"))

# Test the joint significance of the interaction terms between the digital index and the four age groups.
d_band = d[!is.na(band)]
d_band[, band := factor(band, levels = c("18-29", "30-44", "45-64", "65+"))]
m_age_joint = lm(update(as.formula(lm_formula), . ~ . + index:band), data = d_band)
ct_band = coeftest(m_age_joint, vcov. = vcovHC(m_age_joint, type = "HC3"))
V_band = vcovHC(m_age_joint, type = "HC3")
b_band = coef(m_age_joint)
interact = grep(":", names(b_band), value = TRUE)
interact = interact[grepl("band", interact)]
q = length(interact)
W = as.numeric(t(b_band[interact]) %*% solve(V_band[interact, interact, drop = FALSE]) %*% b_band[interact])
Fstat = W / q
df2 = df.residual(m_age_joint)

term_names = c("index", interact)
term_rows = data.table(
  term = c("index (reference: 18-29)", interact),
  n = nobs(m_age_joint),
  estimate = ct_band[term_names, "Estimate"],
  se = ct_band[term_names, "Std. Error"],
  statistic = "t",
  stat = ct_band[term_names, "t value"],
  df1 = NA_integer_,
  df2 = df2,
  p = ct_band[term_names, "Pr(>|t|)"]
)
joint = data.table(
  term = "joint index x age band",
  n = nobs(m_age_joint),
  estimate = Fstat,
  se = NA_real_,
  statistic = "F",
  stat = Fstat,
  df1 = q,
  df2 = df2,
  p = pf(Fstat, q, df2, lower.tail = FALSE)
)
age_band_interaction = rbind(term_rows, joint)
age_band_interaction[, `:=`(
  lo = fifelse(statistic == "t", estimate - 1.96 * se, NA_real_),
  hi = fifelse(statistic == "t", estimate + 1.96 * se, NA_real_),
  n_outside_bands = nrow(analysis_data) - nrow(d_band)
)]
fwrite(age_band_interaction, file.path(out_dir, "age_band_interaction.csv"))

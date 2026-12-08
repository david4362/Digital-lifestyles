library(data.table)
library(sandwich)
library(lmtest)
library(ggplot2)

# Compare category emissions slopes for social media against combined gaming and console use.
cat_annual = annualise(monthly_co2e, "co2e")
category_targets = list(
  transport = transport_co2e,
  ecom = ecom_co2e,
  digital = digital_co2e,
  restaurant = "restaurant_co2e"
)

item_data = copy(analysis_data)
item_data[, social_media := q11b_3]
item_data[, gaming := q11b_5 + q11_4]

form_y = sub("^co2e", "y", lm_formula)

social_games = rbindlist(lapply(names(category_targets), function(outcome) {
  yy = group_annual(cat_annual, category_targets[[outcome]])
  d = item_data[yy, on = "aid", nomatch = 0]

  social_model = lm(as.formula(sub("index", "social_media", form_y, fixed = TRUE)), data = d)
  social_ct = coeftest(social_model, vcov. = vcovHC(social_model, type = "HC3"))["social_media", ]
  gaming_model = lm(as.formula(sub("index", "gaming", form_y, fixed = TRUE)), data = d)
  gaming_ct = coeftest(gaming_model, vcov. = vcovHC(gaming_model, type = "HC3"))["gaming", ]

  rbind(
    data.table(
      outcome = outcome,
      exposure = "Social media q11b_3",
      n = nobs(social_model),
      estimate = social_ct[["Estimate"]],
      se = social_ct[["Std. Error"]],
      p = social_ct[["Pr(>|t|)"]]
    ),
    data.table(
      outcome = outcome,
      exposure = "Gaming q11b_5 + q11_4",
      n = nobs(gaming_model),
      estimate = gaming_ct[["Estimate"]],
      se = gaming_ct[["Std. Error"]],
      p = gaming_ct[["Pr(>|t|)"]]
    )
  )
}))
social_games[, `:=`(lo = estimate - 1.96 * se, hi = estimate + 1.96 * se)]
fwrite(social_games, file.path(out_dir, "social_games.csv"))

# Estimate a separate M5 slope on total emissions for each of the 13 survey items and adjust p-values using the Benjamini-Hochberg method.
item_names = c(paste0("q11_", 1:5), paste0("q11b_", 1:8))
item_labels = c(
  q11_1 = "Computer", q11_2 = "Smartphone", q11_3 = "TV",
  q11_4 = "Game console", q11_5 = "Tablet",
  q11b_1 = "Streaming", q11b_2 = "Calls", q11b_3 = "Social media",
  q11b_4 = "Information search", q11b_5 = "Gaming",
  q11b_6 = "Digital reading", q11b_7 = "E-commerce", q11b_8 = "Online selling")
item_level = rbindlist(lapply(item_names, function(item) {
  m = lm(as.formula(sub("index", item, lm_formula, fixed = TRUE)), data = analysis_data)
  ct = coeftest(m, vcov. = vcovHC(m, type = "HC3"))[item, ]
  data.table(
    item = item,
    n = nobs(m),
    estimate = ct[["Estimate"]],
    se = ct[["Std. Error"]],
    p = ct[["Pr(>|t|)"]]
  )
}))
item_level[, label := item_labels[item]]
item_level[, in_main_index := item %in% index_main_items]
item_level[, p_bh := p.adjust(p, method = "BH")]
item_level[, significant_bh := p_bh < 0.05]
item_level[, `:=`(lo = estimate - 1.96 * se, hi = estimate + 1.96 * se)]
fwrite(item_level, file.path(out_dir, "item_level.csv"))

fig = item_level[match(rev(item_names), item), .(
  label = unname(item_labels[item]), est = estimate, lo = lo, hi = hi,
  sig = significant_bh)]
ggsave(file.path(out_dir, "item_level_forest.png"),
  forest_plot(fig, "kg CO2e per one-SD item increase (HC3 95% CI)",
    "Item-level digital gradients",
    point_col = ifelse(fig$sig, "steelblue", "grey50")),
  width = 8.33, height = 5.83, dpi = 120)

# Estimate M5 spending slopes in SEK for social media, gaming, and the re-standardized sum of gaming and console use.
d_sek = copy(analysis_data)
d_sek[, gaming_plus_console := as.vector(scale(q11b_5 + q11_4))]
exposures = c(social_media = "q11b_3", gaming = "q11b_5",
  gaming_plus_console = "gaming_plus_console")

kr_annual = annualise(monthly_kr[category %notin% excluded_kr], "kr")
outcomes = list(
  restaurants = "restaurant_kr",
  transport = transport_kr,
  ecom_goods = ecom_kr,
  digital_services = digital_kr)

social_spending_sek = rbindlist(lapply(names(exposures), function(expo_name) {
  expo = exposures[[expo_name]]
  rbindlist(lapply(names(outcomes), function(outcome) {
    yy = group_annual(kr_annual, outcomes[[outcome]])
    dd = d_sek[yy, on = "aid", nomatch = 0]
    dd = dd[complete.cases(dd[, c(expo, "y", covariate_vars), with = FALSE])]
    f = sub("^co2e", "y", sub("index", expo, lm_formula, fixed = TRUE))
    m = lm(as.formula(f), data = dd)
    ct = coeftest(m, vcov. = vcovHC(m, type = "HC3"))[expo, ]
    est = ct[["Estimate"]]
    se = ct[["Std. Error"]]
    data.table(exposure = expo_name, outcome = outcome, unit = "SEK/yr",
      n = nobs(m), mean = mean(dd$y),
      per_sd = est, se = se, p = ct[["Pr(>|t|)"]],
      lo = est - 1.96 * se, hi = est + 1.96 * se,
      pct_of_mean = 100 * est / mean(dd$y))
  }))
}))
fwrite(social_spending_sek, file.path(out_dir, "social_spending_sek.csv"))

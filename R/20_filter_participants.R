library(data.table)

survey_latest = survey[order(aid, submitdate), .SD[.N], by = aid]

# Exclude e-commerce in q11b_7 and online selling in q11b_8 from the main index because they measure purchasing directly.
q11_cols = grep("^q11(b_[1-8]|_[1-5])$", names(survey_latest), value = TRUE)
index_main_items = setdiff(q11_cols, c("q11b_7", "q11b_8"))
index_nocalls_items = setdiff(index_main_items, "q11b_2")
index_device_items = index_main_items[startsWith(index_main_items, "q11_")]
index_activity_items = index_main_items[startsWith(index_main_items, "q11b")]

# Keep respondents who answered at least 8 of the 11 main index items, which allows at most 3 missing items.
battery_tol = 3
battery_min_main = length(index_main_items) - battery_tol
battery_min_nocalls = length(index_nocalls_items) - battery_tol

n_answered_main = rowSums(!is.na(survey_latest[, ..index_main_items]))
answered_survey = survey_latest[n_answered_main >= battery_min_main]

# Keep respondents with at least 3 months of spending above 3,000 SEK during the 12 months before the survey.
min_months = 3
x_months = 12
min_spend = 3000
excluded_kr = c("da_credit_kr", "savings_kr", "transaction_kr", "exclude_kr")

spending = monthly_kr[category %notin% excluded_kr,
  .(kr = sum(kr, na.rm = TRUE)), by = .(aid, month)]
spending = spending[kr > min_spend & aid %in% answered_survey$aid]
spending = spending[survey_latest, on = "aid", nomatch = 0]
spending[, submitdate := as.Date(submitdate)]
spending = spending[submitdate - 31 * x_months < month & month < submitdate]
spending[, n := .N, by = aid]
spending = spending[n >= min_months]

# Keep the first demographics row per participant to remove duplicate records.
demographics_unique = demographics[order(aid, order), .SD[1], by = aid]

keep = unique(spending[, .(aid, month)])

person_coverage = monthly_kr[category %notin% excluded_kr][keep, on = .(aid, month), nomatch = 0]
person_coverage = person_coverage[, .(n_months = uniqueN(month), kr_sum = sum(kr, na.rm = TRUE)), by = aid]
person_coverage[, observed_annual_spending := (kr_sum / n_months) * 12]
person_coverage = person_coverage[, .(aid, n_months, observed_annual_spending)]

# Annualize monthly category totals across valid months and cap each category at its 99th percentile.
annualise = function(monthly, val) {
  ann = monthly[keep, on = .(aid, month), nomatch = 0]
  ann = ann[, .(s = sum(get(val)), n_months = uniqueN(month)), by = .(aid, category)]
  ann = ann[n_months >= min_months]
  ann[, y := (s / n_months) * 12]
  ann[, q99 := quantile(y, .99, na.rm = TRUE), by = category]
  ann[, y := pmin(y, q99)]
  ann[, .(aid, category, y)]
}

group_annual = function(annual, cats) {
  annual[category %in% cats, .(y = sum(y, na.rm = TRUE)), by = aid]
}

decomp_targets = function(annual, groups) {
  top10 = annual[, .(m = mean(y, na.rm = TRUE)), by = category][order(-m)][1:10, category]
  c(groups, list(total = unique(annual$category)),
    setNames(as.list(top10), paste0("top_", top10)))
}

emissions = annualise(monthly_co2e, "co2e")[, .(co2e = sum(y, na.rm = TRUE)), by = aid]

# Group categories by hypothesis. Rent has no emission factor, and insurance serves as the placebo category.
transport_co2e = c("fuel_co2e", "car_maint_co2e", "car_rent_co2e", "public_trans_co2e",
  "bus_co2e", "taxi_co2e", "train_bus_co2e", "aviation_co2e", "ferry_co2e",
  "escooter_co2e", "transport_other_co2e")
ecom_co2e = c("clothing_co2e", "electronics_co2e", "books_co2e", "toys_co2e",
  "sports_co2e", "shopping_other_co2e", "home_garden_other_co2e")
digital_co2e = "internet_tele_co2e"
placebo_co2e = "insurance_co2e"
vehicles_co2e = "vehicles_co2e"
social_co2e = c("restaurant_co2e", "bar_co2e", "culture_co2e", "leisure_other_co2e")

short_co2e = c("fuel_co2e", "car_maint_co2e", "public_trans_co2e", "bus_co2e",
  "taxi_co2e", "train_bus_co2e", "escooter_co2e")
long_co2e = c("aviation_co2e", "ferry_co2e")
ambiguous_co2e = c("car_rent_co2e", "transport_other_co2e")

transport_kr = sub("_co2e$", "_kr", transport_co2e)
ecom_kr = sub("_co2e$", "_kr", ecom_co2e)
digital_kr = "internet_tele_kr"
vehicles_kr = "vehicles_kr"
social_kr = sub("_co2e$", "_kr", social_co2e)

out_dir = file.path(dirname(cache_dir), "output", format(Sys.Date(), "%Y-%m-%d"))
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

library(data.table)
library(ggplot2)

# Count unique participants and rows at each filtering stage.
flow = data.table(
  stage = c("survey", "battery_gate", "valid_months", "controls", "with_emissions",
    "m5_complete_case", "e4_reporters"),
  n = c(uniqueN(survey$aid), uniqueN(answered_survey$aid), uniqueN(spending$aid),
    uniqueN(control_data$aid), uniqueN(lm_data$aid), uniqueN(analysis_data$aid),
    uniqueN(device_time$aid)),
  n_rows = c(nrow(survey), nrow(answered_survey), nrow(spending),
    nrow(control_data), nrow(lm_data), nrow(analysis_data), nrow(device_time)))
fwrite(flow, file.path(out_dir, "sample_flow.csv"))

stagelab = c(survey = "Survey respondents",
  battery_gate = "Battery gate (>= 8 of 11 index items)",
  valid_months = "Valid spending months", controls = "Controls joined",
  with_emissions = "With emissions data", m5_complete_case = "M5 complete-case sample",
  e4_reporters = "E4 screen-time reporters")
funnel_bottom_to_top = c("e4_reporters", "m5_complete_case", "with_emissions",
  "controls", "valid_months", "battery_gate", "survey")
fig = flow[match(funnel_bottom_to_top, stage), .(label = unname(stagelab[stage]),
  value = n)]
ggsave(file.path(out_dir, "sample_flow.png"),
  bar_chart(fig, "N", "Sample flow"),
  width = 7.5, height = 4.17, dpi = 120)

# Compute Cronbach's alpha and item-rest correlations on complete cases for the main index and its two halves.
alpha_row = function(items, scale) {
  x = answered_survey[, ..items]
  x = x[complete.cases(x)]
  k = length(items)
  tot = var(rowSums(x))
  data.table(scale = scale, k = k, n = nrow(x),
    alpha = k / (k - 1) * (1 - sum(sapply(x, var)) / tot))
}
index_alpha = rbind(
  alpha_row(index_main_items, "Main index (11 items)"),
  alpha_row(index_device_items, "Device-use half (5 items)"),
  alpha_row(index_activity_items, "Digital-activity half (6 items)"))
fwrite(index_alpha, file.path(out_dir, "index_alpha.csv"))

x = answered_survey[, ..index_main_items]
x = x[complete.cases(x)]
ir = sapply(index_main_items, function(cn)
  cor(x[[cn]], rowSums(x[, setdiff(index_main_items, cn), with = FALSE])))
fwrite(data.table(item = index_main_items, sd = sapply(x, sd), item_rest_r = ir),
  file.path(out_dir, "index_alpha_items.csv"))

# Compare participant characteristics and opt-out reasons between respondents who reported E4 screen time and those who did not.
rep = unique(device_time$aid)
a = control_data[, .(aid, education, major_city)][
  demographics_unique[, .(aid, age, gender)], on = "aid", nomatch = 0]
a[, reporter := aid %in% rep]
attr = a[, .(n = .N, mean_age = mean(age), share_female = mean(gender == "Kvinna"),
  share_city = mean(major_city),
  share_tertiary = mean(education %in% c("Eftergymnasial >=2 år", "Forskare"))), by = reporter]
fwrite(attr, file.path(out_dir, "attrition.csv"))

opt = endline_latest[!(aid %in% rep),
  .(n = .N, not_activated = sum(q21_3, na.rm = TRUE), skip = sum(q21_4, na.rm = TRUE))]
fwrite(opt, file.path(out_dir, "optout.csv"))

summary_row = function(x, measure, sample) {
  q = quantile(x, probs = c(0, .05, .25, .50, .75, .95, 1), na.rm = TRUE)
  data.table(
    measure = measure,
    sample = sample,
    n = sum(!is.na(x)),
    min = unname(q[1]),
    p5 = unname(q[2]),
    p25 = unname(q[3]),
    median = unname(q[4]),
    p75 = unname(q[5]),
    p95 = unname(q[6]),
    max = unname(q[7]),
    mean = mean(x, na.rm = TRUE),
    sd = sd(x, na.rm = TRUE)
  )
}

descriptives = rbind(
  summary_row(analysis_data$index, "Digital index (standardized, main)", "M5 complete-case sample"),
  summary_row(analysis_data$index_raw, "Digital index (raw composite, pre-standardization)", "M5 complete-case sample"),
  summary_row(device_time$time, "E4 screen time (hours/day)",
    "E4 anchor sample (valid E4 report and valid index)")
)
fwrite(descriptives, file.path(out_dir, "descriptives.csv"))

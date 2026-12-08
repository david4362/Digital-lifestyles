# Check structural consistency across the exported CSV tables in the latest output folder.
library(data.table)
source("05_labels.R")

runs = sort(list.dirs(file.path("..", "output"), recursive = FALSE))
out_dir = runs[length(runs)]

step = fread(file.path(out_dir, "stepwise_table.csv"))
step_sample = fread(file.path(out_dir, "stepwise_sample.csv"))
flow = fread(file.path(out_dir, "sample_flow.csv"))
cal = fread(file.path(out_dir, "calibration_check.csv"))
anchor = fread(file.path(out_dir, "anchor_check.csv"))
decomp = fread(file.path(out_dir, "decomp_table.csv"))
variants = fread(file.path(out_dir, "index_variants.csv"))
coverage = fread(file.path(out_dir, "account_coverage.csv"))
register = fread(file.path(out_dir, "coverage_check.csv"))
e4diag = fread(file.path(out_dir, "e4_diagnostics.csv"))
e4rq1 = fread(file.path(out_dir, "e4_rq1_robustness.csv"))
volmarg = fread(file.path(out_dir, "volume_margins.csv"))
volcomp = fread(file.path(out_dir, "volume_composition.csv"))
run_info = fread(file.path(out_dir, "run_info.csv"))
item_scaling = fread(file.path(out_dir, "item_scaling_check.csv"))
calls_age = fread(file.path(out_dir, "calls_age_specs.csv"))
calls_joint = fread(file.path(out_dir, "calls_joint_comparison.csv"))
joint_items = fread(file.path(out_dir, "item_level_joint.csv"))
calls_step = fread(file.path(out_dir, "calls_stepwise.csv"))
calls_cat = fread(file.path(out_dir, "calls_category.csv"))

main_label = "Revised index: excludes e-commerce & online selling (11 items)"
nocalls_label = "Also minus calls (10 items)"
main_m5 = step[model == "M5_city" & index_variant == main_label]
nocalls_m5 = step[model == "M5_city" & index_variant == nocalls_label]
h_per_sd = cal$hours_per_index_sd

ok_ladder_n = uniqueN(step$n) == 1L && step$n[1] == step_sample$n_rows
ok_flow_m5 = step_sample$n_rows == flow[stage == "m5_complete_case", n]

total_row = decomp[cat == "total"]
ok_decomp = abs(total_row$per_sd - main_m5$per_sd) < 1e-6 &&
  abs(total_row$per_hour - main_m5$per_hour) < 1e-6

ok_calibration_checks = cal$check_hours_per_sd && cal$check_m5_per_sd &&
  cal$check_per_hour
ok_cal_m5 = abs(cal$m5_per_index_sd - main_m5$per_sd) < 1e-6
ok_per_hour_identity = all(abs(step$per_hour - step$per_sd / h_per_sd) < 1e-6)

ok_variants = abs(variants[variant == main_label, per_sd] - main_m5$per_sd) < 1e-6 &&
  abs(variants[variant == nocalls_label, per_sd] - nocalls_m5$per_sd) < 1e-6

ref_row = coverage[analysis == "Reference"]
ok_coverage_ref = abs(ref_row$per_sd - main_m5$per_sd) < 1e-6 &&
  ref_row$pct_change_vs_reference == 0

tot_rows = coverage[outcome == "total CO2e"]
ratio_rows = coverage[spec == "M5, income > 0 (reference for ratio outcomes)"]
ok_coverage_pct = all(abs(tot_rows$pct_change_vs_reference -
    (tot_rows$per_sd - main_m5$per_sd) / main_m5$per_sd * 100) < 1e-6) &&
  all(ratio_rows$pct_change_vs_reference == 0)

ok_register_identity = all(abs(register$per_hour - register$per_sd / h_per_sd) < 1e-6)

used = anchor[used_in_pipeline == TRUE, model]
ok_anchor = length(used) == 1L && used == "bivariate" &&
  abs(anchor[model == "bivariate", b_index] - h_per_sd) < 1e-10 &&
  abs(e4diag[check == "E4 vs main index: anchor slope b (hours per index SD)", value] -
      h_per_sd) < 1e-10

ok_e4_m5 = abs(e4rq1[model == "E4_M5_city", per_hour] -
  e4diag[check == "E4 vs total CO2e, M5 slope (kg per measured hour)", value]) < 1e-10

ok_run_info = !grepl("q11b_7", run_info$index_items) && !grepl("q11b_8", run_info$index_items) &&
  grepl("q11_1", run_info$index_items) && !grepl("q11b_2", run_info$index_nocalls_items)

ok_volume_headline = abs(volmarg[outcome == "co2e" & spec == "M5", per_sd] -
  main_m5$per_sd) < 1e-6

ok_volume_accounting = abs(
    volcomp[component == "volume_component", estimate] +
    volcomp[component == "composition_component", estimate] +
    volcomp[component == "covariance_residual", estimate] -
    volcomp[component == "headline_gradient", estimate]) < 1e-6 &&
  abs(volcomp[component == "headline_gradient", share_of_headline_pct] - 100) < 1e-9 &&
  abs(volcomp[component == "volume_component", share_of_headline_pct] -
    100 * volcomp[component == "volume_component", estimate] /
      volcomp[component == "headline_gradient", estimate]) < 1e-6

ok_item_scaling = nrow(item_scaling) == 13L &&
  all(abs(item_scaling$mean) < 1e-10) &&
  all(abs(item_scaling$sd - 1) < 1e-10)

ok_calls_age = setequal(calls_age$specification, c(
  "M5 linear age", "M5 age bands", "M5 natural spline age (4 df)")) &&
  uniqueN(calls_age$n) == 1L
ok_calls_joint = nrow(calls_joint) == 2L && uniqueN(calls_joint$n) == 1L &&
  nrow(joint_items) == 11L && uniqueN(joint_items$n) == 1L &&
  joint_items$n[1] == calls_joint$n[1]
ok_calls_step = nrow(calls_step) == 6L && uniqueN(calls_step$n) == 1L &&
  setequal(calls_step$model, names(modellab))
ok_calls_category = setequal(calls_cat$specification, c(
  "Calls separately", "Calls conditional on other 10 items")) &&
  all(c("total", "group", "leaf") %in% calls_cat$scope) &&
  !anyDuplicated(calls_cat[, .(outcome, specification)]) &&
  uniqueN(calls_cat$n) == 1L &&
  all(abs(calls_cat[scope == "leaf", sum(estimate), by = specification]$V1 -
    calls_cat[outcome == "total", estimate]) < 1e-6) &&
  all(abs(calls_cat[scope == "leaf", sum(share_of_total_pct),
    by = specification]$V1 - 100) < 1e-6)

checks = data.table(
  check = c("ladder N constant and = frozen M5 sample",
            "frozen M5 sample = sample_flow m5_complete_case",
            "decomposition total = headline M5",
            "calibration internal checks all TRUE",
            "calibration m5_per_index_sd = ladder M5 per_sd",
            "per_hour = per_sd / h_per_sd on every ladder row",
            "index_variants = ladder M5 rows (main, no-calls)",
            "account_coverage reference = headline M5",
            "pct_change_vs_reference recomputes (total CO2e rows)",
            "coverage_check per_hour = per_sd / h_per_sd",
            "bivariate anchor feeds the pipeline (b = h_per_sd)",
            "E4 M5 slope identical in e4_rq1_robustness and e4_diagnostics",
            "run_info records the index spec",
            "volume_margins M5 CO2e row = headline M5",
            "volume/composition split recomputes to the headline",
            "item predictors are analysis-sample z scores",
            "calls age specifications share one sample",
            "calls separate/joint item models share one sample",
            "calls M0-M5 ladder shares one sample",
            "calls category output has separate and conditional models"),
  pass = c(ok_ladder_n, ok_flow_m5, ok_decomp, ok_calibration_checks, ok_cal_m5,
           ok_per_hour_identity, ok_variants, ok_coverage_ref,
           ok_coverage_pct, ok_register_identity, ok_anchor, ok_e4_m5, ok_run_info,
           ok_volume_headline, ok_volume_accounting, ok_item_scaling,
           ok_calls_age, ok_calls_joint, ok_calls_step, ok_calls_category))

print(checks)
stopifnot(all(checks$pass))
cat("All checks pass\n")

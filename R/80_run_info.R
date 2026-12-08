# Copy the export documentation into the output folder and write the run manifest.
file.copy(c("EXPORT_README.md", "../metadata/export_data_dictionary.csv"), out_dir, overwrite = TRUE)
run_info = data.table(
  run_date = format(Sys.Date()),
  r_version = R.version.string,
  out_dir = out_dir,
  index_items = paste(index_main_items, collapse = " "),
  index_nocalls_items = paste(index_nocalls_items, collapse = " "),
  battery_rule = paste0("at least ", battery_min_main, " of ", length(index_main_items), " main items answered (<= ", battery_tol, " missing)"),
  anchor = "bivariate lm(time ~ index) on valid E4 reporters with a valid index; h_per_sd = b",
  headline_scale = "kg CO2e per index SD; per-hour columns derived via h_per_sd (see calibration_check.csv)",
  aviation_override = "aviation co2e := aviation kr x (0.08*1.5 + 0.08*0.20)/0.82 (~0.166 kg CO2e/SEK; load_common_data.R)",
  min_months = min_months, x_months = x_months, min_spend = min_spend)
fwrite(run_info, file.path(out_dir, "run_info.csv"))
message("Done. Outputs in ", out_dir)

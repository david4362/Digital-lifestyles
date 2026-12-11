# Run the full analysis pipeline in the TRE from the R/ directory.
cache_dir = file.path("/safe", "data", "studie_konsumtion_och_attityder", "chalmers", "digital_lifestyles", "cache")
cache_files = c("monthly_kr.parquet", "monthly_co2e.parquet", "transactions_long.parquet",
  "demographics.parquet", "survey.parquet", "survey_endline.parquet", "users.parquet",
  "scb.parquet", "bank_income.parquet")

if (all(file.exists(file.path(cache_dir, cache_files)))) {
  message("Cache complete — reading parquet")
  source("11_read_cache.R")
} else {
  message("Cache incomplete — loading raw data (slow, writes cache)")
  source("10_load_data.R")
}

Sys.setenv(DIGITAL_REVIEW_DATA_SCOPE = "TRE linked data; aggregate exports only")
for (f in c("20_filter_participants.R", "40_control_vars.R",
    "41_model_check.R", "42_stepwise.R", "43_decomposition.R",
    "45_sample_desc.R", "46_heterogeneity.R", "49_coverage_check.R",
    "50_ecommerce.R", "52_e4_robustness.R", "53_age_spline.R",
    "54_item_analyses.R", "55_e1_analyses.R", "59_index_variants.R",
    "64_tenure_lifestage.R", "67_mechanism.R", "68_volume_composition.R",
    "69_calls_diagnostics.R", "70_sample_representativeness.R",
    "75_long_window.R", "76_publication_figures.R", "77_manuscript_visuals.R", "78_review_analyses.R",
    "79_reviewer_additions.R", "80_run_info.R")) {
  message("--- ", f, " ---")
  source(f)
}

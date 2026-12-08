# Run the full analysis pipeline on synthetic data from the R/ directory.
source("00_mock_data.R")
Sys.setenv(DIGITAL_REVIEW_BOOTSTRAPS = Sys.getenv("DIGITAL_REVIEW_BOOTSTRAPS",
  unset = "20"))
Sys.setenv(DIGITAL_REVIEW_DATA_SCOPE = "Generated synthetic test fixture; not for reporting")
cache_dir = file.path(tempdir(), "cache")

for (f in c("20_filter_participants.R", "40_control_vars.R",
    "41_model_check.R", "42_stepwise.R", "43_decomposition.R",
    "45_sample_desc.R", "46_heterogeneity.R", "49_coverage_check.R",
    "50_ecommerce.R", "52_e4_robustness.R", "53_age_spline.R",
    "54_item_analyses.R", "55_e1_analyses.R", "59_index_variants.R",
    "64_tenure_lifestage.R", "67_mechanism.R", "68_volume_composition.R",
    "69_calls_diagnostics.R", "70_sample_representativeness.R",
    "75_long_window.R", "78_review_analyses.R", "79_reviewer_additions.R",
    "80_run_info.R")) {
  message("--- ", f, " ---")
  source(f)
}

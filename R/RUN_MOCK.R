# RUN_MOCK.R — local pipeline test. Run from R/:
#   Rscript RUN_MOCK.R
# Builds generated test data in memory (00_mock_data.R), then sources the
# analysis scripts in pipeline order (20-75 plus 78_review_analyses.R and
# 70_run_info.R). Mock outputs are for testing only, not substantive results.
# Outputs go to a throwaway tempdir; nothing here touches real data or the
# TRE cache.

source("00_mock_data.R")
# This runner is a generated test fixture only, never a source of reported
# results. Keep review-analysis bootstrap runtime small in this test path.
Sys.setenv(DIGITAL_REVIEW_BOOTSTRAPS = Sys.getenv("DIGITAL_REVIEW_BOOTSTRAPS",
  unset = "20"))
Sys.setenv(DIGITAL_REVIEW_DATA_SCOPE = "Generated synthetic test fixture; not for reporting")
cache_dir = file.path(tempdir(), "cache")
# Same metadata resolution as RUN_TRE.R: the study metadata's canonical home
# is the workspace level (data/metadata/); the repo carries a synced copy at
# metadata/, which the ../metadata
# candidate resolves. 70_run_info.R
# copies the dictionary from metadata_dir into the export, so fail fast here.
metadata_candidates = file.path(c("../metadata", "../../../data/metadata"), "export_data_dictionary.csv")
metadata_dir = dirname(metadata_candidates[file.exists(metadata_candidates)][1])
if (is.na(metadata_dir)) stop(
  "Study metadata not found: expected ../metadata/ or ../../../data/metadata/.",
  "The dictionary lives in the workspace checkout at data/metadata/.")

for (f in c("20_filter_participants.R", "30_time_estimate.R", "40_control_vars.R",
    "41_model_check.R", "42_stepwise.R", "43_decomposition.R", "44_presentation_figures.R",
    "45_sample_desc.R", "46_heterogeneity.R", "47_sek.R", "48_equivalence.R",
    "49_coverage_check.R", "50_ecommerce.R", "51_descriptives.R",
    "52_e4_robustness.R", "53_age_spline.R", "54_item_analyses.R",
    "55_e1_analyses.R", "56_deso_fe.R", "57_coverage_robustness.R",
    "58_het_interactions.R", "59_index_variants.R", "60_e4_vs_index.R",
    "61_index_weightings.R", "62_rent_stable.R", "63_transport_split.R",
    "64_tenure_lifestage.R", "65_e4_diagnostics.R", "66_account_coverage.R",
    "67_mechanism.R", "68_volume_composition.R", "69_calls_diagnostics.R",
    "69_sample_representativeness.R", "71_social_cultural.R",
    "72_age_interaction.R", "73_calls_sociality.R", "74_social_spending.R",
    "75_long_window.R", "78_review_analyses.R", "79_reviewer_additions.R", "80_sociality_confounders.R", "70_run_info.R")) {
  message("--- ", f, " ---")
  source(f)
}

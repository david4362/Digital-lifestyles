# Digital-Lifestyles Review Analyses: TRE Run Guide

## Purpose

`R/78_review_analyses.R` runs after the existing analysis scripts. It adds review-response analyses and aggregate documentation without changing the registered main models or replacing earlier exports. It writes no respondent-level data. A successful run stops if the current M5 result cannot be reproduced by the 3,000 SEK reference version of the historical annualization.

The substantive run must use the linked data in the Statistics Sweden TRE. `RUN_MOCK.R` runs the same code against the generated test fixture only to exercise code paths. Its synthetic results are not research results and must not be copied into the manuscript or presented as empirical evidence.

## TRE Command

Sync the repository and `metadata/` copy into the TRE. Set the thresholds and bootstrap configuration, then run the full pipeline from its `R/` directory:

```sh
cd /safe/path/to/digital_lifestyles/R
DIGITAL_REVIEW_THRESHOLDS=2000,2500,3000,3500,4000 \
DIGITAL_REVIEW_BOOTSTRAPS=1000 \
DIGITAL_REVIEW_SEED=20261125 \
DIGITAL_REVIEW_PROBABILITY_GRID_N=21 \
Rscript RUN_TRE.R
```

The pipeline writes to `output/<run-date>/`. Review settings are:

- `DIGITAL_REVIEW_THRESHOLDS`: monthly non-excluded spending cutoffs in SEK; must include `3000`.
- `DIGITAL_REVIEW_BOOTSTRAPS`: participant resamples for joint accounting and paired adjustment uncertainty. Use at least 1,000 for the reportable run; smaller counts are for runtime tests only.
- `DIGITAL_REVIEW_SEED`: reproducible bootstrap seed.
- `DIGITAL_REVIEW_PROBABILITY_GRID_N`: number of equally spaced index values from the common sample's P5 to P95.
- `DIGITAL_REVIEW_BASELINE_EXPORT`: optional path to the preserved October 22 export; defaults to `output/2026-10-22` beside the dated output folder.
- `DIGITAL_REVIEW_DEBUG=1`: prints section-level and aggregate-only reference checks; disabled by default.

The output `review_run_info.csv` records the run date, R version, Git commit if available, factor, thresholds, seed, data scope, and whether the 3,000 SEK reference check passed.

## Analyses And Interpretation

1. **Recruitment stream:** M5 spending and emissions gradients by pooled, random-frame, and green-area samples, all using the pooled index SD. Classification matches `69_sample_representativeness.R`: `randomsample == 1` takes precedence; overlapping flags are counted and shown as a diagnostic sample. A pooled index-by-stream interaction estimates the slope difference. This is exploratory; the code does not decide which sample should headline the paper.
2. **Age frame check:** age distribution by invitation stream and by invitation, baseline-survey, and main-analysis stage. The output explicitly does not infer an eligibility cap. Confirm any age restriction from recruitment protocol records.
3. **M5 documentation:** exact model formula and source/construction table for age, gender, three income measures, education, household size, children-in-household indicator, density, major-city indicator, and the index. The transaction mapping lists observed CO2e categories, analytical group membership, exclusions, and aviation override. Non-aviation numeric factors are embedded upstream in the input `_co2e` fields; the repo does not contain their complete numeric lookup, so do not claim the generated mapping table is a factor-level source.
4. **Index diagnostics:** item missingness, answered-item counts, score SDs, and fully adjusted CO2e/spending estimates for the 11-item, registered 13-item, no-calls, device-only, activity-only, and complete-11 variants. Results are reported on the variant-SD scale plus a raw-score-unit coefficient. The common cohort requires a complete 11-item main battery. Existing separate and joint item estimates remain in `item_level.csv` and `item_level_joint.csv`.
5. **Threshold sensitivity:** lower/higher monthly cutoffs around the 3,000 SEK reference, with both a changing eligible sample and a common sample eligible at the highest configured cutoff. Each outcome is estimated with the original observed-category-month denominator and as a separate zero-filled qualifying-month sensitivity. Tables report eligibility, qualifying-month distributions, M5 sample N, category purchase prevalence, qualifying aid-month coverage, and estimates with HC3 intervals. The reference method must match current M5 sample N and total emissions coefficient.
6. **Matched observation windows:** exact 12- and 24-calendar-month windows for M5 respondents with at least three qualifying months in the 12-month period and 18 in the 24-month period. Aviation and travel spending/emissions are compared with the same respondents, covariates, annualization options, and models with/without valid-month count. Purchase prevalence and qualifying-month coverage are included. The standard annualization uses observed category-months; the zero-filled sensitivity uses all qualifying spending months. These are exploratory window sensitivities, not a directional test of whether flights must increase in the longer window.
7. **Accounting uncertainty:** respondents are resampled jointly; spending, intensity, residual, and component shares are recalculated together. The point estimate must match `volume_composition.csv` within the stated numerical tolerance, and the identity sum error must be negligible. The split is in monetary spending/emissions intensity, not physical quantities or causal pathways.
8. **Leisure coefficients:** paired participant bootstraps compare M5 slopes before and after adding both E1 composites for the index, and before/after adding out-of-home leisure for calls. They report the coefficient difference and percentage attenuation with percentile intervals. The percentage is a change in a regression coefficient, not a reduction in a person's emissions.
9. **Activity probabilities:** proportional-odds models for sports events, cultural events, and dinner guests predict the probability of questionnaire codes 5--7 (at least monthly) across index P5--P95, standardized over one common complete-item sample and observed covariates. Delta-method intervals are shown. Six binary cutpoint models give a descriptive slope check, not a formal proportional-odds test. Warnings and convergence status are exported; do not rely on nonconverged cutpoints. Results are exploratory.
10. **Endline timing/balance:** submission-date lag, sample flow, and baseline balance for valid E4 and respondents with both full E1 composites, using the exact available-item row-mean rule in R/67. This documents selection and timing; it cannot establish stability of practices across waves.

## Output Files

Main files are `review_run_info.csv`, `review_aviation_refresh_comparison.csv`, `review_stream_descriptives.csv`, `review_stream_gradients.csv`, `review_stream_interactions.csv`, `review_recruitment_age_distribution.csv`, `review_m5_covariate_dictionary.csv`, `review_transaction_emissions_mapping.csv`, `review_transaction_exclusions.csv`, `review_index_item_missingness.csv`, `review_index_response_distribution.csv`, `review_index_variant_summary.csv`, `review_threshold_months.csv`, `review_threshold_sensitivity.csv`, `review_window_eligibility.csv`, `review_window_category_coverage.csv`, `review_window_sensitivity.csv`, `review_accounting_bootstrap.csv`, `review_leisure_adjustment_bootstrap.csv`, `review_leisure_probability_curves.csv`, `review_leisure_probability_contrasts.csv`, `review_leisure_proportional_odds_diagnostics.csv`, `review_leisure_monthly_binary_sensitivity.csv`, `review_endline_sample_flow.csv`, `review_endline_lag.csv`, and `review_endline_baseline_balance.csv`.

If the run date matches an existing dated output directory, the pipeline's established behavior is to rewrite that date's directory. Preserve the October 22 export and use a new run date for the refreshed TRE export.
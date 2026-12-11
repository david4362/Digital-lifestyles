# Export — Digital lifestyles and consumption-based carbon emissions

This directory is a complete, self-contained export of the analysis pipeline run
(`RUN_TRE.R` from `R/`, SCB TRE). Each run writes its own dated folder
(`output/<date>/`; re-running on the same date rewrites it). `run_info.csv` records the run date, R version,
item lists, battery rule, filter thresholds and scales; the per-column
documentation of every table is in `export_data_dictionary.csv`.

## Exposure: the digital lifestyle index

**Revised headline index (the exposure of every "per_sd" column).**
The registration specified all 13 items. After registration, the investigators
judged the two commerce items to be conceptually circular because they measure
the purchase channel while the outcomes measure transaction-observed
consumption. The 11-item exclusion is therefore a transparent post-registration
correction, not the confirmatory registered specification. The registered
13-item result is retained in `index_variants.csv`:

1. **Items (11):** device-use frequencies `q11_1`–`q11_5` (computer,
   smartphone, TV, game console, tablet; 1–6 scale) and digital-activity
   frequencies `q11b_1`–`q11b_6` (streaming, calls, social media,
   information search, gaming, digital reading; 1–6 scale).
   `q11b_7` (e-commerce) and `q11b_8` (online selling) are **excluded**: they
   measure the purchase channel itself, so keeping them in the exposure while
   the outcomes are transaction-observed consumption would build part of the
   outcome into the exposure.
2. **Every item is z-standardized first** (analysis-sample mean and SD), then
   the index is the unweighted mean of the answered standardized items, then
  re-standardized to mean 0, SD 1 in the analysis sample. Items receive equal
  weights for complete responses; relative weights vary when responses are missing.
3. **Battery rule:** the pre-registration tolerates up to 3 missing items
   (≥ 10 of 13). The same tolerance is kept as the item set shrinks:
   **≥ 8 of 11** main items answered for sample entry (≥ 7 of 10 for the
   no-calls variant).

**Index variants** (`index_variants.csv`, `index_weightings.csv`,
`stepwise_table.csv`): also dropping calls `q11b_2` (10 items; the second
M0–M5 ladder in `stepwise_table.csv`); the device-use half (5 items) and the
digital-activity half (6 items); the first principal component; all 13 items
incl. e-commerce & online selling (≥ 10 of 13; what the e-commerce items add
back); items z-scaled on the battery sample instead of the analysis sample
(equalizes item SDs on the battery population, so the effective item weights
differ within the analysis sample).

**Cardinal anchor (interpretive only).** E4 (endline `q21`, self-transcribed
from iOS *Skärmtid* / Android *Digitalt välmående*, h:mm/day, 0–18 h/day
plausibility rule) regressed on the standardized index, bivariate, on all
valid E4 reporters with a valid index (`anchor_check.csv`, row
`used_in_pipeline = TRUE`). The anchor slope is **hours per index SD**
(`h_per_sd`).

**Scales.** Headline scale is **kg CO₂e per year per 1 SD of the index**
(`per_sd`). Every `per_hour` column is *derived* (`per_sd / h_per_sd`) and
secondary, because the anchor is weak (bivariate R² ≈ 0.02 on the real data; device
screen time correlates only weakly with the self-reported battery —
`e4_diagnostics.csv`, `e4_item_correlations.csv`). All per-SD↔per-hour
conversion ingredients and their consistency checks are in
`calibration_check.csv`.

## Samples

- **Battery gate:** ≥ 8 of 11 main items answered (latest pre-treatment
  response per person).
- **Valid months:** ≥ 3 months with non-excluded spending > 3,000 SEK within
  12 months before the survey; person-category outcomes annualised
  (sum/months × 12) with a per-category P99 winsor.
- **M5 complete-case sample:** the gate ∩ valid months ∩ register/profile
  controls ∩ emissions, complete cases — fixed across M0–M5 so the ladder
  changes controls, not participants (`sample_flow.csv`,
  `model_missingness.csv`).
- **E4 subsample:** valid E4 reporters with a valid index (anchor,
  `e4_rq1_robustness.csv`, `e4_index_test.csv`).
- **E1 mechanism subsample:** M5 sample ∩ endline respondents with both
  leisure composites non-missing (`e1_leisure_*` tables; n per row).

## Reading the tables

HC3 robust standard errors throughout; 95% CIs = ± 1.96 SE (90% for the TOST
in `equivalence_table.csv`). Column-level documentation of every table is in
`export_data_dictionary.csv`. Key tables: `stepwise_table.csv` (M0–M5 ladders,
main and no-calls index), `decomp_table.csv` / `sek_table.csv`
(decomposition), `calibration_check.csv` (hour-calibration audit),
`account_coverage.csv` + `account_groups_desc.csv` (does bank-account
coverage explain the gradient), `e4_diagnostics.csv` +
`e4_item_correlations.csv` (E4 credibility; no iOS/Android platform variable
exists in the data — see `notes/e4_platform_split_2026-10-05.md`),
`item_level.csv` (item-level gradients; the forest figure takes its labels
and estimates directly from these rows),
`item_scaling_check.csv` (asserts that the item-level predictors have SD 1),
`calls_age_specs.csv` + `calls_age_desc.csv` +
`calls_stepwise.csv` + `calls_joint_comparison.csv` + `item_level_joint.csv` +
`calls_category.csv` + `calls_e1_outcomes.csv` (exploratory diagnostics of the
mixed phone/video-calls item under linear, banded and spline age adjustment,
across covariate blocks, conditional on the other ten revised-index items,
across consumption categories, and against homeworking/overtime),
`volume_margins.csv` + `volume_composition.csv` + `budget_shares.csv` +
`quintile_desc.csv` + `quintile_contrast.csv` (volume vs. composition of the
headline gradient: how much of it is "buys more" spending vs. a carbon-heavier
basket per SEK, the Engel/budget-share margins per category, and the adjusted
D5–D1 quintile contrasts), and
`mech_diag.csv` + `e1_leisure_index.csv` + `e1_leisure_mechanism.csv`
(the pre-registered leisure mechanism, result 3: `mech_diag.csv` validates
the E1 item-code mapping on the data before the models are interpreted).

Population and representativeness are documented in
`recruitment_stream_flow.csv` (random-frame and green-area-oversample
composition), `random_frame_benchmark.csv` (age, gender, and major-city
benchmarking), `sampling_ipw_cell_balance.csv` and
`sampling_ipw_weights.csv` (selection from the invited random frame),
`sampling_ipw_diagnostics.csv` (weight range, trimming, and effective sample
size), and
`representativeness_gradients.csv` (pooled, stream-specific, and
sampling-weighted spending and emissions gradients). These analyses address
external validity and observed selection; they do not make the pooled sample
nationally representative or remove selection on unobserved characteristics.

Additional decomposition and sensitivity tables: `social_cultural_group.csv`
(registered restaurants, bars, culture and other leisure, in CO2e and SEK),
`age_band_interaction.csv` (HC3 joint F-test of the index-by-age-band
interactions), `calls_social_activity_associations.csv` and
`calls_social_activity_adjustment.csv` (calls against the endline
social-activity items, and the calls gradient with that composite partialled
out), `social_spending_sek.csv` (social media, gaming, and gaming-plus-console
spending gradients), and `long_window_diag.csv` plus
`long_window_travel.csv` (aviation and travel on a fixed 24-month window
among participants with at least 18 valid months).

## Supplementary Review Analyses (R/78)

`78_review_analyses.R` runs after the main models and writes aggregate-only
review outputs into the same dated export. It does not write participant-level
rows. It checks random-frame versus green-area-oversample gradients using the
pooled M5 index scale; exports recruitment-age counts without inferring an age
eligibility rule; documents M5 terms and available transaction/emissions
categories; compares complete and partial index variants; audits baseline-to-
endline lags and baseline balance; varies the spending-month threshold; and
compares matched calendar 12-/24-month outcomes under both the historical
category-month annualization and a zero-filled qualifying-month denominator.
The 3,000 SEK historical annualization must reproduce the existing M5 headline
N and coefficient or the review script stops.

Thresholds default to 2,000, 2,500, 3,000, 3,500, and 4,000 SEK. Override them
with `DIGITAL_REVIEW_THRESHOLDS`, as a comma-separated list that must include
3,000. The transaction-month gate remains at three. The common-sample threshold
analysis uses respondents eligible at the highest configured threshold.
Twenty-four-month comparisons use at least 18 qualifying months, matched to a
12-month sample with at least three. Category outcomes preserve the historical
annualization as primary for comparison and separately report zero-purchase
months as zero across qualifying months. Results are sensitivity analyses,
not replacements for the registered main specification.

Participant bootstrap intervals for accounting components and coefficient
attenuation use 1,000 replicates by default; configure with
`DIGITAL_REVIEW_BOOTSTRAPS` and `DIGITAL_REVIEW_SEED`. The probability analysis
uses proportional-odds models for sports events, cultural events, and dinner
guests, predicting questionnaire codes 5--7 (at least monthly) across the
observed index P5--P95. It uses one complete-case sample for the three items,
the M5 covariates, and delta-method intervals. Binary logits at each cumulative
cutpoint provide a descriptive slope diagnostic, not a formal proportional-
odds test; convergence warnings are included in the export. New probability,
stream, threshold, window, item, and bootstrap analyses are exploratory unless
the original registration or addendum explicitly specifies them.

Outputs include `review_stream_*.csv`, `review_recruitment_age_distribution.csv`,
`review_m5_covariate_dictionary.csv`, `review_transaction_*.csv`,
`review_endline_*.csv`, `review_index_*.csv`, `review_threshold_*.csv`,
`review_window_*.csv`, `review_aviation_refresh_comparison.csv`,
`review_accounting_bootstrap.csv`, `review_leisure_*.csv`, and
`review_run_info.csv`. The last records the run date, code commit when
available, current aviation factor, thresholds, bootstrap settings, and data
scope. `review_aviation_refresh_comparison.csv` compares the October 22 export
to the current export where matching category rows exist.

`79_reviewer_additions.R` runs after `78` and writes further aggregate
outputs: `review_sociality_split_sample.csv` and
`review_sociality_composite.csv` (sociality signature and communicative vs.
solitary composites compared across the two streams after the pooled data had
been examined; this is not an independent holdout test), `review_financial_outcomes.csv` (observed spending /
disposable income, a savings proxy, and emissions per 100,000 SEK of income),
`review_income_scale.csv` (disposable-income gradient per index SD, for an
interpretable scale), `review_random_primary_headline.csv` plus
`review_random_primary_decomposition.csv` (headline and grouped decomposition on
the random-frame subset, for treating the random frame as the primary sample),
and `review_sociality_strata.csv` plus `review_sociality_moderation.csv`
(communicative and solitary gradients within household and age strata and
moderation tests).

Run the complete pipeline from `R/` in the TRE with `Rscript RUN_TRE.R` after
syncing this repository and its `metadata/` copy. `RUN_MOCK.R` also sources
scripts `78` and `79` with 20 bootstrap replicates by default solely to test code paths;
its generated synthetic results are explicitly marked test-only and must never
be reported as substantive findings.

## Reproducing

`Rscript RUN_TRE.R` from `R/` in the TRE regenerates this whole
directory into `output/<date>/` next to the cache (scripts `20`–`80`, sourced in
order, including the manuscript-specific figures in script `77`; the run copies this README and the data dictionary into the export and writes
run manifests).

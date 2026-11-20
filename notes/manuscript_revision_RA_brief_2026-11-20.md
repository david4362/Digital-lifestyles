# Manuscript Revision And RA Brief

## Version And Interpretation

The revision incorporates origin/main e75f22c (fetched 20 November 2026) and compatible local manuscript changes. Numerical results remain those of the frozen 22 October export; no new TRE analyses have been performed for this revision.

The intended screen-time calibration was a communication aid: express an index contrast in familiar daily-hour units. Its weak association with the index does not support treating the index as measured screen time. Per-index-SD results remain primary.

The main finding is not a collection of null effects. Several associations are positive, while the predicted negative transport and social/cultural gradients were not observed. Uncertain screen-time, intensity, and placebo estimates do not establish zero effects or equivalence.

Stable lifestyles across survey waves are plausible but not demonstrated. The manuscript retains a short timing caveat rather than repeatedly discussing causality. The existing leisure coefficients are associations, not interactions; percentages of an ordinal 1-7 score are not percentage changes in activity.

Household size and an indicator for children living in the household are already controls. The single-adult invitation frame can motivate a calls/social-coordination hypothesis, but this sample cannot establish that single adults are more social than multi-adult households.

## Priority RA Requests

1. **Refresh aviation accounting before finalizing the paper.** The current loader/run manifest includes an aviation emissions override not present in the October export. Verify its inputs, units, and source, then rerun total emissions, transport, aviation, and dependent figures with the current code. Keep the old export intact; return a dated export, commit identifier, run manifest, and an old-versus-new comparison. Do not silently combine old headline numbers with new aviation numbers.

2. **Make the aviation/travel window comparison interpretable.** The digital survey covers three months; the headline transaction window is approximately the preceding year, with eligibility at three qualifying months. On one fixed subset eligible for both windows, compare 12 and 24 complete calendar-month windows for aviation/travel spending and emissions. Hold covariates, index scaling, and the treatment of valid-month count fixed across windows and outcomes; show parallel models with and without valid-month count. Report N, qualifying-month distributions, purchase prevalence, means, coefficients, and 95% CIs. Audit whether category-month tables explicitly contain zero-purchase months: annualization should not silently use only months with a purchase as the denominator. Document the winsorization reference sample. Missing infrequent purchases can lower estimates, while annualizing a large purchase from few months can raise them; do not presume underreporting in one direction. Suggested owner: R/75_long_window.R and its shared annualization dependencies.

3. **Translate leisure findings into concrete probabilities.** Retain the original composite-score models. For prespecified individual items such as sports events, cultural events, and dinner guests, fit ordinal models and report adjusted probabilities of at least monthly activity across the observed digital-index distribution, or a fixed low/high contrast. Define thresholds from the questionnaire, standardize predictions over a common covariate sample, and provide CIs and probability differences in percentage points. Check the ordinal-model assumption or use a clearly labeled binary-threshold sensitivity. Do not recode the open-ended frequencies into exact hours or event counts. These are exploratory estimates, not evidence of digital substitution.

4. **Export clear attenuation comparisons and uncertainty.** For the index models use one common complete-case sample before/after adding out-of-home and at-home scores. For calls use the corresponding common calls sample. Export baseline and additionally adjusted coefficients, CIs, and a paired respondent-bootstrap CI for their difference and proportional attenuation. Verify the existing index rows (62.7 -> 56.7 kg transport; 237.8 -> 213.2 kg total) and calls rows (325.1 -> 310.2 kg total; 116.2 -> 116.8 kg transport). Differences in N between index and calls models are not necessarily errors; document their gates. If feasible, compare outcomes over the year before endline with the current before-baseline outcomes on fixed respondents, reporting the survey lag and not claiming contemporaneous causal mediation.

The previously requested spending-threshold sensitivity, complete-battery/index-dispersion checks, and joint uncertainty for the spending/intensity accounting split remain outstanding unless already delivered. Use original TRE data for substantive results, not generated synthetic development fixtures.

## Proposed Figures

Delivered locally: the expected-direction comparison and paired leisure-adjustment plot are now included in the manuscript. `R/77_manuscript_visuals.R` regenerates both from the October 22 aggregate CSVs only, without loading any person-level data or running new models:

```sh
Rscript R/77_manuscript_visuals.R output/2026-10-22
```

The outputs are `publication_expected_directions.pdf`, `publication_leisure_adjustment.pdf`, and `publication_visual_audit.csv` (16 plotted source estimates). Plot colors represent consumption domains or adjustment specifications, not significance. Captions distinguish the registered emissions predictions from the exploratory spending counterpart and specify that marginal intervals do not test paired differences. The detailed spending-category plot is retained in the SI. Probability-based activity visuals still require a new RA run.

1. **Lead with a hypothesis-versus-estimate forest.** Use transport, social/cultural consumption, goods, and digital services; mark the registered expected direction in a separate text column and show observed coefficients and CIs on a zero-centered percentage-of-category-mean axis. Keep the total outcome separate from overlapping category groups. Use colors by substantive domain, not significance. This makes the unsupported substitution predictions legible without presenting them as null results. Existing exports suffice after accounting-version reconciliation.

2. **Show the small adjustment changes as paired dots.** One pair before/after leisure adjustment for each index/calls and total/transport model, with CIs, N, and numeric labels. Each pair uses identical people; different panels need not have the same N. Label these association changes, not emissions saved. Point estimates and marginal CIs exist; paired-difference uncertainty needs the RA bootstrap.

3. **Use concrete activity probabilities instead of ordinal percentages.** Plot predicted probabilities of at-least-monthly activities against the index with confidence bands, or show low/high adjusted probabilities as paired dots. These require request 3. If presenting quintiles, retain all five groups and their support rather than selecting only extreme contrasts after looking at results.

Keep the stepwise-adjustment chart and detailed index-variant comparisons in the SI. A compact separate-versus-joint item forest is useful for calls, social media, streaming, and gaming, but all items should remain available in the SI; selective highlighting must not imply the exploratory sociality grouping was registered. The existing presentation figure pack offers reusable styling, but its frozen-export figures are not a substitute for updated TRE results.
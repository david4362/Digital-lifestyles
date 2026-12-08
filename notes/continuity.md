# Continuity notes — Digital lifestyles paper

Read this first each session. Keep it updated: decisions, open questions, next steps.
(Newest entries at top within each section.)

## Status

- **2026-11-25 — code, comment, and file-structure cleanup across `R/`.** Removed remaining defensive code paths, rewrote comments to plain single-sentence explanations, deleted `latex/fig_pct_decomp.R`, and consolidated 18 fragmented scripts in `R/` into their parent topic scripts:
  - Merged `30_time_estimate.R` into `40_control_vars.R`; `65_e4_diagnostics.R` into `41_model_check.R`; `44_presentation_figures.R` into `42_stepwise.R` and `43_decomposition.R`; `47_sek.R`, `48_equivalence.R`, and `71_social_cultural.R` into `43_decomposition.R`; `51_descriptives.R` into `45_sample_desc.R`; `58_het_interactions.R` and `72_age_interaction.R` into `46_heterogeneity.R`; `57_coverage_robustness.R` and `66_account_coverage.R` into `49_coverage_check.R`; `60_e4_vs_index.R` into `52_e4_robustness.R`; `56_deso_fe.R` into `53_age_spline.R`; `74_social_spending.R` into `54_item_analyses.R`; `63_transport_split.R` into `55_e1_analyses.R`; `61_index_weightings.R` into `59_index_variants.R`; `62_rent_stable.R` into `64_tenure_lifestage.R`; and `73_calls_sociality.R` into `69_calls_diagnostics.R`.
  - Renamed `69_sample_representativeness.R` to `70_sample_representativeness.R` (resolving the `69_` prefix collision), folded `80_sociality_confounders.R` into `79_reviewer_additions.R`, and renamed `70_run_info.R` to `80_run_info.R` (so script numbers match execution order).
  - Removed defensive code paths: `metadata_candidates` and `stop()` in `RUN_TRE.R`/`RUN_MOCK.R`/`80_run_info.R`, `mock_candidates` in `00_mock_data.R`, `missing_frame_vars` in `70_sample_representativeness.R`, `intersect()` in `43_decomposition.R` (`social_cultural_group.csv`), `nrow(eligible) < 50` in `75_long_window.R`, `file.exists` `stop()` in `76_publication_figures.R`, and `stopifnot`/`nrow < 50` guards in `77_manuscript_visuals.R`, `78_review_analyses.R`, and `79_reviewer_additions.R`.
  - Verification: `RUN_MOCK.R` runs end-to-end with all 75 CSV outputs byte-identical to the pre-cleanup baseline; `verify_export.R` passes 20/20 on the frozen export.
- **2026-11-17 — figures moved beside text on every results slide.** `presentation/slides.tex` now uses a shared `\resultfig{}` macro and a 0.36/0.62 text/figure column split on slides 4-13; the figure is top-aligned in its own column rather than squeezed below the bullets. No bullets were dropped. Both `build/slides.pdf` and `build/slides_notes.pdf` were rebuilt cleanly (15 and 30 pages); figure and export verification remain unchanged.
- **2026-11-17 — slides 4-10 and figure typography tightened after further feedback.** Slide 4 now states the requirement of at least 3 spending months in the 12 months before the survey and drops the unexplained word `cross-sectional`; slide 5 drops the standalone association/causation bullet; slide 6 replaces the one-point screen-time panel with the four-row separate-versus-joint comparison; slide 7 puts the text and figure side by side; slide 8 explains the small percentage-point gap between footprint and spending growth and renames `Small overlap term` to `Accounting remainder`; slide 9 drops the raw-versus-adjusted caveat from the visible bullet; slide 10 adds gaming alongside streaming and removes the formative-index bullet. All generated figures now omit plot titles and subtitles. `make_figures.R` generates `\FootprintPct{}`/`\SpendPct{}` from `volume_margins.csv` and `verify_local_figures.R` re-checks them. The manifest now records 27 exact CSV replots, 2 CSV-derived redraws and 2 aggregate-only replacements; no slide uses an aggregate-only replacement. Both PDFs were rebuilt and all figure/export checks still pass.
- **2026-11-17 — slide 3 tightened after feedback.** The visible slide now states that the digital index is standardized to mean 0 and SD 1, generated as `\IndexMean{}/\IndexSd{}` from `output/2026-10-22/descriptives.csv`. The screen-time contrast and the CO2e definition were removed from the visible slide; only the kg CO2e/year unit remains. `verify_local_figures.R` now re-checks both new macros against `descriptives.csv`. The user wrote "mean 1"; the export gives mean approximately 0 and SD 1, so the statistical standardization wording (mean 0, SD 1) is used.
- **2026-11-17 — title slide simplified after user feedback.** Removed the subtitle and the `Local figures from ...` author line from `presentation/slides.tex`; the custom title page template no longer renders subtitle or author templates. Both `build/slides.pdf` and `build/slides_notes.pdf` were rebuilt from the unchanged 15-slide deck.
- **2026-11-17 — slide revisions after outside-audience feedback.** `presentation/slides.tex` is now a 15-slide plain-language deck: two added background slides explain why the question matters and what the digital index, CO2e and a 1-SD step mean; internal names (M5, E4, E1, RQ2/RQ3, DeSO, IPW, HC3, BH, TOST, "battery gate", "cardinal anchor") are translated in figures and slides; sample-flow counts are integer-formatted and the "battery gate" label is gone. `presentation/slides_notes.tex` turns on Beamer notes; `build/slides.pdf` is the clean 15-page deck and `build/slides_notes.pdf` is the 30-page notes-enabled build. Visible `Source:` footers were replaced by per-slide `\sourcenote{}` notes containing sources, speaker context and internal-name translations. `presentation/make_figures.R` now generates `\SurveyN`, `\IndexQuestionsN`, `\ValidMonthsN`, `\ScreenTimeN` and `\IndexItems` macros; `verify_local_figures.R` re-checks `\SurveyN` and `\IndexItems` against the CSVs. Figure labels were rewritten in plain language and sample-flow bars no longer show decimal `.0` counts. Verification still passes 31/31 figures and `verify_export.R` 20/20; the clean LuaLaTeX build exits 0 with no overfull warnings and the notes-enabled build exits 0 with only benign underfull-box warnings.
- **2026-11-17 — local-only presentation pack added (user request).** `presentation/make_figures.R` regenerates 31 polished vector figures from `output/2026-10-22/*.csv` and `R/05_labels.R` only: 10 deck figures, 17 exact numeric recreations of the 19 output PNGs, 2 aggregate-only replacements for those PNG point clouds, and 2 CSV-derived redraws of the manuscript percentage-decomposition PDFs from the latest export. `presentation/verify_local_figures.R` regenerates all 31 into a clean temp directory and checks an independent expected-file list, source-CSV presence, byte-identical `numbers.tex`/`manifest.csv`, committed-PDF text via `pdftotext`, recomputed key numeric macros, and no TRE/raw/mock dependencies in the generator or sourced labels; `presentation/figures/manifest.csv` records each figure's sources and status. `presentation/slides.tex` is a 15-slide Beamer deck compiled with LuaLaTeX/Metropolis/Fira Sans; `presentation/figures/numbers.tex` generates the key numeric macros from the CSVs (static model labels remain in the TeX). `R/verify_export.R` passes 20/20 on the frozen export. No analysis code, export CSV or output PNG was changed; no TRE run or mock output is used. Style decision: presentation figures use Fira Sans, a `#1F4E79`/`#007C83`/`#C44E52` palette and one shared minimal ggplot2 theme; the deck uses the same palette and font. The 2026-10-22 export predates the 2026-11-05 aviation override and the 2026-11-07 ggplot2 migration, so the deck labels its numbers as a frozen export rather than code-current results.
- **2026-11-10 — shared mock extended for tax DiD coverage; DL plants
  unchanged.** `scripts/generate_mock_data.R` (and `R/generate_mock_data.R`)
  now plants April tax deposits and near-zero (`|refund| < 100` SEK)
  settlements for the tax-return-spending DiD control group, spread across
  all tax years and invitation groups. The extension relabels existing
  `tax_iot` rows with deterministic arithmetic only — no new RNG draws, no
  change to any downstream `.N` — so DL's planted gradients, faults and
  monthly views keep their original stream; only a few `daily_income`
  deposit rows move from June to April or disappear. `RUN_MOCK.R` verified
  end-to-end. Workspace `data/common-data.md` and `CODING-GUIDELINES.md` §6
  updated. No DL analysis code changed.
- **2026-11-08 — shared mock now emits the full metadata leaf set; DL sample
  shrinks by the low-spend subgroup.** `scripts/generate_mock_data.R` (synced
  into `R/generate_mock_data.R`) now plants every leaf in
  `data/metadata/metadata.md` — 66 `_kr` / 65 `_co2e`, `da_credit_kr` kr-only —
  instead of 28. Two consequences for this project's mock: the category groups
  in `20` (`transport_co2e`, `ecom_co2e`, `digital_co2e`, ...) and every
  grep-based selection now see their full membership instead of a subset, and
  the `excluded_kr` list (`da_credit_kr`, `savings_kr`, `transaction_kr`,
  `exclude_kr`) has something to exclude for the first time. Pre-existing bug
  fixed in the same change: the low-spend subgroup scaled co2e and rent but
  not kr, so it never failed the > 3000 SEK valid-month gate it is planted for;
  those respondents now drop out of the mock sample as designed. `RUN_MOCK.R`
  verified end-to-end.
- **2026-11-08 — E4 platform-split note relocated out of the study
  metadata (user request).** The prose feasibility note that the
  2026-10-12 code review moved from the `65_e4_diagnostics.R` header into
  `metadata.md` now lives at `notes/e4_platform_split_2026-10-05.md`.
  Removed from both the workspace master `data/metadata/metadata.md` and
  this repo's synced `metadata/metadata.md` (kept byte-identical). Living
  pointers updated: 65's header comment, `data/common-data.md` §4 and the
  §13 source map, `CODING-GUIDELINES.md` §1 rule 4 (no longer names
  `metadata.md` as the home for research notes), and an addendum to
  `notes/code_review_2026-10-12.md`. No analysis code changed — only a
  comment — so no outputs need regenerating.
- **2026-11-07 — Figures migrated base graphics → ggplot2 (19 outputs, 14
  scripts).** All PNG figure blocks rewritten to ggplot2/ggsave, same file
  names, canvas sizes, titles, axis labels, colors and conditional-point and
  reference-line logic (per-SD = steelblue or #1f4e79 by font scale,
  not-significant grey). Shared figure recipes became small named helpers,
  each defined at its first consumer per the guidelines and naming its
  consumers: `scatter_fit` (41; consumer 49), `bar_chart` (43; consumers 45,
  68), `forest_plot` (42; consumers 43, 44, 46, 47, 48, 50, 54, 66, 67, 68),
  `column_chart` (50; consumer 68). Multi-panel `mfrow` figures now use
  `patchwork::wrap_plots` (46, 50, 68). Specifics 67's one-sided arrow-head
  CIs became plain segments; 48 draws the ± delta bounds as dashed segments
  at row height (no offset hack) with a solid zero line; 45 spells the
  sample funnel bottom-to-top explicitly instead of the positional
  `rev()` (guideline §4); 68's volume/composition bar labels are a named
  lookup on `vol_comp$component` instead of a positional `setNames`.
  Verification: full `RUN_MOCK` before vs after — 75 CSVs byte-identical
  except `run_info.csv`'s per-run `out_dir` tempdir column; all 19 PNGs
  regenerate at the original canvas sizes (three 700-px-tall forests land
  at 699 px — rounding of the inch/dpi math). User decision: the guideline
  mandate is now ggplot2 in ALL projects (CODING-GUIDELINES §1 rule 3
  updated, replacing the base-graphics rule). FOLLOW-UP OUT OF SCOPE HERE:
  tax-return-spending still has base-graphics loops in `40_refund_matrix.R`
  — the new mandate makes it the next conversion candidate.
- **2026-08-21 — MAJOR UNBLOCK.** David supplied the questionnaires + baseline
  codebook (now in `docs/`): `Pre-treatment_survey.pdf` + `_codebook.csv`
  (baseline), `Endline_survey.pdf`, `WP1_digital_lifestyles_plan_abstract_OSF.docx`
  (extended abstract; canonical text in `notes/extended_abstract.md`).
  All July mysteries resolved:
  - **q11_1–q11_5+** = device-use frequency battery, 1–6 scale ("Ej använt" …
    "Flera gånger i timmen"): stationär/bärbar dator, mobiltelefon/smartphone,
    TV, spelkonsol, surfplatta. → the *device-use* half of the digital index.
  - **q11b_1–q11b_8** = digital-activity frequency battery, same scale:
    film/serier/YouTube, telefon-/videosamtal, sociala medier, informationssökning,
    dataspel/tv-spel, digital läsning, **e-handel (q11b_7)**, sålt online (q11b_8).
    → the *digital-activity* half of the index; q11b_7 also feeds the
    e-commerce decomposition channel.
  - **q15_1–q15_12** = typical-price battery (SEK for haircut, sneakers, wine,
    hotel night, phone, sofa, …) — confirms July's inference: spending estimates,
    NOT time use. Not part of the digital index (candidate quality-of-consumption
    control at most).
  - **Endline E4** = screen-time anchor exactly as remembered: device-assisted
    (iOS Skärmtid / Android Digitalt välmående), average daily h:min previous
    week, with "not activated" and "skip" opt-outs (expect missingness; the
    mock endline generator's opt-out share should be calibrated).
  - **Endline E1** = 12-month activity-frequency battery (7-point) incl.
    out-of-home leisure (bibliotek, idrottsevenemang, kulturevenemang, middag,
    dansat, motionerat, naturen) and at-home digital leisure (ljudbok, musik,
    bok, film, tv-serie) → the *mechanism* variables for result 3, plus BNPL item.
  - Endline also has: policy-attitude batteries (B1–B6), WTP for CO2 reduction
    (K1–K2), app-experience battery (L1–L3), attention check (C11).
- **Team/venue (2026-08-21):** Mathias Lehner (decided), Göran Finnveden (maybe),
  Anna Furberg (possibly). Venue undecided, aim high. **Pre-registration on OSF
  required before touching real data in the TRE** — the abstract already commits
  to a "pre-registered index".
- **2026-07-18 (evening)** Screen-time item IDENTIFIED by David: **E4 in the ENDLINE
  survey** — device-assisted ("Skärmtid"/iOS, "Digitalt välmående"/Android), average
  DAILY screen time in hours:minutes for the previous week. Confirmed the endline
  survey is NOT in the local mock RData (survey object = baseline only, no E* cols).
  No endline codebook found either. => For local development, generate a synthetic
  endline E4; real validity check runs in the TRE.
- **2026-07-18 (later)** First validity run DONE — with a twist. The q15_* battery is
  almost certainly NOT time use: medians 1,000–7,000, maxima up to 200,000, ~60–90%
  of answers above 16 h/day if read as minutes. Signature = **SEK/month spending
  estimates** (consistent with archived Rmd deriving `health_spending`/`saving_exp`
  from the survey). `q12b` also ruled out: 0–100 with heaping at 25/50/75 and answered
  only when q12 ∈ {2,4} ⇒ a percentage follow-up. `q13`/`q14` are 0–7 counts with ~no
  age gradient. **Conclusion: the screen-time anchor cannot be identified from the mock
  data empirically — blocked on the questionnaire/codebook.** Also note: mock values may
  be scrambled/synthetic, so distributional signatures are suggestive, not proof.
- **2026-07-18** Project scaffolded. First analysis = screen-time validity check
  (`10_screen_time_validity.R`). Data source confirmed: the *local mock*
  `../Konsumtionskollen/default_filter.RData` (5.2 GB) has the full 114-column survey
  incl. the `q15_*` minutes battery — unlike the small synthetic generator
  (`generate_synthetic_data.R`), which only has the 3 ESI items and is NOT sufficient
  for this paper.

## Key decisions

- **No export versioning (2026-10-07).** The exploratory phase makes small
  iterative changes, so major version tags are dropped: the pipeline writes
  to `output/` (rewritten wholesale by every run; `run_info.csv` run_date is
  the only provenance tag), the repo keeps the latest copy-out in
  `TRE_output/`, and the superseded first-pass export is archived in
  `archive/TRE_output_2026-09-25/`. Historical "v1" mentions in old session
  entries refer to that first-pass pipeline era.
- Project lives in `Digital-lifestyles/` inside the outer manuscript folder; own git repo.
- Reuse Konsumtionskollen data by path, never copy the 5.2 GB file into this repo.
- Light extract cached to `cache/digital_cache.RData` so sessions don't pay the 5-GB load.
- Follow Konsumtionskollen conventions (numbered scripts, P99 winsorization, HC3 SEs).

## Parked ideas

- **2026-08-21 — COVID-recovery event study (digital use × re-socialization).**
  Candidate second paper (do NOT fold into the carbon paper): does digital
  intensity predict slower recovery of out-of-home social spending
  (café/restaurant/bar transactions) after the pandemic shock? Design: person
  fixed effects absorb stable traits (incl. "sad people end up alone with their
  phone" selection); shared shock forces re-optimization; identifying variation
  is within-person recovery speed 2022–2024. Validity check: gradient in
  *pre-COVID* social spending should be ~flat. Triangulate transaction-based
  social spending against endline E1 self-reported social activities and
  wellbeing items (kills common-method-variance critique). Caveat: café spend
  conflates social and solo consumption — bound with E1. Pre-registrable as a
  separate exploratory analysis. Open thought (DA): use the event study to
  "understand something relevant" beyond the gradient — e.g., whether digital
  substitution is a persistent lifestyle shift vs. transitory habit.

## Open questions / blockers

1. **Endline survey data + codebook.** E4 (screen time) identified, but the endline
   survey is absent from the local mock and no endline codebook exists locally.
   Needed: (a) endline data extract in the TRE (or a mock thereof), (b) codebook for
   the remaining endline items (device-use / digital-activity frequencies for the
   index; out-of-home leisure frequency for the mechanism). Also unclear how E4 is
   stored (single minutes field vs separate hours+minutes fields) — loader must parse
   h:mm robustly.
2. Endline timing caveat for the paper: screen time measured at ENDLINE, consumption
   observed 2019–2024 — note reverse-causality/stability argument in design section.
2. Swedish screen-time benchmarks in `10_screen_time_validity.R` are heuristic bands;
   verify against Internetstiftelsen *Svenskarna och internet* (latest edition) and any
   device-measured Swedish studies before using in the paper.
3. Mock data caveat: values in `default_filter.RData` are **partly scrambled real
   values** (confirmed by DA 2026-08-24, resolving the July uncertainty) — validity
   *checks logic* here; substantive conclusions wait for the TRE run. Prereg
   disclosure worded accordingly ("de-identified development extract, partly
   scrambled").
4. Category mapping for the decomposition (which leaf categories count as
   e-commerce-intensive / digital services / placebo) — draft lives in `00_constants.R`,
   needs a documented justification for the paper.

## Next steps

1. Report the run-2026-10-07 results to the supervisor — concise academic
   brief in `notes/brief_supervisor_2026-10-07.md` (answers all six points
   of the 2026-09-28 email + the new volume/mechanism results, with
   interpretations and proposed further analyses) and a Swedish email draft
   in `notes/email_draft_2026-10-07.md`.
   Substance: volume split 96% ("buys more, not dirtier"; composition
   premium 0.27 pp, p = .17) and the RQ3 mechanism not supported (index →
   out-of-home leisure is positive, +0.07 points/SD, mediation share ≤ 10%
   ns). Headline unchanged (+203.9 kg/SD). Before sending: fold in the
   2026-10-13 corrections (item level per item SD; 13-item +237.2 = +16%,
   not +5%) and the calls diagnostics — the existing brief is a dated
   record of the 10-07 numbers.
2. Prereg deviation table — add the RQ3 falsification as a fourth dated entry;
   report the mechanism as a registered negative result, no post-hoc reframe.
3. Decide the manuscript treatment of calls (q11b_2): main 11-item estimate
   with the 10-item no-calls ladder as the registered sensitivity (both in
   `stepwise_table.csv`). The 2026-10-13 calls diagnostics lean toward
   co-headline + a substantive calls finding (calls alone out-predicts the
   index; ~90% of its gradient unique; age-robust; a WFH/overtime-linked
   sociability marker) rather than dropping it as a nuisance item.
4. Start paper-side work on the real numbers (figures from `output/2026-10-13/`);
   RQ2 section builds on `volume_composition.csv` + `quintile_contrast.csv`
   (D5–D1 = +599 kg, +13.3%), budget shares as BH-adjusted descriptive.
5. Critique backlog: calls deep-dive (§4.2) — largely covered by 69's
   outputs, what remains is interpretation/write-up; sociable-vs-solitary
   item split as prereg v3 (§5.2), pre-window
   year-by-year gradient (§5.1), additive decomposition display + per-hour
   CI anchor-SE propagation (§6), equivalence constants, representativeness
   vs LISA, literature brief for the "first individual-level evidence" claim.
6. Push the local commits when ready.

## Session log

- **2026-11-17 — slides 4-10 and figure typography tightened after further feedback.** Implemented all remaining slide comments: explicit 3-month spending requirement, no unexplained cross-sectional phrase, no standalone association bullet on the headline slide, a no-single-point screen-time figure, side-by-side layout on the category slide, clearer volume/composition language, shorter quintile bullet, gaming added to the negative-item bullet, and removal of the formative-index bullet. Removed all generated-figure plot titles/subtitles by dropping them from the ggplot helpers and regenerating the 31 figure PDFs. Updated `presentation/README.md` and the provenance manifest/source lists. Verification: `verify_local_figures.R` regenerates 31/31 figures and matches text/numbers; `verify_export.R` passes 20/20; both LuaLaTeX builds exit 0 (15-page clean deck, 30-page notes deck). No analysis code, frozen export, output PNG or TRE run was touched; no mock results appear.
- **2026-11-17 — slide revisions after outside-audience feedback.** Added two background slides, Beamer notes on every frame, a notes-enabled wrapper `presentation/slides_notes.tex`, and separate clean/notes PDFs. Moved visible `Source:` footers into notes, replaced jargon in visible slides and figure labels, added integer sample-flow counts, generated extra numeric macros for the background slides, and updated `presentation/README.md`. No analysis pipeline code, frozen export, output PNG or TRE run was touched; `RUN_MOCK` was not needed. No mock results appear in the deck, notes or README.
- **2026-11-17 — presentation pack (user request: informal 15-minute results talk).** Added `presentation/` with a local-only ggplot2 figure generator, a 13-slide Beamer deck, a generated numeric-macro file, a figure provenance manifest, a clean-room verification script and a README. Added `presentation/build/` to `.gitignore`. Verification: `verify_local_figures.R` regenerates 31/31 figures from `output/2026-10-22` and matches committed PDF text, numbers and manifest (27 exact CSV replots, 2 CSV-derived redraws, 2 aggregate-only replacements); `verify_export.R` passes 20/20; `slides.tex` compiles clean with LuaLaTeX to 15 pages. The two original diagnostic scatterplots cannot be reproduced exactly without person-level data, so the pack uses explicitly flagged aggregate-only replacements; the two older manuscript percentage figures are flagged as CSV-derived redraws from the latest export. A fresh review pass caught and fixed a heterogeneity panel filter, the mechanism figure's outcome scope, calls E1 units, and provenance-status inconsistencies. No analysis pipeline code, frozen export or TRE run was touched; `RUN_MOCK` was not needed. No mock results appear in the deck or README.
- **2026-11-05 — loader harmonization across the three projects + the
  aviation override made canonical (user request; design answers on
  record).** Each project is a stand-alone publishable repo, so every
  runtime dependency now lives inside the repo:
  - **`load_common_data.R`** (new): the shared raw-read core — TRE paths,
    raw file reads, the `kr_pr2`/`co2e_pr2` → `_kr`/`_co2e`, `:` → `.`,
    `ef_id`/`efid` → `aid` renames, gender normalization, the canonical
    SCB join (linkage + DeSO + density + LISA 2024 full + LISA 2023
    selected), `sampling_frame` construction, the raw `daily_income` read,
    and the **aviation emission-intensity override** (0.08 kg CO2/pkm ×
    1.5 uplift + 20 % upstream ÷ 0.82 SEK/pkm ≈ 0.166 kg CO2e/SEK on
    `aviation_co2e` — formerly low-carbon-only, the crosswalk mismatch in
    common-data §6/trap 11/open question 8, now resolved). Canonical
    master at the workspace `scripts/`; byte-identical synced copies
    committed in all three project repos (sync rule in the header, same
    as `.lintr`). `R/10_load_data.R` rewritten to source it; this
    project's views (month column, monthly melts, endline survey,
    `person_bank`) and the cache writes stay here; `11_read_cache.R`,
    `RUN_TRE.R` and the cache file names are unchanged.
  - **`run_info.csv` gains an `aviation_override` field** (`70_run_info.R`)
    so every export shows which aviation treatment produced it.
  - **`generate_mock_data.R` is now an in-repo synced copy**
    (`R/generate_mock_data.R`, identical to the canonical workspace
    master) — the adapters no longer probe `../../../scripts/`, which
    broke stand-alone checkouts. `00_mock_data.R` sources the repo-local
    copy. The aviation override moved INTO the generator (deterministic,
    no RNG draws; factor computed in the same two-step form as the loader
    so digits are reproducible), so this pipeline's mock now tests the
    same aviation treatment its real runs use — previously the mock used
    the planted aviation co2e while the real runs (from now) use the
    override.
  - **Verification:** baseline vs post-change `RUN_MOCK`: 43 of 95 output
    files byte-identical (every kr/SEK, sample, survey, rent,
    representativeness output); the 52 differing files are exactly the
    co2e-dependent ones (aviation decomposition mean 451 → 802 kg;
    mock headline M5 −26.6 → −19.8 kg/SD; frozen sample n = 388
    unchanged). Tax and low-carbon mock runs verified in the same pass
    (tax byte-identical; low-carbon numerically identical — see their
    records).
  - **Stand-alone metadata copy (user decision, same day):** the repo now
    carries a synced copy of the study metadata at `metadata/` (next to
    `R/`) — canonical master stays at the workspace `data/metadata/`, the
    copy is synced like `load_common_data.R`, and the runners' existing
    `../metadata` candidate resolves it with no code change. This closes
    the last out-of-repo runtime dependency (`RUN_TRE.R`/`RUN_MOCK.R` fail
    fast without `export_data_dictionary.csv`); the TRE convention
    (`chalmers/digital_lifestyles/metadata/`) is unchanged.
  - **TRE checklist for the next run:** copy `load_common_data.R`
    alongside the scripts when syncing; **delete
    `chalmers/digital_lifestyles/cache` first** (user decision: manual
    deletion — the old `monthly_co2e.parquet`/`transactions.parquet`
    predate the override and would silently keep the old aviation
    numbers); expect all aviation-containing and total-CO2e numbers to
    refresh (headline M5, decomposition, volume/composition, coverage) —
    the frozen 2026-10-13 export stays as the historical record, and the
    README headline section needs a refresh after the rerun.
    `verify_export.R` needs no changes (its checks are internal-consistency
    identities).
- **2026-10-29 (later) — per-project mock generators replaced by ONE shared
  generator (user request).** `scripts/generate_mock_data.R` (workspace
  level) now builds the single synthetic study population — DL's and the
  tax project's former `00_mock_data.R` bodies are retired; both files are
  thin adapters that locate and source the generator (workspace path
  `../../../scripts/…` or a copy at `../scripts/…`, fail-fast). Both
  RUN_MOCKs run end-to-end clean against it.
  - **What the audit of the OLD tax mock found first:** its salary/tx-row
    amounts collided with planted refunds in the suspected tier — 10 false
    "suspected" matches on planted no_match person-years (salary ~18k vs
    refunds ~7.5k±5.5k). The shared generator fixes this BY CONSTRUCTION
    ("de-collision rule", documented load-bearing in its header):
    refunds ∈ [3000, 15000], salaries ≥ 23k, ordinary tx rows ≤ 1200 → the
    only credits inside any refund band are the planted deposits. Final
    audit: 0 false matches; primary match_rate 0.442 vs best variant 0.204.
  - **Generator design:** one population (n=800: four invitation groups —
    2024/2023/nosent/no_invite — crossed with observation windows
    2022-2024), tax scenarios rotated over person×year, DL's full plant set
    (battery, E4 anchor ~1.2 h/SD, E1 leisure, category gradients,
    mediation, composition margin, income confound) + low-carbon plants
    (ESI items, no_car/no_flying/no_meat suppressing focal categories,
    ncars=0) + the fault inventory (demographics duplicates, partial
    batteries, opt-outs, rent faults, low-spend, no-bank-income,
    out-of-study aids, no-bank frame members, year-varying IoT columns,
    DispInk04 ×100, Sun 999, uncategorized share straddling the 10% gate).
    monthly_kr/co2e derived by the loader's own melt from row-level
    transactions (identity by construction).
  - **Two bugs the first RUN_MOCKs caught (both generator-side, both
    fixed):** (1) chance seed correlation r = −0.09 between `no_car` and
    the digital latent z leaked ~+28 kg/SD into transport (lifestyles
    suppress large-base categories, so the plants are now redrawn until
    |cor(z, plant)| < 0.01 — low_spend too); (2) `travel` was never planted
    — harmless while 75's long-window branch wrote the empty table, but
    the new ≥ 18-month-eligible sample made 75's first real mock fit crash
    on the absent outcome; travel (base 300, grad +8) is now in the grid.
  - **First-time mock coverage unlocked:** 69_sample_representativeness
    now RUNS in the mock (randomsample/greensample planted on demographics
    — it always skipped before) and 75 writes real long-window estimates
    (people with 24 observed months exist now). Mock M5 n = 391; headline
    M5 −33.8 kg/SD, anchor 1.163 h/SD, transport −40.3 with the mediation
    share > 100% (mediation dominates the diluted direct transport part —
    consistent with the plants); placebo insurance 0.0.
  - **Later same-day additions for low-carbon coverage (generator-side
    only; that repo untouched):** `profile.field_food_diet` planted on
    users (aligned with no_meat — KK derives no_meat as diet != "mixed"),
    aviation multiplier 0.02 → EXACTLY 0 for no_flying (KK derives it as
    aviation co2e summing to zero — a residue would break the derivation),
    `sampling_frame` emitted (invited participants + non-linked frame
    members), a pre-COVID era 2019-01..2020-02 with a hole over the COVID
    window so KK's consecutive-window-gap and COVID-exclusion logic has
    real structure, and household adults tilted 75/25 single/two (KK's
    adults<=1 gate otherwise halves the sample). Verified by running KK's
    20_filter + 30_stat_vars derivations VERBATIM in a sandbox against the
    mock: no_car / no_meat / no_flying derivations all at 100% agreement
    with the planted truths; ESI fa() loadings 0.93/0.83/0.83 (alpha 0.89);
    the COVID gap splits 600/800 month series; 438/800 pass their gates.
    Also fixed two generator issues this surfaced: the final rm() now
    preserves objects defined by the caller before `source()` (it wiped
    them — inherited per-project-mock behavior), and mock_plants gained
    its three missing object labels. Final mock numbers after all of this
    (seed stream otherwise unchanged): M5 −29.4 kg/SD, transport −44.2
    (mediation share 107%), anchor 1.163 (n=428), M5 n ≈ 390.
  - **Low-carbon-lifestyles wired to the shared generator:** following its
    `data.table` + base R rewrite and direct TRE loader (`10_load_data.R`),
    `projects/low-carbon-lifestyles` now uses `00_mock_data.R` (dot-suffix
    renames, aviation override, frame/register joins, category lookup restricted
    to planted leaves) and `RUN_MOCK.R` (throwaway sandbox installing
    `00_mock_data.R` as `10_load_data.R`); its per-project
    `generate_synthetic_data.R` and `default_filter.RData` are retired.
    `diet` in `scripts/generate_mock_data.R` now plants all three non-mixed
    diet labels (`vegetarian`, `vegfish`, `vegan` — same RNG draw count, so
    this pipeline's seed stream and mock numbers are unchanged).
- **2026-10-29 — study metadata relocated to the workspace level (user
  request: the unified data must not be tied to a single project).**
  `R/metadata/` is gone: metadata.md, export_data_dictionary.csv, the
  three survey codebooks and the SCB Variabellista now live at
  `data/metadata/` next to the new cross-project knowledge doc
  `data/common-data.md`; the two survey questionnaires (Pre-treatment +
  Endline PDFs) moved there too, and `docs/Pre-treatment_survey_codebook.csv`
  was deleted (content-identical CRLF duplicate of the canonical one).
  The WP1 OSF docx stays in `docs/` (project-specific). Pipeline impact:
  70_run_info.R's dictionary copy now reads `file.path(metadata_dir, ...)`;
  RUN_TRE.R/RUN_MOCK.R resolve `metadata_dir` before the analysis scripts
  (fail-fast): TRE copy `../metadata/` (i.e.
  `chalmers/digital_lifestyles/metadata/` — copy`<workspace>/data/metadata`
  over when syncing scripts) or the workspace original `../../data/metadata/`
  for repo runs. Comments in 20/65 and the README updated; historical
  entries above keep their old paths as the record of what was.
- **2026-10-22 — TRE working directory renamed to `digital_lifestyles`.**
  `chalmers/R/{cache,output}` is now `chalmers/digital_lifestyles/{cache,output}`
  so the shared `chalmers` area does not collide with the other projects that
  also use a `R/` folder. Updated in the three places that define the path:
  `RUN_TRE.R`, `10_load_data.R`, `11_read_cache.R`. `out_dir` (20) is derived
  as `dirname(cache_dir)/output`, so it follows automatically. In the TRE the
  existing directory must be moved once before the next run
  (`mv …/chalmers/R …/chalmers/digital_lifestyles`), otherwise the loader has
  no cache directory to write to and the run fails at the first
  `write_parquet`. The mock is unaffected (it uses a tempdir cache). Earlier
  entries in this log that say `chalmers/R/` describe the layout as it was
  before this rename and are left as the historical record.

- **2026-10-22 — David's 14 commits fast-forwarded; checklist scripts
  written.** `origin/main` (`bd7c57e`) merged cleanly. New analysis code,
  sourced after `69_sample_representativeness.R`:
  - `71_social_cultural.R` — registered restaurants/bars/culture/other-leisure
    group in CO2e and SEK (`social_co2e` / `social_kr` defined in 20).
    Leaves absent from an extract are skipped; the mock therefore equates the
    group with restaurants.
  - `72_age_interaction.R` — HC3 joint F-test of index × 46's age bands.
  - `73_calls_sociality.R` — the two files the checklist names
    (`calls_social_activity_associations.csv`,
    `calls_social_activity_adjustment.csv`).
  - `74_social_spending.R` — social media, gaming, and gaming-plus-console
    SEK gradients. Not a reuse of `social_games.csv`.
  - `75_long_window.R` — aviation and travel on a fixed 24-calendar-month
    window, eligible if ≥ 18 valid months. Mock spans 11 months, so it writes
    the diagnostic and an empty result table rather than a fake estimate.
  `RUN_MOCK` end-to-end clean. No new `verify_export` checks: the frozen
  2026-10-13 export does not contain these files yet. No manuscript or SI
  edits in this pass. Still needs a TRE run: items 1–5 and representativeness
  (`randomsample`/`greensample` are not in the mock). Do not treat mock
  output as results.

- **2026-10-13 (later) — full logical-correctness review pass + two bug
  fixes.** Reviewed all 40 R scripts + runners line by line and cross-checked
  every README headline number against `output/2026-10-13/`; mock pipeline
  rerun end-to-end (planted effects recovered; all identities hold). Two
  genuine defects, both fixed:
  1. **48_equivalence.R mixed units in the TOST**: the per-hour bounds and
     estimate were divided by the per-SD `se` instead of `se_hour` (t1/t2,
     p_tost, lo90/hi90, feasible, mde80 off by 1/h_per_sd). Fixed; the
     derived columns of `output/2026-10-13/equivalence_table.csv` backfilled
     (p_tost 0.99999 → 0.9226, 90% CI (0.269, 0.576) → (−0.031, 0.877),
     mde80 0.262 → 0.773 kg/h). pass/feasible unchanged (FALSE/FALSE — the
     qualitative conclusion stands). Root cause of escape: the 2026-10-12
     review spot-checked the TOST formulas, not the units.
  2. **66's account-FE row exported NaN SEs**: a singleton
     `nr-of-bank-accounts` level gives leverage 1, so HC3 is 0/0 and the
     whole covariance matrix goes NaN (row had empty se/p/CI; the README's
     "both p ≈ 1e-08" held only for the linear row). Proven with a synthetic
     demo (R warns "undefined if hat values exactly 1"). Fixed: FE on
     `account_group` (1/2/3/4+, the strata grouping — same reasoning as 56's
     singleton-DeSO exclusion). The frozen export row keeps its numbers (no
     refit possible without data); refreshes on the next TRE rerun. The mock
     cannot catch this (accounts 1–4 there).
  Doc corrections: README flow filter ("≥ 12 observed months" → the actual
  ≥ 3 valid months rule; ≥ 12 is 57's restriction, n = 3,795), the
  "bit-identical" claim qualified (labels/schema changed in 3 shared files),
  the calls-category sentence (separate/conditional figures labeled;
  "public transport ns" was true only for the separate spec), the account-FE
  claim; `output/2026-10-13/export_data_dictionary.csv` refreshed to
  `R/metadata/` (the run-time copy predated the metadata consolidation:
  documented removed `item_figure_check.csv`, lacked `item_scaling_check` /
  `calls_*`). Minor: 30 sorts `q21_cols` so the hours/minutes mapping is
  order-independent; comment fixes in 00 (battery-gate rule), 45 (attrition
  sample), verify_export (check 14 no longer claims the removed 68
  assertion). Left as documented design nuances (no effect on current
  numbers): join-sample `mean` columns, un-`na.rm`'d means, `prcomp(center=
  FALSE)` in 61, 50's non-buyer NA. Open items unchanged: D_NOCAR = 90.5 vs
  prereg D = 1,260; H2c names rent + insurance but rent_co2e ≡ 0.
  DECISION: corrections backfilled into the latest export in place
  (equivalence derived columns + dictionary), following the pct_of_mean
  backfill precedent; 2026-10-07 stays frozen as superseded.

- **2026-10-13 — `output/2026-10-13` (the pending TRE rerun) analyzed;
  README updated.** The rerun carries the item-scaling fix, David's calls
  diagnostics (69) and the label cleanups in one go. **verify_export 20/20
  pass** (checks 16–20 = item z-scaling + calls sample identities).
  44 of 54 CSVs shared with the 2026-10-07 export are byte-identical:
  headline ladder (+203.92 kg/SD, CI 140.7–267.2), decomposition, volume
  split (96.2%), calibration (b = 0.3384, 602.6 kg/h), E4/E1, coverage and
  heterogeneity all bit-reproduced — the frozen spec is intact.
  - **Item-scaling fix verified and corrections land** (`item_scaling_check`:
    all 13 items mean 0 / SD 1). Item level per item SD: calls +345.9***,
    social media +190.7***, online selling +189.2*** (excl), info search
    +140.9***, smartphone +136.4***, TV +126.5***, e-commerce +108.7**
    (excl), computer +69.9*, console +39.4 / reading +24.5 / tablet +23.0
    ns, gaming −64.8 (BH p = .061), streaming −80.2* (BH p = .020).
    p-values identical to 10-07 (pure reparametrization); magnitudes now
    truthful, ranking shifts (social media > smartphone). Halves/PC1:
    151.4 / 190.0 / 207.3; social_games rescaled (p identical).
  - **Corrected 13-item variant +237.2** (10-07's +214.3 was the
    raw-item-weighted composite) vs main +203.9 → the e-commerce/selling
    items add +33.3 kg/SD (**~16%, not ~5%**). "They don't drive the
    relation" survives (11-item keeps 86%), but every ~5% quote must go.
  - **Calls diagnostics (69) — the new substance.** Calls alone M5
    +345.9 kg per item SD (p = 2.5e-27, n = 4,243) with **R² = 0.378 >
    0.366 of the full index**; ~90% unique (conditional on the other 10
    items: +308.8 of +343.3 separate). Joint model (`item_level_joint`):
    calls +308.8, streaming −147.1, TV +91.9, social media +105.1;
    smartphone and info search ns. Age-robust (345.9 / 346.8 / 353.4
    across linear / bands / spline); calls_z is higher at 40–69
    (+0.19–0.23) than 18–39 (−0.01 to −0.07). Per calls-item SD:
    transport +112 (11.2% of mean; fuel +72, travel +43), groceries +35,
    uncategorized +30, restaurant +24, ecom +18 sep / +9 conditional —
    but internet/telecom CO2e flat and public transport negative ns → not
    a phone-footprint channel. E1: WFH +0.24 days/SD (p = 1.3e-6),
    overtime +0.28 (p = 8.3e-11) → calls is a connected-work / sociability
    marker (r with E4 = .067), reinforcing the "sociable, active,
    high-consumption lifestyle" reading after the refuted leisure
    mechanism. Critique §4.2 (calls deep-dive) is largely answered.
  - Cosmetic/structural: descriptives E4 row label fixed; equivalence_table
    gained `pct_of_mean`; stepwise/variant labels now "Revised index: …";
    `item_figure_check.csv` gone by design; new files calls_* (6),
    item_level_joint, item_scaling_check. README rewritten accordingly
    (item level, 13-item +16%, calls bullet, robustness halves, verify
    20/20, pipeline 20–70 incl. 69/70 rows, exports list).

- **2026-10-13 (after midnight) — metadata consolidated into `R/metadata/`**
  (user request): `metadata.md`, `export_data_dictionary.csv`, the three
  survey codebooks (Pre-treatment, SNES, Survey Endline) and SCB
  Variabellista.xlsx moved there. The only code reference was 70_run_info.R's
  copy of the dictionary into each export — path updated to
  `metadata/export_data_dictionary.csv`; comments in 20 and 65 now point at
  `metadata/metadata.md`. `R/EXPORT_README.md` stays at the R/ root by
  choice: it is the operational template 70 copies into every export, not a
  variable list. Verified: RUN_MOCK clean, and the file.copy from the new
  path succeeds (the mock's throwaway output folder rolled to
  2026-10-13 — the per-run dating works). No interaction with the merged
  69_calls_diagnostics.R (it references none of the moved files).

- **2026-10-12 (later) — David's ra/calls-diagnostics MERGED into main**
  (after the repo cleanup eriksson-code/ -> R/). His single commit e48e4f4
  ("Add calls and age diagnostics") was built on top of aa19eaa, so the
  item-scaling fix is included; the merge ported his changes across the
  rename (git rename detection) with these integration fixes:
  (1) verify_export.R re-fread item_figure_check.csv + items — a file the
  style remediation removed; dropped (it crashed verify on any fresh
  export, confirmed on the mock). (2) ok_calls_step used modellab, not
  defined in a standalone verify session — verify_export now sources
  05_labels.R. (3) 69's implicit dependencies made explicit: cat_annual
  defined locally (was 64's leftover), specs documented as 42's ladder
  list. (4) style normalized to the post-review conventions ('='
  assignments, TRUE/FALSE — also caught a leftover `with = F` in 45);
  check comments renumbered 16-20; README "scripts 20-70". Kept as
  deliberate: his "Revised index" relabel + the post-registration-
  correction framing in EXPORT_README (verify_export's main_label
  matches), item_scaling_check.csv. His two in-pipeline stopifnots
  (item SD-1 guard in 40, leaf additivity in 69) were REMOVED per user
  decision (they duplicate export checks 16/20; no defensive coding in
  the pipeline) — the audit CSV and the export checks carry both
  guarantees.
  Verified: RUN_MOCK end-to-end; all 80 analysis outputs byte-identical
  to David's own pre-restructure mock run (only the export README copy
  differs, from fixes above); verify_export 20/20 against the mock
  output. NOTE: the frozen output/2026-10-07 export will now FAIL
  verify_export (missing calls_* files, old index-variant labels) —
  expected, documented in the script header; the pending TRE rerun
  covers the item-scaling fix, the calls diagnostics and the new labels
  in one go.

- **2026-10-12 (later) — repo cleanup & reorganization (user request).**
  `eriksson-code/` renamed to **`R/`**; all output now lives under **`output/`**
  with dated folders — `output/2026-09-25/` (former
  `archive/TRE_output_2026-09-25/`) and `output/2026-10-07/` (former
  `TRE_output/`); the rest of `archive/` (old exploratory code + its README)
  deleted, retrievable from git history. Code touched: cache path →
  `/safe/…/chalmers/R/cache` in RUN_TRE/10/11; `out_dir` in 20 is now dated
  (`output/<yyyy-mm-dd>/`, runs never overwrite each other);
  `verify_export.R` auto-detects the newest folder under `output/`; README,
  the source `R/EXPORT_README.md` and `.gitignore` (`output/` no longer
  ignored — dated export snapshots are tracked) updated. The snapshot
  copies *inside* `output/<date>/` (their EXPORT_README, run_info.csv) still
  mention old paths by design — they document what those runs used.
  Verified after the move: RUN_MOCK 20–70 clean (writes
  `tempdir/output/2026-10-12`) and verify_export 16/16 on
  `output/2026-10-07/`. **TRE-side action for the next real run:** place the
  scripts at `/safe/…/chalmers/R/` and move the cache
  (`mv …/chalmers/eriksson-code/cache …/chalmers/R/cache`); the run then
  writes `…/chalmers/R/output/<date>/`. Heads-up: David's calls-diagnostics
  branch (still unpushed) is based on the old layout, so its diff review
  will show these renames as noise.

- **2026-10-12 — full code review applied + item-scaling bug FIXED locally
  (supersedes the "do not patch 59 locally" note below).** Complete style
  review of eriksson-code (criteria: non-programmer clarity, no defensive
  coding, data.table + native R only, minimal verbosity) — findings and
  verification trail in `notes/code_review_2026-10-12.md`; two commits on
  main (style remediation + this fix). Style round: 67's hidden dependency
  on 55, defensive structures removed (54's stopifnot audit +
  item_figure_check.csv, four n<30 silent skips, 68's stopifnot), TRUE/FALSE,
  duplicated logic consolidated (group_annual/decomp_targets in 20; form0,
  m5_row, fit_row, e4_data in 40; screen_valid in 30; 70_run_info.R), 46
  margins rewritten, 40 chain split, vol_comp row-wise, assignments on `=`
  (.lintr updated). All 73 mock outputs byte-identical throughout.
  **Substance fix (user decision, overriding the Oct-07 "do not patch"
  note):** the analysis_data q11 columns were RAW (item_battery rode along
  via control_data; z-scaling lived only in z_items), so 54's item-level
  slopes were per raw scale point and 59's 13-item row / 61's halves+PC1
  were raw-item-weighted, while comments/labels claimed z-scaled. Fixed in
  40: control_data no longer carries the items; the final join brings the
  **z-scaled items** from z_items into analysis_data (mu/sd now computed
  from item_battery joined to the frozen sample — identical parameters);
  54/59/61 needed no edits, their comments are now true. Mock-verified: the
  changed item_level numbers follow the exact identity z-slope = raw-slope
  × item SD (se likewise, p identical — pure reparametrization); main,
  no-calls and battery-scaled variants unchanged; only the 13-item row,
  index_weightings and social_games moved; all other outputs byte-identical.
  **Consequences:** README item-level + 13-item numbers marked ⚠ pending
  TRE rerun (they were per raw point, mislabelled per item SD); brief /
  critique notes of 2026-10-07 are dated records — left as-is. When David's
  calls-diagnostics branch lands, it must REBASE onto this (its 59 fix and
  any item-level tables assume the old raw-item lineage); verify_export
  15/15 still passes on the frozen 2026-10-07 export.

- **2026-10-07 (night) — pre-branch commit + calls-diagnostics groundwork.**
  Committed the Oct-07 export + notes to main *before* David's
  calls-diagnostics branch lands (his Claude's side repo
  `Digital-lifestyles-calls-diagnostics` is not on the remote yet — only
  `main`). Verified his Claude's +214 claim against our code: **real bug** —
  `59_index_variants.R` builds the 13-item row from the RAW q11 columns of
  `analysis_data` while its comment claims they are z-scaled (z-scaling lives
  in `z_items`; only the composites are joined back), so +214.3 is not the
  registered construction and the 11-vs-13 comparison ("e-commerce adds
  ~10 kg/SD") is contaminated; corrected number pending David's branch +
  TRE rerun. **Do not patch 59 locally — his branch supersedes.** David's task
  list (full pipeline run, verify_export output, wholly new output dir +
  run_info, corrected 11-vs-13, five calls tables, SSYK check) is blocked on
  his push. SSYK check prepared: `JE_Lev_LISA_2024.txt` is loaded in full into
  `scb.parquet` (no `select`), so occupation columns may already be cached —
  one grep in TRE + `ls` of the raw register dir settles it.
  User instruction: no drafting or sending of replies to David unless
  explicitly requested.

- **2026-10-07 (evening, later) — `decomp_table.csv` gains `pct_of_mean`**
  (relative gradient = 100 × per_sd / mean — percent of the category mean per
  index SD; the %-of-mean view from the 7.3 analysis now lives in the table
  itself instead of being derived by hand). `43_decomposition.R` computes it,
  dictionary row added (both `eriksson-code/` and `TRE_output/` copies), and
  the local `TRE_output/decomp_table.csv` copy back-filled (pure arithmetic on
  the existing mean/per_sd columns; TRE-side regeneration at the next run).
  Values confirm the analysis note's table (aviation 10.3 %, travel 9.0 %,
  alcohol 8.1 %, restaurant 7.0 %, ecom 5.4 %, groceries 5.4 %, transport
  4.6 %, total 4.5 %, digital 4.1 %, public trans −0.7 %). RUN_MOCK 20–68
  clean with the new column. `sek_table.csv` unchanged — same column can be
  added there on request.

- **2026-10-07 (evening) — TRE re-run with 67 + 68 landed in `TRE_output/`;
  full analysis in `notes/results_analysis_2026-10-07.md`. All 16
  verify_export checks pass** (incl. the two new volume-split checks — first
  real export including 68). Headline reproduces to full precision
  (+203.91556801758 kg/SD) → clean re-run of the frozen spec.
  - **Volume vs. composition (the centerpiece): 96.2% of the headline is
    spending VOLUME** (+196.1 kg/SD) vs composition +26.9 (13.2%, p = .167 ns),
    covariance residual −19.1 (−9.4%). Intensity margin +0.105 kg/1,000 SEK
    per SD (p = .17); `pct_premium` = 0.27 pp of the mean (CO2e +4.53% vs
    emission-relevant spending +4.26%). The critique's ~85–95% prediction is
    confirmed at the top of the range → **"buys more", not "buys dirtier"**;
    the category decomposition becomes a budget-share restatement of the
    volume story. Policy magnitude: adjusted D5–D1 = +599 kg CO2e (13.3% of
    mean, p = 3.4e-9), spending +31,914 SEK (12.4%), intensity +1.9% ns;
    register income only +7.6% across quintiles. Engel shares: only 2 of 30
    rows survive BH (restaurant spending share +0.29 pp/SD; public-trans CO2e
    share −0.18 pp/SD) — budget_shares.csv is descriptive.
  - **RQ3 mechanism REFUTED, first leg reversed (67):** index → out-of-home
    leisure composite +0.073 points/SD (p = 8.8e-5) and at-home +0.137
    (p = 1e-13) — the digitally intensive go out MORE, not less (film,
    tv-series, sports events, dancing, dinner guests, culture events all up;
    library/exercised/nature/book null). Mediation negligible: transport
    +62.7 → +61.6 (share 1.8%) → +56.7 with both mediators (share 9.6%);
    mediator→transport coefficients ns (+15.4 OOH, p = .59). Mediators
    positively predict total CO2e (OOH +143 kg/point, p = .0028). The
    critique's substitution fallback is also dead. → Report as a registered
    negative result; the surviving story is "sociable, active,
    high-consumption lifestyle" (matches item level + social_games.csv).
  - `mech_diag.csv` clean (share_code_8_9 = 0 everywhere) but severe ceiling
    effects in the at-home E1 set (music 85% at max, tv_series 52%, exercised
    45%) — state as a caveat. E1 subsample gradients similar to full sample
    (+237.8 total / +62.7 transport, n = 2,392) → direction flip is not
    selection.
  - Cosmetic fix landed in code for the next run: `51_descriptives.R` E4 row
    label now "E4 anchor sample (valid E4 report and valid index)" (this
    export still shows the old label with n = 2,082).

- **2026-10-07 (later) — De-versioned the outputs (user decision).** Exploratory
  phase = constant small iterative changes, so no major version tags:
  `out_dir` is `output/` again (rewritten wholesale by every run; only
  `run_info.csv` run_date + spec provenance), `export_version` dropped from
  the run manifest (and from the dictionary and verify check 14 — the index
  spec greps stay), repo folders: `TRE_output_v2/` → `TRE_output/` and the
  old `TRE_output/` (first-pass export) → `archive/TRE_output_2026-09-25/`.
  In-code "v1" fix notes reworded to "the earlier pipeline"; exported variant
  label "Items z-scaled on the battery sample (v1 scaling)" → "Items z-scaled
  on the battery sample" (59). verify_export now checks `../TRE_output`.
  RUN_MOCK (20–68) still clean.

- **2026-10-07 — 68_volume_composition.R: the volume-vs-composition split of
  the headline gradient ("buys more" vs. "buys dirtier").** Implements item 2
  of `notes/analysis_critique_2026-10-07.md` (the missing centerpiece: index →
  spending +3.85% of mean vs. CO2e +4.53% of mean implies most of the gradient
  is spending volume at average basket intensity).
  - **Design:** the split follows CO2e = intensity × spending at sample means.
    **Emission-relevant spending = non-excluded kr (20) minus `rent_kr`** —
    rent has no emissions factor (20), so it can carry none of the CO2e
    gradient, and keeping it in the denominator would make the intensity
    margin measure housing tenure instead of the basket. `volume_component =
    mean intensity × spending gradient`; `composition_component = intensity
    gradient × mean spending`; `covariance_residual = headline − volume −
    composition` (OLS slopes of a product are not exactly additive — the
    residual is reported, not hidden). Formal composition test = the M5
    intensity model (kg CO2e per 1,000 SEK ~ index); the "M5 + spend_goods"
    rows are descriptive equal-spending comparisons (50's precedent), never
    headline specs — spending is an outcome of the lifestyle, not a control.
  - **Outputs (5 tables + 2 figures):** `volume_margins.csv` (M5 margins:
    co2e, spend_goods, spend_total, intensity, log × 2 + the two descriptive
    equal-spending rows; stopifnot asserts the CO2e row ≡ 42's ladder M5),
    `volume_composition.csv` (the accounting + shares + pct_premium),
    `budget_shares.csv` (Engel margins: share of emission-relevant spending
    and of CO2e per group + top-10 goods leaves, pp per index SD, non-buyers
    = 0 share), `quintile_desc.csv` + `quintile_contrast.csv` (D1–D5 means
    incl. register income; adjusted D5–D1 gaps from the quintile-factor model
    with `index_gap_sd` for back-conversion), `volume_composition.png`
    (components bar + spending-share forest), `quintile_gradient.png`.
  - **Mock verification:** 00_mock_data now plants a composition margin — the
    SEK-per-kg ratio falls with screen time (`1 - 0.006*(h - 4)`; the first
    attempt at 0.03 was far too strong — flipped the mock spending gradient,
    intensity p ≈ 1e-126). Full RUN_MOCK (now 20–68) clean; recovered as
    planted: intensity +0.066 kg/1,000 SEK per SD (p < 1e-69), accounting
    residual 0.36 of a −42.6 headline, headline ≡ ladder M5. All 16
    verify_export checks pass on the mock export.
  - **verify_export.R extended to 16 invariants** (15: volume_margins M5 CO2e
    row = headline; 16: volume + composition + residual = headline, shares
    recompute). Checks 15–16 need an export from a run including 68 — the
    2026-10-05 export predates it (same situation as 67's tables). Dictionary
    (+35 rows), EXPORT_README and README updated (pipeline now 20–68).
  - NEXT TRE RUN: read volume_composition.csv's `volume_share` — if it lands
    near the critique's ~85–95% prediction, the paper's RQ2 interpretation is
    "broad-based spending volume, small basket-composition premium" and the
    category decomposition should be presented on top of the volume story;
    if composition is large, the Engel tables (`budget_shares.csv`) identify
    which categories carry the dirtier basket.

- **2026-10-05 (evening) — 67_mechanism.R: the pre-registered leisure
  mechanism (result 3) implemented and mock-verified; awaiting TRE run.**
  - **Design:** E1 endline frequency battery (1 = "Ingen gång" … 7 = "Flera
    gånger i veckan"), grid-order codes anchored by 55's validated four
    (F88_2 = arbetat hemifrån, F88_3 = övertid, F88_10 = köpt utan råd,
    F88_19 = BNPL). Pre-registered out-of-home set (7 items): F88_4/5/6/7/8/
    18/21 = bibliotek, idrottsevenemang, kulturevenemang, bjudit hem på
    middag, dansat, motionerat, naturen. At-home half (5): F88_11/12/13/14/
    16 = ljudbok, musik, bok, film, tv-serie. Composites = unweighted mean of
    answered items (no re-standardization — the 1-7 scale is common; rows
    missing everything drop).
  - **Outputs:** `mech_diag.csv` (item-level answer distributions +
    share_code_8_9 — CHECK THIS FIRST on real data: it flags grid-order
    miscoding or "Vet ej" codes above the 7-point scale before the models
    are trusted), `e1_leisure_index.csv` (index vs each item + both
    composites, M5 covariates, points per index SD), `e1_leisure_mechanism.csv`
    (transport & total CO2e gradient M5 → M5+ooh → M5+ooh+home, identical
    participants, mediator coefficients + pct_gradient_shared),
    `mech_forest.png`.
  - **Mock verification:** RUN_MOCK (now 20–67) clean; 00_mock_data plants
    the mechanism (ooh items −0.45/SD of z, transport +90 kg per SD of ooh
    spread over the transport categories) — recovered exactly: ooh composite
    −0.48/SD, transport gradient −59.4 → −23.8 with ooh control (share 60%),
    at-home mediator correctly null (p = .89). Dictionary + EXPORT_README +
    README updated for the new tables; RUN_TRE/RUN_MOCK source lists
    extended to 67. verify_export.R still targets the 2026-10-05 v2 export
    (mechanism tables enter the export only at the NEXT TRE run).
  - NEXT TRE RUN: run `Rscript RUN_TRE.R` (now also writes the mechanism
    tables), inspect mech_diag.csv FIRST, then read `e1_leisure_mechanism.csv`:
    the preregistered question is how much of the transport gradient
    (+45.6 kg/SD) is accounted for by lower out-of-home leisure — note the
    observed transport gradient is POSITIVE, so a negative/zero share is a
    real possibility (the mechanism would then not explain the gradient).

- **2026-10-05 (afternoon) — v2 real-data TRE run landed and verified
  (`TRE_output_v2/`). All 14 post-run invariant checks pass** — now saved as
  `eriksson-code/verify_export.R` (flat checks in pipeline conventions: fread,
  abs-diff tolerances like 41, stopifnot like 54; run from eriksson-code/,
  reads `../TRE_output_v2`). run_info confirms the v2 spec on the real run
  (R 4.3.3, 11-item list, ≥ 8/11 gate, bivariate anchor, per-SD headline).
  Dictionary matches the export's 46 CSVs exactly; EXPORT_README + dictionary
  re-copied into the repo folder (the copy-out had dropped them — RUN_TRE
  does place them in the TRE-side output_v2); Windows Thumbs.db deleted.
  - **HEADLINE: main 11-item index M5 = +203.9 kg CO2e/SD** (CI 140.7–267.2,
    p = 2.9e-10, R² = .366, N = 4,250 constant across M0–M5). Ladder:
    M0 +179.7, M1 +274.2, M2 +197.8, M3 +197.0, M4 +202.3.
  - **Supervisor's guess refuted**: the 13-item variant (incl. q11b_7/q11b_8)
    = +214.3 vs main +203.9 — the two purchase-channel items add only ~10
    kg/SD (~5%). The item that matters is CALLS: no-calls variant +140.8
    (CI 77.4–204.2, p = 1.4e-05, −31%) and item-level calls +385 kg/item-SD
    (largest of all 13).
  - Calibration: anchor b = 0.3384 h/SD (n = 2,082, R² = .018, r = .134,
    p = 5.2e-9); derived per-hour M5 = 602.6 kg/h = direct fit; all three
    calibration_check internals TRUE.
  - E4: mean 4.39 h/day (n = 2,200 valid reports; 51 dropped by the >18 h
    rule; 585 endline opt-outs); heaping 5.1% at :00, 10.3% at :00/:30;
    E4-vs-total M5 +27.0 kg/h (p = .148) vs index +732 kg/h on the same
    sample (n = 1,969); joint difference +204.3 (p = .0039); item r with E4
    ≤ .176 (social media highest; calls .067 — the biggest-emissions item is
    nearly invisible in self-reported screen time); holds per category in
    e4_rq2. No platform variable — iOS/Android split needs app-side data.
  - Item level (BH): calls +385***, online selling +330*** (excl), e-commerce
    +222** (excl), smartphone +216***, info search +181***, social media
    +175***, TV +107***, computer +51*, streaming −87**, gaming −54
    (BH p = .061), console/tablet/reading ns. Figure audit ≡ table
    (stopifnot + item_figure_check).
  - Coverage (66): M5 + accounts linear −10.7% (182.1, p = 1.0e-08), account
    FE −10.8%; strata: 1 acct +113.2 (p = .032), 2 +104.8 (p = .062),
    3 +234.2 (p = .0004), 4+ +298.9 (p = .00014) — gradient concentrated
    among the better-covered (3+ accounts); spending-plausible 50–150%:
    +154.7 (−24.1%); 25–200%: +164.1; spending/income +0.140 (p = .050);
    CO2e/income +221.6 kg per 100k SEK (p = .014). coverage_check: spending
    +12,855 SEK/SD (p = 3.3e-05), register income +6,650 (p = .0006),
    accounts +0.098 (p = .00014).
  - Robustness: DeSO FE +254.6 (n = 3,258); M5+tenure +187.6; age spline
    +205.5 ≈ linear; ≥ 12 months +191.6; halves device +145.3 / activity
    +174.1 / PC1 +223.1; α = .559 (device half .206, activity half .463 —
    formative, not reflective); rent placebo −1,259 SEK (p = .11); all het
    margins positive, interactions ns (gender p = .13, city p = .32);
    e-commerce CO2e share flat ~12% across digital quintiles; E1: WFH days
    +0.44/SD (p = 6e-19), transport gradient survives the WFH control
    (+62.5 without vs +58.9 with, p ≈ .02).
  - Sample: 12,153 → battery 11,172 → months 4,392 → controls 4,251 → M5
    4,250; anchor sample 2,082; model missingness ≈ 0 (income_bank 1);
    attrition reporters vs non similar (age 31.4 vs 31.7; tertiary 69% vs 61%).
  - COSMETIC (fix at next TRE re-run): `descriptives.csv` labels the E4 row
    "Valid E4 reporters" but its n = 2,082 is the anchor sample (E4 ∩ valid
    index); e4_diagnostics documents both n's correctly.
  - Committed locally (not pushed): TRE_output_v2/ + verify_export.R +
    README/continuity updates.

- **2026-10-05 — v2: preregistered index (minus e-commerce/online selling) as
  the main analysis; supervisor email implemented.** Full restructure of the
  exposure line after the supervisor's email (pre-registration mistakenly
  included e-commerce/online-selling in the index — they measure the
  purchase channel itself, so part of the outcome was built into the
  exposure). Six tasks, all implemented and mock-verified (full RUN_MOCK
  20–66 clean; 12 post-run invariant checks pass):
  - **Main index (v2) = preregistration construction minus q11b_7/q11b_8**
    (11 items): items z-scaled with ANALYSIS-sample mean/SD, unweighted mean
    of answered items, re-standardized (SD 1 in the analysis sample → equal
    effective item weights in-sample). Item sets defined once in 20
    (`index_main_items`, `index_nocalls_items`, halves). Battery gate = ≥ 8
    of 11 answered (prereg tolerance of ≤ 3 missing kept as the set
    shrank; v1 required the complete 13-item battery). Calls (q11b_2) kept
    in the main index; 10-item no-calls variant runs as the SECOND M0–M5
    ladder in stepwise_table (plus variants rows in 59). Supervisor's
    normalization question answered: items were always z-scaled first;
    what moved v1's numbers was the SCALING POPULATION (battery sample vs
    analysis sample → unequal in-sample item SDs) — quantified in
    index_variants (v1: 243 vs 185 kg/SD).
  - **Per index SD is the headline scale everywhere.** Models run on
    `index` (z); every `per_hour` column is derived (per_sd / h_per_sd) and
    secondary — the anchor is weak (v1 bivariate R² = 0.016) and E4 carries
    no gradient of its own (v1: +29 kg/h, p=.11 vs index +243 kg/SD;
    difference p=.0026 in 60). hours_est stays for 52's like-for-like
    E4-vs-index comparison in hours only.
  - **Hour calibration audited (task 2).** The v1 "inconsistency"
    (0.943·0.391 = 0.369 vs the tables' 0.317) was a readability gap, not
    arithmetic: the pipeline always used the BIVARIATE anchor (b = 0.8109
    h per raw index unit; 0.8109 × 0.39065 = 0.3168 = the tables' ratio
    exactly) but anchor_check.csv listed three models without marking which
    one feeds the pipeline. Now: anchor_check has `used_in_pipeline` (only
    bivariate), and 41 writes **calibration_check.csv** — anchor b per
    index SD, index SDs (analysis = 1 by construction, anchor sample, raw
    composite), per-raw-unit slopes, derived AND directly-fit per-hour
    slopes, plus three internal consistency checks (all TRUE).
  - **New 66_account_coverage.R (task 3):** M5 + bank accounts (linear) /
    account FE; M5 within exactly 1/2/3/4+ accounts (strata n<30 skipped,
    64 convention); spending/income and CO2e/income ratio outcomes; M5
    restricted to observed spending 50–150% (and 25–200%) of register
    income; every row exports per_sd, SE, CI, p, n, per_hour and
    pct_change_vs_reference vs the same-outcome-family reference.
    account_groups_desc.csv adds per-group descriptives. Motivated by v1
    coverage_check (index → +0.29 accounts/h, p=.0004).
  - **Item-level forest fixed (task 4).** v1 bug: axis labels were built
    from `rev()`ed factor levels while points were plotted in table order,
    so every label sat on another item's estimate ("Social media" showed
    Streaming's −86; CSV said +206). Now the figure is built directly from
    the final table rows (`fig <- item_level[match(rev(item_names), item)]`),
    labels come from those same rows, stopifnot asserts the
    label↔estimate↔CI mapping, and **item_figure_check.csv** exports the
    audit (y position ↔ item ↔ estimate/lo/hi). item_level gained
    `in_main_index`.
  - **New 65_e4_diagnostics.R (task 5):** distribution + h:mm heaping + 18h
    rule drops; anchor b/SE/R²/p per index SD; Pearson r E4-vs-index and
    E4-vs-age; **e4_item_correlations.csv** (E4 vs each of the 13 items,
    smartphone closest); E4-vs-total-CO2e M5 row. **No iOS/Android platform
    variable exists** (checked the endline questionnaire — E4 instructs
    both OS paths but records only h:mm — and all cached tables' field
    lists); a split needs app-side data. No second (non-device-assisted)
    self-reported screen-time item exists in either wave — the battery IS
    the self-report side.
  - **Reproducibility (task 6):** all outputs go to a fresh versioned dir
    **`output_v2/`** (defined once in 20; per-script out_dir definitions
    removed) so old (v1) and new results cannot mix; RUN_TRE/RUN_MOCK copy
    **EXPORT_README.md** (index definitions + samples + scales) and
    **export_data_dictionary.csv** (every reported column of all 50 CSVs
    documented) into the export and write **run_info.csv** (date, R
    version, item lists, battery rule, thresholds). Repo: TRE_output/ stays
    as the archived v1 export; next TRE run copies out output_v2 →
    TRE_output_v2.
  - **Mock fixes found by the v2 RUN_MOCK:** 40's formula paste needed a
    VECTOR + collapse (scalar args ignore collapse — 42 crashed on
    "co2e~age gender"); 54's item_level must model `co2e` (no `y` in
    analysis_data); 66/49/57 joins had participants on the wrong side
    (X[i] keeps i's rows — non-analysis users leaked in); mock
    recalibrated to the real spec (SEK ≈ 75 per kg CO2e → observed spending
    ≈ 330k/yr; DispInk04 planted in 100-SEK units) so the coverage/band
    analyses are exercised; band strata n<30 skipped.
  - NEXT TRE RUN: expect the headline per_sd on the 11-item index to be the
    new main number (v1 full-prereg 13-item was +180 kg/SD; the 11-item
    value will differ — watch index_variants for the ecom-item
    contribution), anchor b (h/index SD) to stay weak, all calibration
    checks TRUE, and the account-coverage rows to show how much of the
    gradient survives.

- **2026-09-25 — New 64_tenure_lifestage.R (tenure/life-stage confound).**
  Student/apartment/carless composition as alternative explanation for the
  headline: descriptives by digital quintile (tenure_desc.csv, long format
  so unlisted hometype/FamTypF/Civil codes need no assumptions), M5 vs
  M5+tenure sensitivity on total/transport/ecom/restaurant
  (tenure_sensitivity.csv, shared complete-case sample), and
  stratification falsification student/BostBidr-recipient/carless on
  total/transport/ecom (tenure_strat.csv, strata n < 30 skipped).
  Register inputs (HuvInkKallaAlt/StudDelt/BostBidrFam/ArbSok*) wired in
  10_load_data.R from JE_Lev_LISA_2023.txt (SCB rebuild is cheap);
  hometype+ncars from users_latest. Mock plants all fields + tilts
  (young study, city apartments/carless); full RUN_MOCK (now 20–64)
  clean, outputs behave as planted. Apartment-vs-villa split deferred:
  64 never assumes hometype levels — the desc table from the first TRE
  run reveals the real labels, then the split can be added. README
  ranges updated (20–64).

- **2026-09-24 — Full-range review (20–61) + fixes.** Reviewed the whole
  pipeline end-to-end against the guidelines. All fixes mock-verified via the
  extended RUN_MOCK (now mirrors RUN_TRE through 62):
  - **46:** age bands were built from the raw `demographics` table,
    which has duplicate rows for some aids — every `aid_dup` person in the M5
    sample was double-counted in the heterogeneity models (mock: 745 vs 726
    rows). Now uses `demographics_unique` (raw age preserved). The 46
    estimates in het_margins.csv will shift slightly at the next TRE run;
    het_margins.csv gained an n column so the fix is verifiable in TRE
    output (n must equal the M5 n, 4,195).
  - **RUN_MOCK stopped at 55** — 56–61 never locally tested; extended to 61
    (all run clean on mock).
  - **44:** removed stale `placebo_rent` from the pres-decomp `show` vector
    (43 no longer emits that category).
  - **Rent relabeled per the 2026-09-24 tenure decision:** target renamed
    `placebo_rent` → `rent` in 47, label now "Rent (housing tenure)"
    (05_labels); 20's comment updated; `placebo_co2e` (20) is now actually
    used by 43/52 instead of a hardcoded string.
  - **56:** no longer mutates `analysis_data` (deso sizes computed in a
    separate table and joined); reporting values unchanged.
  - **52:** removed dead `index` column from the category-model `base`.
  - **per-SD columns everywhere (user request 2026-09-25):** `per_sd`
    (= estimate × `h_per_sd`, the single M5-sample definition from 40) added
    to het_margins (46), coverage_check (49), ecommerce_quintile (50),
    age_spline_rq1 (53), the three E1 tables (55), het_interactions (58).
    Full RUN_MOCK pass clean. Deliberately skipped: 52 (E4 rows; exposure
    is measured hours, so per-index-SD is undefined — the SD-scaled
    comparison lives in 60 with its own documented per-own-SD convention)
    and 54 (exposures are already item-SDs). 42/43/47/50-main/56/57/62
    and the 48/59/60/61 SD versions already had it. Regenerates in TRE.
    2026-09-25 pm: backfilled per_sd into the 8 TRE-export CSVs locally
    (/tmp/add_per_sd.R, since deleted) by rescaling the exported estimates
    with the run's own h_per_sd = 0.3168007 — values verified, column order
    matches script output.
  - **New 63_transport_split.R** (short- vs long-distance transport):
    buckets defined in 20 (single-source-of-truth rule) — short = fuel,
    car_maint, public_trans, bus, taxi, train_bus, escooter; long =
    aviation, ferry; ambiguous = car_rent, transport_other (exhausts the
    transport composite). M5 gradients for all three buckets plus the WFH
    with/without mediation on short (should attenuate) and long (should
    not — specificity check), same shared-sample design as 55 →
    transport_split.csv. Mock-verified in the full RUN_MOCK pass (short
    negative, long positive, as planted). README ranges updated (20–63).
    Rides the next TRE run.
  - **Commute-field diagnostic in 63 (user-approved 2026-09-25):**
    users-table profile fields (commute_distance/public/bike/car) are
    candidates for testing demobilization-via-commute on the full M5
    sample — but as mechanism/descriptive, NOT as M5 controls
    (downstream of the lifestyle → over-control risk). First step is
    coverage: commute_diag.csv reports n/share non-missing + means in M5.
    Mock plants the four fields (city-tilted distance with 5% NA, mode
    dummies); mock M5 shows distance 95% observed, modes complete.
    If TRE coverage is decent, index→commute gradients are the follow-up.
  - **54:** forest plot `item_level_forest.png` had its y-labels cut off
    (default left margin). Now uses the pipeline-standard wide left margin
    (`par(mar = c(5, 12, 4, 2))`, `cex.axis = 0.8`), visually verified on
    mock output 2026-09-25. CSV unchanged; the real figure regenerates on
    the next TRE run.
  - **Comments:** 40's load-bearing `unique()` (collapses the person-month
    rows) and 41's anchor-sample SD vs 40's analysis-sample `h_per_sd`
    documented.
  - **11/RUN_TRE:** `transactions.parquet` no longer loaded/read-checked
    (unused by analysis; the file stays in the cache).
  - Open from review: 48's `D_NOCAR = 90.5` / `K_GAP = 2` still flagged
    "VERIFY against published TRE numbers before citing".
  - **New 62_rent_stable.R** (rent as housing outcome): rent is a fixed
    monthly payment — every normal participant pays roughly the same rent
    every valid month — so rent appearing only in some months is a data
    fault, not a margin (user decision 2026-09-25). The extensive/intensive
    margin design was dropped. STABLE renters = positive rent in every
    INTERIOR valid month: the first and last valid month are excluded from
    the rule because rent is paid in advance, so a perfectly stable renter
    can miss a rent transaction exactly at the window edges (user decision
    2026-09-25 after the first TRE read-out showed median share 11/12 —
    a one-missing-month pattern consistent with the edge artifact; strict
    every-month rule gave share_stable = 0.361, n_stable = 1,514).
    Faults are counted, not assumed: rent_stability_diag.csv reports
    n_stable, share_stable, median interior share, median month-to-month
    CV; rent_stable.csv holds the M5 rent gradient among stable renters
    (strict-rule TRE result: −4,403 SEK/h, p = .132, n = 1,514).
    Mock plants three patterns: 64 never-rent people, 10 half-year-rent
    people (interior miss → unstable), and 10 edge-miss people (relaxed
    rule → stable, verified). → rent_stable.csv, rent_stability_diag.csv;
    README script ranges updated (20–62). NEXT TRE RUN: only 62 changed —
    expect share_stable to rise well above 0.361.

- **2026-09-23 — Pipeline consistency review (eriksson-code).** Full review of
  20-55 against the coding guidelines (no defensive coding; clarity for
  reviewers). Fixes:
  - **Month-threshold drift:** 20 built the headline total with
    `n_months >= min_months` but 43/47/50/52/55 had copy-pasted the recipe with
    `> min_months`. The recipe is now a single shared function `annualise()`
    defined in 20; category groups (transport/ecom/digital/placebo/vehicles,
    kr mirrors) are also defined once in 20.
  - **Index double-scaling:** 30 scaled the q11 battery once and fit the anchor
    on it, but 40 re-scaled the items inside the aid-month-duplicated control
    sample and rebuilt `index`, so `hours_est` mixed scales (and every
    `h_per_sd` multiplied a coefficient from one scale by an SD from another).
    Now 30's `device_use` (scaled items + index) is joined directly in 40;
    `h_per_sd` is defined once in 40 and reused in 42/43/47/48/50.
  - **Latest-response consistency:** 30/45 now use `survey_latest` /
    `endline_latest` (30 defines it; 55 reuses), matching 20/40/55.
  - 46 heterogeneity now runs on the frozen M5 complete-case sample (was
    `lm_data`) with t-based p-values, matching the stated design in 42/52.
  - 50: `inc0` from `users_latest` (was all historical `users` rows);
    `f_noinc` via `update(. ~ . - income - ...)` instead of string surgery.
  - Guideline cleanup: removed `stopifnot` (10_load_data), dead `index_sd`
    (42), positional `c(1, ..q21_cols)` aid selection (30 -> named), unused
    `placebo` vector (52), triple `coeftest` calls (55); documented the
    intentional person_bank left join and K_GAP units (index SDs) in 48;
    fixed comment references (quintiles not quartiles; income_q used in 50).
  - New `RUN_MOCK.R`: local end-to-end pipeline test on 00_mock_data.R
    (verified: hours_est == intercept + b*index exactly; 43-total == headline
    emissions exactly; decomp total n == M5 n; all scripts parse).
  - DECISION (2026-09-23): eriksson-code is THE pipeline; the root-level
    00/09/10 exploratory scripts are archived in archive/ (with a README
    explaining what they were). README pipeline section rewritten to
    describe eriksson-code (RUN_TRE / RUN_MOCK).

- **2026-07-18** Scaffolded project; wrote loader + screen-time validity script.
  Explored `default_filter.RData`: survey 4353×114, users 4353×225,
  transactions 3,493,172×166. Candidate digital items: q15_1–q15_12 (minutes),
  q11/q11b (1–6 Likert), q12 (1–4) + q12b (0–10), q13/q14 (0–7), array6 (1–7).
  Only labels recoverable from archived Rmd reports: q3 political orientation,
  q5 political assertiveness, q13 trust in people, q11b_2 social activity.

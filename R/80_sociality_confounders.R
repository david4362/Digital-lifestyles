# 80_sociality_confounders.R — targeted confounding checks for the sociality
# signature, sourced after 79. Addresses reviewer concerns that the
# communicative-practice gradient reflects household composition, life stage, or
# app-mediated dating rather than a digital-practice association. Reuses 78/79
# objects (review_covariates, review_hc3, review_write, review_base, analysis_data).
# Aggregate CSV outputs only. Substantive results require the linked TRE data.
library(data.table)
library(sandwich)
library(lmtest)

add80_required = c("analysis_data", "review_base", "review_covariates",
  "review_hc3", "review_write", "out_dir")
add80_missing = add80_required[!vapply(add80_required, exists, logical(1), inherits = TRUE)]
if (length(add80_missing)) stop("R/80 missing required objects (source after 79): ",
  paste(add80_missing, collapse = ", "))

add80_std = function(x) {
  s = sd(x, na.rm = TRUE)
  if (!is.finite(s) || s == 0) x - mean(x, na.rm = TRUE) else (x - mean(x, na.rm = TRUE)) / s
}

# HC3 single-term model with an explicit covariate set, guarded for sparse
# samples and degenerate factors.
add80_fit = function(data, response, term, covariates, label, status) {
  data = droplevels(data[is.finite(data[[response]])])
  bad = covariates[vapply(covariates, function(t) is.factor(data[[t]]) &&
    nlevels(data[[t]]) < 2L, logical(1))]
  if (nrow(data) < 50L || length(bad)) {
    return(data.table(label = label, response = response, term = term, n = nrow(data),
      estimate = NA_real_, se = NA_real_, p = NA_real_, lo = NA_real_, hi = NA_real_,
      analysis_status = status, model_status = if (nrow(data) < 50L)
        "Not fit: fewer than 50 observations" else
        paste("Not fit: single-level factor", paste(bad, collapse = ","))))
  }
  model = lm(reformulate(covariates, response = response), data = data)
  ct = coeftest(model, vcov. = vcovHC(model, type = "HC3"))
  hit = grep(term, rownames(ct), value = TRUE, fixed = TRUE)[1]
  if (is.na(hit)) {
    return(data.table(label = label, response = response, term = term, n = nobs(model),
      estimate = NA_real_, se = NA_real_, p = NA_real_, lo = NA_real_, hi = NA_real_,
      analysis_status = status, model_status = "Term not found"))
  }
  e = ct[hit, ]
  data.table(label = label, response = response, term = hit, n = nobs(model),
    estimate = e[["Estimate"]], se = e[["Std. Error"]], p = e[["Pr(>|t|)"]],
    lo = e[["Estimate"]] - 1.96 * e[["Std. Error"]],
    hi = e[["Estimate"]] + 1.96 * e[["Std. Error"]],
    analysis_status = status, model_status = "Fitted")
}

# Build the composites and stratifiers on the full analysis sample. The device
# q11 columns in analysis_data are already z-scaled on that sample (from 40).
add80_items = c("q11b_1", "q11b_2", "q11b_3", "q11b_5")
add80_have = add80_items[add80_items %in% names(analysis_data)]
if (length(add80_have) < 4L) stop("R/80 requires z-scaled items ",
  paste(add80_items, collapse = ", "), " in analysis_data.")
add80 = merge(analysis_data[, c("aid", "co2e", review_covariates, add80_items), with = FALSE],
  review_base[, .(aid, age_years)], by = "aid", all = FALSE, sort = FALSE)
add80 = add80[complete.cases(add80[, c("co2e", review_covariates, add80_items), with = FALSE])]
add80[, communicative := add80_std(rowMeans(cbind(q11b_2, q11b_3)))]
add80[, solitary := add80_std(rowMeans(cbind(q11b_1, q11b_5)))]
add80[, social_media := q11b_3]
add80[, age_band := cut(age_years, breaks = c(-Inf, 29, 44, 64, Inf),
  labels = c("18-29", "30-44", "45-64", "65+"))]
add80[, young := factor(age_band == "18-29")]

# (A) Communicative and solitary gradients within household and life-stage
# strata. The stratifying covariate is dropped from the adjustment set within
# strata (it is constant there).
add80_child_cov = setdiff(review_covariates, "children")
add80_strata = rbindlist(c(
  lapply(c("FALSE", "TRUE"), function(k) {
    sub = add80[as.character(children) == k]
    rbind(
      add80_fit(sub, "co2e", "communicative", c("communicative", add80_child_cov),
        paste0("Children = ", k), "Sociality gradient within household strata"),
      add80_fit(sub, "co2e", "solitary", c("solitary", add80_child_cov),
        paste0("Children = ", k), "Sociality gradient within household strata")
    )
  }),
  lapply(levels(add80$age_band), function(a) {
    sub = add80[age_band == a]
    rbind(
      add80_fit(sub, "co2e", "communicative", c("communicative", review_covariates),
        paste0("Age ", a), "Sociality gradient within age strata"),
      add80_fit(sub, "co2e", "solitary", c("solitary", review_covariates),
        paste0("Age ", a), "Sociality gradient within age strata")
    )
  })
), use.names = TRUE, fill = TRUE)
review_write(add80_strata, "review_sociality_strata.csv")

# (B) Moderation tests: does the gradient differ by children or life stage, and
# is the social-media gradient stronger among dating-age (18-29) singles?
add80_moderation = function(exposure, moderator, label, status) {
  cov = setdiff(review_covariates, moderator)
  add80_fit(add80, "co2e", paste0(exposure, ":"),
    c(sprintf("%s * %s", exposure, moderator), cov), label, status)
}
add80_interactions = rbindlist(list(
  add80_moderation("communicative", "children", "Communicative x children",
    "Exploratory sociality moderation test"),
  add80_moderation("solitary", "children", "Solitary x children",
    "Exploratory sociality moderation test"),
  add80_moderation("communicative", "young", "Communicative x young (18-29)",
    "Exploratory sociality moderation test"),
  add80_moderation("social_media", "young", "Social media x young (dating-age test)",
    "Exploratory dating-channel moderation test")
))
review_write(add80_interactions, "review_sociality_moderation.csv")

message("R/80 sociality confounder checks written: strata and moderation tests.")

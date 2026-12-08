library(arrow)

# Build the monthly transaction summaries, endline survey table, and bank income table, then write the parquet cache.
source("load_common_data.R")

cache_dir = file.path("/safe", "data", "studie_konsumtion_och_attityder", "chalmers", "digital_lifestyles", "cache")

monthly_kr = transactions_long[,
  .(kr = sum(kr, na.rm = TRUE)),
  by = .(aid, month, category = paste0(category, "_kr"))]
monthly_co2e = transactions_long[category != "da_credit",
  .(co2e = sum(co2e, na.rm = TRUE)),
  by = .(aid, month, category = paste0(category, "_co2e"))]

write_parquet(monthly_kr, file.path(cache_dir, "monthly_kr.parquet"))
write_parquet(monthly_co2e, file.path(cache_dir, "monthly_co2e.parquet"))
write_parquet(transactions, file.path(cache_dir, "transactions.parquet"))
write_parquet(transactions_long, file.path(cache_dir, "transactions_long.parquet"))
write_parquet(users, file.path(cache_dir, "users.parquet"))
write_parquet(survey, file.path(cache_dir, "survey.parquet"))
write_parquet(demographics, file.path(cache_dir, "demographics.parquet"))
write_parquet(scb, file.path(cache_dir, "scb.parquet"))

survey_endline = read_excel(file.path(data_dir, "survey_endline", "1648_data_250115.xlsx"))
setDT(survey_endline)
names(survey_endline) = sub("ef_id", "aid", names(survey_endline))
write_parquet(survey_endline, file.path(cache_dir, "survey_endline.parquet"))

monthly_bank = daily_income[, .(income = sum(income, na.rm = TRUE)), by = .(aid, month)]
person_bank = monthly_bank[, .(income_bank_raw = mean(income, na.rm = TRUE), n_bank_months = .N), by = aid]
write_parquet(person_bank, file.path(cache_dir, "bank_income.parquet"))

rm(data_dir, scb_dir, monthly_bank)

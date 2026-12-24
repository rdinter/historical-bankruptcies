# Some tidy datasets for bankruptcies

# To do: national level bankruptcies at the annual level, one by calendar year
# the other by the fiscal but in the same sheet. Same for districts?

# ---- start --------------------------------------------------------------


library(lubridate)
library(tidyverse)
library(zoo)

source("R/read-parsed.R")

local_dir   <- "1-tidy/bankruptcy"
if (!file.exists(local_dir)) dir.create(local_dir, recursive = T)

# Like sum(x, na.rm = TRUE), but a group where nothing was reported stays NA
#  instead of becoming 0. Otherwise unreleased quarters, districts that did
#  not exist yet, and columns a table format does not report all show up as
#  "zero filings".
sum_na <- function(x) if (all(is.na(x))) NA_real_ else sum(x, na.rm = TRUE)

# Government fiscal years run October 1 to September 30
fiscal_year <- function(date) year(date %m+% months(3))

# Filing counts in the "all chapters" outputs. U.S. Courts reports chapters 9
#  and 15, and the "other chapters" totals (9 + 12 + 15), only from the
#  2018-09-30 table format on; before that they are NA. They go at the end so
#  the older columns keep their positions.
filing_cols <- c("TOTAL_FILINGS", "CHAP_7", "CHAP_11", "CHAP_12", "CHAP_13",
                 "TOTAL_BUSINESS_FILINGS", "BCHAP_7", "BCHAP_11", "BCHAP_12",
                 "BCHAP_13", "TOTAL_NON_BUSINESS_FILINGS", "NBCHAP_7",
                 "NBCHAP_11", "NBCHAP_13",
                 "CHAP_9", "CHAP_15", "TOTAL_OTHER", "TOTAL_BCHAP_OTHER")

sum_filings <- function(data, ...) {
  data |>
    filter(!is.na(TOTAL_FILINGS)) |>
    group_by(...) |>
    summarise(across(all_of(filing_cols), sum_na), .groups = "drop")
}

# ---- national -----------------------------------------------------------

raw_quarterly <- read_parsed("0-data/uscourts/f2_three/f2_three.csv")

# Only build quarters up to the latest one actually in the raw data, never up
#  to today's date
last_quarter <- max(raw_quarterly$DATE[!is.na(raw_quarterly$impute)])
dates  <- seq(as.Date("1987/04/01"), last_quarter + 1, by = "3 month") - 1

bank_dates  <- raw_quarterly |>
  expand(nesting(DISTRICT_NS, DISTRICT, CIRCUIT, CIRCUIT_NUM, ST_ABRV, STATE),
         DATE = dates)

# Before 1995-12-31 the district chapter 12 counts are imputed (CHAP_12 is
#  missing and only `impute` is filled in)
banks  <- raw_quarterly |>
  right_join(bank_dates) |>
  mutate(YEAR = year(DATE),
         FISCAL_YEAR = fiscal_year(DATE),
         IMPUTED = is.na(CHAP_12) & !is.na(impute))

national_qtr <- banks |>
  group_by(DATE, YEAR, FISCAL_YEAR) |>
  summarise(CHAP_12 = sum_na(impute),
            IMPUTED = any(IMPUTED),
            .groups = "drop") |>
  filter(!is.na(CHAP_12))

# Annual totals, with how many quarters went into each one and how many of
#  those were imputed. COMPLETE is FALSE for a year that is not over yet (or,
#  for 1987 fiscal, starts before the data do), so a partial year is not
#  mistaken for a full one.
annual_totals <- function(data, year_var) {
  data |>
    group_by(YEAR = {{ year_var }}) |>
    summarise(CHAP_12 = sum(CHAP_12),
              QUARTERS = n(),
              QUARTERS_IMPUTED = sum(IMPUTED),
              .groups = "drop") |>
    mutate(COMPLETE = QUARTERS == 4)
}

calendar <- annual_totals(national_qtr, YEAR)
fiscal   <- annual_totals(national_qtr, FISCAL_YEAR) |>
  rename_with(~ paste0(.x, "_FISCAL"), -YEAR)

fiscal |>
  full_join(calendar, by = "YEAR") |>
  select(YEAR, CHAP_12_FISCAL, CHAP_12,
         QUARTERS_FISCAL, QUARTERS_IMPUTED_FISCAL, COMPLETE_FISCAL,
         QUARTERS, QUARTERS_IMPUTED, COMPLETE) |>
  arrange(YEAR) |>
  write_csv(paste0(local_dir, "/national_annual.csv"))

national_qtr |>
  filter(DATE > "1995-12-30") |>
  select(DATE, CHAP_12) |>
  write_csv(paste0(local_dir, "/national_quarterly.csv"))

banks |>
  sum_filings(DATE) |>
  write_csv(paste0(local_dir, "/national_quarterly_all.csv"))


# ---- district -----------------------------------------------------------

banks |>
  filter(DATE > "1995-12-30") |>
  group_by(DATE, DISTRICT, STATE, CIRCUIT) |>
  summarise(CHAP_12 = sum_na(impute)) |>
  write_csv(paste0(local_dir, "/district_quarterly.csv"))

banks |>
  # filter(DATE > "1995-12-30") |>
  group_by(DATE, DISTRICT, STATE, CIRCUIT) |>
  summarise(CHAP_12 = sum_na(impute),
            IMPUTED = any(IMPUTED)) |>
  write_csv(paste0(local_dir, "/district_quarterly_imputed.csv"))

banks |>
  sum_filings(DATE, DISTRICT, STATE, CIRCUIT) |>
  write_csv(paste0(local_dir, "/district_quarterly_all.csv"))

# ---- monthly ------------------------------------------------------------

monthly <- read_parsed("0-data/uscourts/f2_one/f2_one.csv")

monthly |>
  sum_filings(DATE) |>
  write_csv(paste0(local_dir, "/national_monthly.csv"))


monthly |>
  sum_filings(DATE, DISTRICT, STATE, CIRCUIT) |>
  write_csv(paste0(local_dir, "/district_monthly.csv"))


# ---- county -------------------------------------------------------------

county <- read_parsed("0-data/uscourts/f5a/f5a.csv") |>
  filter(grepl("12/31/", QTR_ENDED)) |>
  select(-NBCHAP_12) |>
  group_by(DATE, FIPS) |>
  summarise_at(vars(TOTAL_FILINGS:NBCHAP_13), sum_na) |>
  ungroup()

goss   <- read_csv("0-data/uscourts/archived/f5a/f5a_goss.csv") |>
  #read_rds("0-data/uscourts/archived/f5a/f5a_goss.rds") |>
  mutate(DATE = as.Date(paste0(YEAR, "-12-31"))) |>
  select(-YEAR, -NAME) |>
  # 1998 is in both, with the same counts: use the F-5A table
  filter(!DATE %in% county$DATE)

j5 <- county |>
  full_join(goss) |>
  complete(DATE, FIPS)

write_csv(j5, paste0(local_dir, "/county_annual.csv"))

county_qtr <- read_parsed("0-data/uscourts/f5a/f5a.csv") |>
  # filter(grepl("12/31/", QTR_ENDED)) |>
  select(-NBCHAP_12) |>
  group_by(DATE, FIPS) |>
  summarise_at(vars(TOTAL_FILINGS:NBCHAP_13), sum_na) |>
  ungroup()

j5_qtr <- county_qtr |>
  full_join(goss) |>
  complete(DATE, FIPS)

write_csv(j5_qtr, paste0(local_dir, "/county_12months.csv"))

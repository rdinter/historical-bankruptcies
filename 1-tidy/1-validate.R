# Validation checks for the U.S. Courts bankruptcy data
#
# Run after 1-tidy/1-bankruptcy-uscourts.R and before committing new data:
#   Rscript 1-tidy/1-validate.R
#
# Stops with an error listing every failed check. Each check exists because
#  that kind of error has shipped before, or easily could:
#  - 2023-06-30 was counted three times in the monthly files
#  - 2025-03-31 was published as zero chapter 12 filings because the tidy
#    step padded quarters up to today's date
#  - BCHAP_12 was published as 0 after 2018 even though it is not reported
#  - October and November months were given the previous fiscal year
#  - three published county tables of 2015 had filings in the wrong counties

# ---- start --------------------------------------------------------------

suppressPackageStartupMessages({
  library(lubridate)
  library(tidyverse)
})

source("R/read-parsed.R")

tidy_dir <- "1-tidy/bankruptcy"

read_tidy <- function(file) {
  read_csv(file.path(tidy_dir, file), show_col_types = FALSE,
           guess_max = 1e6)
}

failures <- character()
warnings_found <- character()
n_checks <- 0

# A check passes when `bad` has no rows. On failure the first few offending
#  rows are printed so the problem can be found quickly.
check_none <- function(bad, message, warn_only = FALSE) {
  n_checks <<- n_checks + 1
  if (nrow(bad) == 0) return(invisible(TRUE))
  label <- if (warn_only) "WARNING" else "FAIL"
  cat("\n", label, ": ", message, " (", nrow(bad), " rows)\n", sep = "")
  print(head(bad, 10))
  if (warn_only) {
    warnings_found <<- c(warnings_found, message)
  } else {
    failures <<- c(failures, message)
  }
  invisible(FALSE)
}

# Records a failure (instead of crashing) when a file lacks columns that
#  later checks need. Returns TRUE when all columns are present.
has_columns <- function(data, cols, file) {
  missing <- setdiff(cols, names(data))
  check_none(tibble(MISSING_COLUMN = missing),
             paste0(file, ": expected columns are missing"))
}

# Dates (quarter or month ends) missing between the first and last date
missing_periods <- function(dates, unit) {
  dates <- sort(unique(dates))
  starts <- seq(floor_date(min(dates), unit), floor_date(max(dates), unit),
                by = unit)
  expected <- ceiling_date(starts, unit) - 1
  tibble(DATE = expected[!expected %in% dates])
}

# Filing columns that both data sets share
count_cols <- c("TOTAL_FILINGS", "CHAP_7", "CHAP_11", "CHAP_12", "CHAP_13",
                "TOTAL_BUSINESS_FILINGS", "BCHAP_7", "BCHAP_11", "BCHAP_12",
                "BCHAP_13", "TOTAL_NON_BUSINESS_FILINGS", "NBCHAP_7",
                "NBCHAP_11", "NBCHAP_13",
                "CHAP_9", "CHAP_15", "TOTAL_OTHER", "TOTAL_BCHAP_OTHER")

# Compare two tables on `keys` and return rows where any shared count column
#  differs (NA on one side only counts as a difference)
mismatches <- function(x, y, keys, cols = count_cols) {
  cols <- intersect(cols, intersect(names(x), names(y)))
  joined <- inner_join(x, y, by = keys, suffix = c(".x", ".y"))
  differs <- map(cols, function(v) {
    a <- joined[[paste0(v, ".x")]]
    b <- joined[[paste0(v, ".y")]]
    xor(is.na(a), is.na(b)) | (!is.na(a) & !is.na(b) & a != b)
  })
  bad <- reduce(differs, `|`, .init = rep(FALSE, nrow(joined)))
  joined[bad, c(keys, paste0(rep(cols, each = 2), c(".x", ".y")))]
}

# ---- raw: quarterly and monthly -----------------------------------------

quarterly <- read_parsed("0-data/uscourts/f2_three/f2_three.csv")
monthly   <- read_parsed("0-data/uscourts/f2_one/f2_one.csv")

last_quarter <- max(quarterly$DATE[!is.na(quarterly$impute)])
last_month   <- max(monthly$DATE)
cat("Latest quarter in raw data:", format(last_quarter), "\n")
cat("Latest month in raw data:  ", format(last_month), "\n")

check_none(
  quarterly |> count(DATE, DISTRICT_NS) |> filter(n > 1),
  "raw quarterly: duplicate district-quarter rows"
)
check_none(
  monthly |> count(DATE, DISTRICT_NS) |> filter(n > 1),
  "raw monthly: duplicate district-month rows"
)

# Federal fiscal year: October 1 to September 30. Month-end dates in October
#  and November were once given the previous fiscal year.
for (d in list(list(quarterly, "quarterly"), list(monthly, "monthly"))) {
  check_none(
    d[[1]] |>
      filter(FISCAL_YEAR != year(DATE %m+% months(3))) |>
      distinct(DATE, FISCAL_YEAR),
    paste0("raw ", d[[2]], ": FISCAL_YEAR does not match October-September")
  )
}

check_none(
  missing_periods(quarterly$DATE[!is.na(quarterly$impute)], "quarter"),
  "raw quarterly: quarters missing between the first and last quarter"
)
check_none(
  missing_periods(monthly$DATE, "month"),
  "raw monthly: months missing between the first and last month"
)

# 2007-2012 come from pacer_monthly.zip, later months from U.S. Courts files
check_none(
  tibble(FIRST = min(monthly$DATE)) |> filter(FIRST != "2007-01-31"),
  "raw monthly: does not start at 2007-01-31 (were the PACER files read?)"
)

# Every period should have (close to) every district: currently 93 or 94
check_none(
  quarterly |> filter(!is.na(impute)) |> count(DATE) |> filter(n < 90),
  "raw quarterly: quarter with fewer than 90 districts"
)
check_none(
  monthly |> count(DATE) |> filter(n < 90),
  "raw monthly: month with fewer than 90 districts"
)

for (d in list(list(quarterly, "quarterly"), list(monthly, "monthly"))) {
  data <- d[[1]] |> filter(!is.na(TOTAL_FILINGS))
  label <- d[[2]]

  check_none(
    data |>
      filter(TOTAL_FILINGS !=
               TOTAL_BUSINESS_FILINGS + TOTAL_NON_BUSINESS_FILINGS) |>
      select(DATE, DISTRICT_NS, TOTAL_FILINGS, TOTAL_BUSINESS_FILINGS,
             TOTAL_NON_BUSINESS_FILINGS),
    paste0("raw ", label, ": business + non-business != total")
  )

  # Before 2018-09-30 the total also includes chapters 9, 15 and 304, which
  #  are not broken out, so the listed chapters can only be <= the total.
  #  From 2018-09-30 on, "other" covers them and the sum is exact.
  check_none(
    data |>
      filter(DATE < "2018-09-30",
             CHAP_7 + CHAP_11 + CHAP_12 + CHAP_13 > TOTAL_FILINGS) |>
      select(DATE, DISTRICT_NS, TOTAL_FILINGS, CHAP_7:CHAP_13),
    paste0("raw ", label, ": chapters add up to more than the total ",
           "(before 2018-09-30)")
  )
  check_none(
    data |>
      filter(DATE >= "2018-09-30",
             CHAP_7 + CHAP_11 + CHAP_13 + TOTAL_OTHER != TOTAL_FILINGS) |>
      select(DATE, DISTRICT_NS, TOTAL_FILINGS, CHAP_7, CHAP_11, CHAP_13,
             TOTAL_OTHER),
    paste0("raw ", label, ": chapters 7 + 11 + 13 + other != total ",
           "(from 2018-09-30)")
  )

  # Not reported in the newer format: must be NA, never 0
  check_none(
    data |> filter(DATE >= "2018-09-30", !is.na(BCHAP_12)) |>
      select(DATE, DISTRICT_NS, BCHAP_12),
    paste0("raw ", label, ": BCHAP_12 should be NA from 2018-09-30 ",
           "(not reported)")
  )
}

# Three months of the monthly table must add up to the quarterly table
monthly_as_quarters <- monthly |>
  mutate(DATE = ceiling_date(DATE, "quarter") - 1) |>
  group_by(DATE, DISTRICT_NS) |>
  summarise(MONTHS = n(),
            TOTAL_FILINGS = sum(TOTAL_FILINGS),
            CHAP_12 = sum(CHAP_12),
            .groups = "drop") |>
  filter(MONTHS == 3) |>
  select(-MONTHS)

check_none(
  mismatches(monthly_as_quarters, quarterly, c("DATE", "DISTRICT_NS"),
             c("TOTAL_FILINGS", "CHAP_12")),
  "raw: three months of monthly data != quarterly data"
)

# ---- tidy: national and district ---------------------------------------

nat_annual  <- read_tidy("national_annual.csv")
nat_qtr     <- read_tidy("national_quarterly.csv")
nat_qtr_all <- read_tidy("national_quarterly_all.csv")
nat_month   <- read_tidy("national_monthly.csv")
dist_qtr    <- read_tidy("district_quarterly.csv")
dist_imp    <- read_tidy("district_quarterly_imputed.csv")
dist_all    <- read_tidy("district_quarterly_all.csv")
dist_month  <- read_tidy("district_monthly.csv")

# Nothing after the latest raw release (catches padding up to today's date)
for (d in list(list(nat_qtr, "national_quarterly", last_quarter),
               list(nat_qtr_all, "national_quarterly_all", last_quarter),
               list(dist_qtr, "district_quarterly", last_quarter),
               list(dist_imp, "district_quarterly_imputed", last_quarter),
               list(dist_all, "district_quarterly_all", last_quarter),
               list(nat_month, "national_monthly", last_month),
               list(dist_month, "district_monthly", last_month))) {
  check_none(
    d[[1]] |> filter(DATE != d[[3]]) |> distinct(DATE) |>
      filter(DATE > d[[3]]),
    paste0(d[[2]], ": dates after the latest raw release")
  )
  check_none(
    tibble(LATEST = max(d[[1]]$DATE)) |> filter(LATEST != d[[3]]),
    paste0(d[[2]], ": does not reach the latest raw release ",
           "(was the tidy step rerun?)")
  )
}

check_none(missing_periods(nat_qtr$DATE, "quarter"),
           "national_quarterly: missing quarters")
check_none(missing_periods(nat_qtr_all$DATE, "quarter"),
           "national_quarterly_all: missing quarters")
check_none(missing_periods(nat_month$DATE, "month"),
           "national_monthly: missing months")

check_none(tibble(FIRST = c(min(nat_month$DATE), min(dist_month$DATE))) |>
             filter(FIRST != min(monthly$DATE)),
           "monthly tidy files do not start with the raw monthly data")

# National chapter 12 has never been below ~50 a quarter or ~5 a month
check_none(nat_qtr |> filter(is.na(CHAP_12) | CHAP_12 <= 0),
           "national_quarterly: chapter 12 is missing or zero")
check_none(nat_qtr_all |> filter(is.na(TOTAL_FILINGS) | TOTAL_FILINGS <= 0),
           "national_quarterly_all: total filings missing or zero")
check_none(nat_month |> filter(is.na(TOTAL_FILINGS) | TOTAL_FILINGS <= 0 |
                                 is.na(CHAP_12) | CHAP_12 <= 0),
           "national_monthly: total or chapter 12 filings missing or zero")

for (d in list(list(dist_qtr, "district_quarterly"),
               list(dist_imp, "district_quarterly_imputed"),
               list(dist_all, "district_quarterly_all"),
               list(dist_month, "district_monthly"))) {
  check_none(d[[1]] |> count(DATE, DISTRICT) |> filter(n > 1),
             paste0(d[[2]], ": duplicate district-date rows"))
}

# Not reported from 2018-09-30 on: must be NA, never 0
for (d in list(list(nat_qtr_all, "national_quarterly_all"),
               list(nat_month, "national_monthly"),
               list(dist_all, "district_quarterly_all"),
               list(dist_month, "district_monthly"))) {
  check_none(
    d[[1]] |> filter(DATE >= "2018-09-30", !is.na(BCHAP_12)) |>
      distinct(DATE),
    paste0(d[[2]], ": BCHAP_12 should be NA from 2018-09-30 (not reported)")
  )
}

# Chapters 9 and 15 and the "other chapters" totals are reported only from the
#  2018-09-30 table format on (monthly: from 2018-07-31). They must be present
#  in the "all chapters" files, NA before that, and add up after it.
other_cols <- c("CHAP_9", "CHAP_15", "TOTAL_OTHER", "TOTAL_BCHAP_OTHER")
for (d in list(list(nat_qtr_all, "national_quarterly_all", "2018-09-30"),
               list(nat_month, "national_monthly", "2018-07-31"),
               list(dist_all, "district_quarterly_all", "2018-09-30"),
               list(dist_month, "district_monthly", "2018-07-31"))) {
  if (!has_columns(d[[1]], other_cols, d[[2]])) next
  check_none(
    d[[1]] |>
      filter(DATE < d[[3]],
             if_any(all_of(other_cols), ~ !is.na(.x))) |>
      distinct(DATE),
    paste0(d[[2]], ": chapter 9/15/other columns should be NA before ", d[[3]])
  )
  check_none(
    d[[1]] |>
      filter(DATE >= d[[3]],
             TOTAL_OTHER != CHAP_9 + CHAP_12 + CHAP_15 |
               TOTAL_FILINGS != CHAP_7 + CHAP_11 + CHAP_13 + TOTAL_OTHER |
               TOTAL_BUSINESS_FILINGS !=
                 BCHAP_7 + BCHAP_11 + BCHAP_13 + TOTAL_BCHAP_OTHER) |>
      select(any_of(c("DATE", "DISTRICT")), TOTAL_FILINGS, TOTAL_OTHER,
             CHAP_9, CHAP_12, CHAP_15),
    paste0(d[[2]], ": chapter 9/12/15 do not add up to TOTAL_OTHER and totals")
  )
}

# National files must equal the sum of their district files
sum_districts <- function(data) {
  data |>
    group_by(DATE) |>
    summarise(across(any_of(count_cols),
                     ~ if (all(is.na(.x))) NA_real_ else sum(.x, na.rm = TRUE)),
              .groups = "drop")
}

check_none(mismatches(sum_districts(dist_qtr), nat_qtr, "DATE"),
           "national_quarterly != sum of district_quarterly")
check_none(mismatches(sum_districts(dist_all), nat_qtr_all, "DATE"),
           "national_quarterly_all != sum of district_quarterly_all")
check_none(mismatches(sum_districts(dist_month), nat_month, "DATE"),
           "national_monthly != sum of district_monthly")

# Three national months must equal the national quarter
nat_month_as_qtr <- nat_month |>
  mutate(DATE = ceiling_date(DATE, "quarter") - 1) |>
  group_by(DATE) |>
  filter(n() == 3) |>
  summarise(across(any_of(count_cols),
                   ~ if (all(is.na(.x))) NA_real_ else sum(.x)),
            .groups = "drop")

check_none(mismatches(nat_month_as_qtr, nat_qtr_all, "DATE"),
           "three months of national_monthly != national_quarterly_all")

# The imputed file must agree with the observed file wherever both exist,
#  and IMPUTED must be TRUE exactly before 1995-12-31
check_none(
  mismatches(dist_qtr, dist_imp, c("DATE", "DISTRICT"), "CHAP_12"),
  "district_quarterly != district_quarterly_imputed from 1995-12-31 on"
)
if (has_columns(dist_imp, "IMPUTED", "district_quarterly_imputed")) {
  check_none(
    dist_imp |>
      filter(!is.na(CHAP_12), IMPUTED != (DATE < "1995-12-31")) |>
      distinct(DATE, IMPUTED),
    "district_quarterly_imputed: IMPUTED flag does not match the imputed period"
  )
}

# ---- tidy: annual --------------------------------------------------------

check_none(nat_annual |> count(YEAR) |> filter(n > 1),
           "national_annual: duplicate years")

if (has_columns(nat_annual,
                c("QUARTERS", "QUARTERS_FISCAL", "COMPLETE", "COMPLETE_FISCAL"),
                "national_annual")) {
  check_none(
    nat_annual |>
      filter(COMPLETE != (QUARTERS == 4) |
               COMPLETE_FISCAL != (QUARTERS_FISCAL == 4) |
               QUARTERS > 4 | QUARTERS_FISCAL > 4),
    "national_annual: COMPLETE flags inconsistent with quarter counts"
  )

  # Only the first and last year may be incomplete
  inner_years <- nat_annual |> filter(YEAR > min(YEAR), YEAR < max(YEAR))
  check_none(
    inner_years |> filter(!COMPLETE | !COMPLETE_FISCAL),
    "national_annual: incomplete year in the middle of the series"
  )
}

# Annual totals must equal the quarterly ones where quarterly data exist
annual_from_qtr <- nat_qtr |>
  group_by(YEAR = year(DATE)) |>
  summarise(CHAP_12_Q = sum(CHAP_12), N = n(), .groups = "drop") |>
  filter(N == 4)

check_none(
  nat_annual |>
    inner_join(annual_from_qtr, by = "YEAR") |>
    filter(CHAP_12 != CHAP_12_Q) |>
    select(YEAR, CHAP_12, CHAP_12_Q),
  "national_annual: calendar-year chapter 12 != sum of national_quarterly"
)

# ---- tidy: county --------------------------------------------------------

# 12-month totals by county: county_annual has every calendar year,
#  county_12months also the other quarter ends (from 2008-09-30)
for (f in c("county_annual.csv", "county_12months.csv")) {
  county <- read_tidy(f) |> filter(!is.na(TOTAL_FILINGS))
  years  <- tibble(DATE = seq(as.Date("1991-01-01"), max(county$DATE) + 1,
                              by = "year") - 1)

  check_none(county |> count(DATE, FIPS) |> filter(n > 1),
             paste0(f, ": duplicate county-date rows"))
  check_none(years |> filter(!DATE %in% county$DATE),
             paste0(f, ": calendar years missing since 1990"))
  check_none(
    county |>
      filter(TOTAL_FILINGS !=
               TOTAL_BUSINESS_FILINGS + TOTAL_NON_BUSINESS_FILINGS,
             DATE >= "2004-12-31") |>
      select(DATE, FIPS, starts_with("TOTAL")),
    paste0(f, ": business + non-business != total (from 2004)")
  )
  # The county and quarterly tables are published separately and revised at
  #  different times, so they agree closely but not exactly
  check_none(
    county |>
      group_by(DATE) |>
      summarise(COUNTIES = sum(TOTAL_FILINGS)) |>
      inner_join(
        nat_qtr_all |>
          arrange(DATE) |>
          mutate(QUARTERS = zoo::rollapplyr(TOTAL_FILINGS, 4, sum, fill = NA)) |>
          select(DATE, QUARTERS),
        by = "DATE") |>
      filter(abs(COUNTIES / QUARTERS - 1) > 0.01),
    paste0(f, ": counties differ by more than 1% from four national quarters")
  )
}

# The published county tables for 2015-03-31, 2015-06-30 and 2015-09-30 had 2%
#  to 5% of all filings in the wrong counties, with the right national totals.
#  On every other date at most 0.3% are in another county than in the FJC case
#  data. Dates after the last FJC quarter are not checked.
fjc_county <- read_csv("0-data/fjc/IDB/f5a_quarterly.csv",
                       show_col_types = FALSE, guess_max = 1e6) |>
  mutate(FIPS = parse_number(as.character(D1CNTY))) |>
  filter(!is.na(FIPS)) |>
  group_by(FIPS, DATE = QTR_ENDED) |>
  summarise(FJC = sum(TOTAL_FILINGS), .groups = "drop") |>
  complete(FIPS, DATE, fill = list(FJC = 0)) |>
  arrange(FIPS, DATE) |>
  group_by(FIPS) |>
  mutate(FJC = zoo::rollapplyr(FJC, 4, sum, fill = NA)) |>
  ungroup() |>
  filter(!is.na(FJC))

check_none(
  read_tidy("county_12months.csv") |>
    filter(!is.na(TOTAL_FILINGS)) |>
    select(DATE, FIPS, TOTAL_FILINGS) |>
    full_join(fjc_county, by = c("DATE", "FIPS")) |>
    group_by(DATE) |>
    filter(any(!is.na(TOTAL_FILINGS)), any(!is.na(FJC))) |>
    summarise(MOVED = sum(abs(coalesce(TOTAL_FILINGS, 0) -
                                coalesce(FJC, 0))) / 2 /
                sum(TOTAL_FILINGS, na.rm = TRUE)) |>
    filter(MOVED > 0.01),
  "county_12months: more than 1% of filings in another county than in FJC data"
)

# ---- warnings: things to look at, not necessarily wrong ------------------

# A month far above or below the surrounding year (the 2023-06-30 triple
#  count was about 3x its neighbours)
check_none(
  nat_month |>
    arrange(DATE) |>
    mutate(NEIGHBOURS = zoo::rollapply(TOTAL_FILINGS, 13, median,
                                       fill = NA, partial = TRUE),
           RATIO = TOTAL_FILINGS / NEIGHBOURS) |>
    filter(RATIO > 1.75 | RATIO < 0.5) |>
    select(DATE, TOTAL_FILINGS, NEIGHBOURS, RATIO),
  "national_monthly: month far from its neighbours, check the source table",
  warn_only = TRUE
)

# ---- result --------------------------------------------------------------

cat("\n", n_checks, " checks run: ", length(failures), " failed, ",
    length(warnings_found), " warnings\n", sep = "")

if (length(failures) > 0) {
  stop("Validation failed. Do not commit these outputs:\n  - ",
       paste(failures, collapse = "\n  - "), call. = FALSE)
}

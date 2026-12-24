# Helpers for the FJC Integrated Database (IDB) case-level files.

# Read a file written by 0-data/0-fjc-parse.R (raw_ch12s_new.csv or
#  raw_business_new.csv) from its CSV.
#
# Every column is read as text, as the parser's fread() call left most of
#  them: CASEKEY keeps its leading zeros, dates stay "%m/%d/%Y" text for the
#  tidy step to convert, and empty strings stay empty. Only "NA" is missing.
#  Read this way, raw_ch12s_new.csv reproduces the published case-level files
#  exactly, so the tidy step does not need the parser's ignored .rds copies.
read_fjc_raw <- function(path) {
  readr::read_csv(path, col_types = readr::cols(.default = "c"), na = "NA",
                  progress = FALSE)
}

# Chapter 12 debt limits for family farmers and family fishermen (11 U.S.C.
#  101(18) and 101(19A)), one row per change, with the date it took effect:
#  - 1986-11-26: chapter 12 enacted, $1,500,000 for farmers
#  - 2005-10-17: BAPCPA effective date, $3,237,000; fishermen added
#  - every April 1 of 2007, 2010, ...: the three-year inflation adjustment
#    under 11 U.S.C. 104
#  - 2019-08-23: Family Farmer Relief Act of 2019, $10,000,000 for farmers
# FAQ.Rmd shows the same limits in its ch12_limits table.
read_ch12_limits <- function(path = "0-data/ch12_debt_limits.csv") {
  readr::read_csv(path, col_types = readr::cols(date = readr::col_date(),
                                                .default = readr::col_double()),
                  progress = FALSE)
}

# The family-farmer debt limit in force on each date: the limit whose
#  effective date is the latest one on or before the date, so a case filed on
#  an effective date gets the new limit. NA before chapter 12 existed
#  (1986-11-26) and for missing dates.
ch12_debt_limit <- function(dates, limits = read_ch12_limits()) {
  limits <- limits[order(limits$date), ]
  i <- findInterval(as.numeric(as.Date(dates)), as.numeric(limits$date))
  i[i == 0] <- NA
  limits$debt_farmer[i]
}

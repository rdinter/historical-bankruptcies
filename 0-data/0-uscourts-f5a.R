# Annual Bankruptcy Filings at County Level: F-5a Tables
#  ! need to add in quarterly level values based upon subtracting values...

# ---- start --------------------------------------------------------------


library(lubridate)
library(readxl)
library(stringr)
library(tidyverse)
library(zoo)

source("R/parse-uscourts.R")

# On the U.S. Courts website F-5a Tables start the quarter ending on 31 March
#  2013 then continue indefinitely. Older ones come from PACER (see below). The files start of as .xls files, but it seems like they
#  have shifted to the .xlsx format as of 31 September 2016.

# Create a directory for the data
local_dir    <- "0-data/uscourts/f5a"
data_source <- paste0(local_dir, "/raw")
if (!file.exists(local_dir)) dir.create(local_dir, recursive = T)
if (!file.exists(data_source)) dir.create(data_source)

# Published tables that credit 2% to 5% of filings to the wrong counties. (The
#  Excel and PDF files agree, so it is not a parsing error.) The FJC counts are
#  used for these dates instead: 1-tidy/1-validate.R compares every other date.
wrong_counties <- as.Date(c("2015-03-31", "2015-06-30", "2015-09-30"))

# ---- read ---------------------------------------------------------------


# There's a problem with the .xlsx files. I had to manually save them as
#  .xls files for them to be readable. Will need to update this later.
f5a_files <- dir(data_source, full.names = T, pattern = ".xls", recursive = T)
# f5a_files <- f5a_files[tools::file_ext(f5a_files) != "xlsx"]

# Older tables, downloaded from PACER: years ending 1998-12-31, 2004-12-31 to
#  2008-12-31, 2009-09-30, and every quarter from 2010-03-31 to 2012-12-31.
#  They cannot be downloaded again from U.S. Courts, so the zip file is in git.
#  (The 2009-09-30 file was first named 2009-12-31. Its title and totals are for
#  September, so it was renamed in the zip.)
pacer_dir <- file.path(tempdir(), "pacer_counties")
unzip(paste0(local_dir, "/pacer_counties.zip"), exdir = pacer_dir,
      junkpaths = TRUE)
pacer_files <- dir(pacer_dir, full.names = T, pattern = "\\.xls$")

# Need to have previously ran the IDB files 0-fjc-data.R and 0-fjc-f5a.R
f5a_qtrly <- read_csv("0-data/fjc/IDB/f5a_quarterly.csv") |> 
  # read_rds("0-data/fjc/IDB/f5a_quarterly.rds") |> 
  # ungroup() |> 
  rename_all(function(x) paste0(x, "_qtr")) |> 
  rename(DATE = QTR_ENDED_qtr, FIPS = D1CNTY_qtr,
         DISTRICT_NS = DISTRICT_NS_qtr) |> 
  group_by(DISTRICT_NS) |> 
  complete(FIPS, DATE) |> 
  mutate_if(is.numeric, ~ifelse(is.na(.), 0, .)) |> 
  # replace(is.na(.), 0) #|> 
  mutate(DATE = as.Date(DATE),
        FIPS = parse_number(FIPS))

f5a_year <- f5a_qtrly |> 
  group_by(DISTRICT_NS, FIPS) |> 
  mutate_at(vars(-DATE, -DISTRICT_NS, -FIPS),
            function(x) rollapplyr(x, 4, sum, fill = NA)) |> 
  # Published tables cover every quarter from 2010-03-31 on
  filter(DATE < "2010-03-31" | DATE %in% wrong_counties)

if (!all(wrong_counties %in% f5a_year$DATE)) {
  stop("f5a_quarterly.csv has no FJC counts for ",
       paste(setdiff(as.character(wrong_counties),
                     as.character(f5a_year$DATE)), collapse = ", "))
}

f5a_year1 <- read_csv("0-data/uscourts/district_ns.csv") |> 
  right_join(f5a_year) |> 
  mutate(DATE = as.Date(DATE, "%Y/%m/%d"),
         QTR_ENDED = format(DATE, "%m/%d/%y"),
         YEAR = year(DATE),
         FISCAL_YEAR = year(floor_date(DATE + 1, unit = "year")),
         ST_ABRV = state.abb[match(STATE,toupper(state.name))],
         ST_ABRV = ifelse(STATE == "DISTRICT OF COLUMBIA", "DC", ST_ABRV)) |> 
  arrange(DATE) |> 
  filter(!is.na(TOTAL_FILINGS_qtr), TOTAL_FILINGS_qtr != 0)

# Remove _qtr from names
names(f5a_year1) <- str_remove_all(names(f5a_year1), "_qtr")


# ---- sum-check ----------------------------------------------------------

# For the PACER files, whose columns are not all identified by a clean header:
#  stop unless the parts of every county row add up, which they would not if a
#  number were split or in the wrong column, and the counties add up to the
#  national total. (2008-12-31 lacks 14 filings in its county rows: 12 in MN
#  and 2 in NCM. Every other file adds up exactly.)
check_sums <- function(counts, rows, file) {
  bad <- counts |> 
    filter(TOTAL_FILINGS != TOTAL_BUSINESS_FILINGS +
             TOTAL_NON_BUSINESS_FILINGS |
             CHAP_7 != BCHAP_7 + NBCHAP_7 |
             CHAP_11 != BCHAP_11 + NBCHAP_11 |
             CHAP_12 != BCHAP_12 |
             CHAP_13 != BCHAP_13 + NBCHAP_13 |
             CHAP_7 + CHAP_11 + CHAP_12 + CHAP_13 > TOTAL_FILINGS)
  if (nrow(bad)) {
    parse_fail(file, NULL, nrow(bad), " county row(s) do not add up, e.g. ",
               bad$COUNTY[1], " ", bad$FIPS[1])
  }
  national <- parse_number(rows$TOTAL_FILINGS[1])
  missing  <- national - sum(counts$TOTAL_FILINGS)
  if (missing != ifelse(grepl("2008_12_31", file), 14, 0)) {
    parse_fail(file, NULL, "the counties add up to ", missing,
               " less than the national total")
  }
  invisible(TRUE)
}

# ---- text-files ---------------------------------------------------------

txt_pos <- fwf_widths(c(18, 5, 9, 10, 8, 4, 8, 9, 8, 7, 6, 7, 10, 10, 4, 8),
                      col_names = c("COUNTY", "FIPS", "TOTAL_FILINGS",
                                    "CHAP_7", "CHAP_11", "CHAP_12", "CHAP_13",
                                    "TOTAL_BUSINESS_FILINGS", "BCHAP_7",
                                    "BCHAP_11", "BCHAP_12", "BCHAP_13",
                                    "TOTAL_NON_BUSINESS_FILINGS", "NBCHAP_7",
                                    "NBCHAP_11", "NBCHAP_13"))

f5a_txt_files <- dir(pacer_dir, pattern = "\\.txt$", full.names = T)

txt_f5a <- map(f5a_txt_files, function(x) {
  txt_date <- file_date(x, "f5a")
  # read_fwf() always returns the 16 columns of txt_pos, so the column
  #  count cannot be checked here; the district, count and sum checks
  #  below still apply.
  temp    <- read_fwf(x, col_positions = txt_pos,
                      col_types = cols(.default = "c"))
  
  temp <- temp[, colSums(is.na(temp)) < nrow(temp)]
  temp <- temp[rowSums(is.na(temp)) != ncol(temp), ]
  
  rows    <- county_rows(temp, x) |> 
    through_gas(x, NULL, txt_date)
  results <- county_counts(rows, NBCHAP_13, x)
  check_sums(results, rows, x)
  
  results$DATE <- format(txt_date, "%Y/%m/%d")
  
  results$FIPS <- parse_number(str_remove(results$FIPS, "\\*"))
  
  return(results)
})

f5a_txt <- bind_rows(txt_f5a)

# ---- excel-files --------------------------------------------------------

f5a_names <- c("COUNTY", "FIPS", f2_names[-1])
f5a_names_2018 <- c("COUNTY", "FIPS", f2_names_2018[-1])
f5a_names_other <- c("COUNTY", "FIPS", f2_names_other[-1])

xls_f5a <- map(f5a_files, function(x) {
  period_end <- file_date(x, "f5a")
  temp    <- read_excel(x, col_names = F)
  
  temp <- temp[, colSums(is.na(temp)) < nrow(temp)]
  
  # From 2018-09-30 chapters 9, 12 and 15 are grouped as "other" on the
  #  first sheet and broken out on the second. The layout is read from the
  #  header; the date is only a cross-check.
  layout <- sheet_layout(temp, x, 1)
  if (!layout %in% c("old", "2018") ||
      (period_end >= as.Date("2018-09-30")) != (layout == "2018")) {
    parse_fail(x, 1, "unexpected layout \"", layout, "\" for this date; ",
               "the \"other chapters\" layout is expected from 2018-09-30 ",
               "on, and only then")
  }
  col_names <- if (layout == "2018") f5a_names_2018 else f5a_names
  
  temp <- fit_columns(temp, col_names, x, 1)
  check_period(temp, x, 1, period_end)
  names(temp) <- col_names
  
  results <- county_rows(temp, x, 1) |> 
    through_gas(x, 1, period_end) |> 
    county_counts(NBCHAP_13, x, 1)
  
  results$DATE <- format(period_end, "%Y/%m/%d")
  
  if (layout == "2018") {
    if (length(excel_sheets(x)) < 2) {
      parse_fail(x, NULL, "no second (chapter 9/12/15) sheet")
    }
    temp2 <- read_excel(x, sheet = 2)
    if (sheet_layout(temp2, x, 2) != "other") {
      parse_fail(x, 2, "expected the chapter 9/12/15 sheet")
    }
    temp2 <- fit_columns(temp2, f5a_names_other, x, 2)
    names(temp2) <- f5a_names_other
    
    # (The rows after "GAS" used to be dropped after the counts were
    #  converted here; the order makes no difference to the result.)
    results2 <- county_rows(temp2, x, 2) |> 
      through_gas(x, 2, period_end) |> 
      county_counts(OTHERS, x, 2)
    
    results <- results2 |> 
      select(COUNTY, FIPS, DISTRICT_NS, CHAP_9, CHAP_12, CHAP_15) |> 
      right_join(results)
  }
  
  results <- results |> 
    mutate(FIPS = parse_number(str_remove(FIPS, "\\*")))
  
  return(results)
})

# ---- pacer-excel --------------------------------------------------------

# Up to 2008 the header text is cut up across the columns ("BUSINES|S CHAP"),
#  so it cannot be matched column by column as fit_columns() does. Its last
#  row, put back together, must still name the 16 columns in order.
old_header <- "COUNTYCODEFILINGS7111213FILINGS7111213FILINGS71113"

pacer_f5a <- map(pacer_files, function(x) {
  period_end <- file_date(x, "f5a")
  temp <- read_excel(x, col_names = F, col_types = "text",
                     .name_repair = "unique_quiet")
  temp <- temp[, colSums(is.na(temp)) < nrow(temp)]
  
  # Three titles give the year as "0201" (2010-09-30, 2011-03-31, 2011-09-30)
  if (basename(x) %in% paste0("f5a_", c("2010_09_30", "2011_03_31",
                                        "2011_09_30"), ".xls")) {
    temp[[1]][1] <- str_replace(temp[[1]][1], "0201\\s*$",
                                as.character(year(period_end)))
  }
  check_period(temp, x, 1, period_end)
  
  if (period_end <= as.Date("2008-12-31")) {
    top <- temp[seq_len(table_start(temp[[1]], x) - 1), ]
    header <- apply(top, 1, function(r) {
      str_remove_all(paste(na.omit(r), collapse = ""), "[^A-Z0-9]")
    })
    if (ncol(temp) != 16 || !old_header %in% header) {
      parse_fail(x, 1, "the columns do not match the expected layout")
    }
  } else {
    temp <- fit_columns(temp, f5a_names, x, 1)
  }
  names(temp) <- f5a_names
  
  rows    <- county_rows(temp, x, 1) |> 
    through_gas(x, 1, period_end)
  results <- county_counts(rows, NBCHAP_13, x, 1)
  check_sums(results, rows, x)
  
  results |> 
    mutate(DATE = format(period_end, "%Y/%m/%d"),
           FIPS = parse_number(str_remove(FIPS, "\\*")))
})

f5a <- bind_rows(xls_f5a) |> 
  bind_rows(f5a_txt, pacer_f5a)

# 2018-09-30 combines Arkansas Eastern and Western into one, not sure why
arkansas_hack <- data.frame(STATE = "ARKANSAS", DISTRICT = "ARKANSAS",
                            DISTRICT_NS = "AR", CIRCUIT = "EIGHTH CIRCUIT",
                            CIRCUIT_NUM = "8TH")
# Guam hack
guam_hack <- data.frame(STATE = "GUAM", DISTRICT = "GUAM",
                        DISTRICT_NS = "GU", CIRCUIT = "NINTH CIRCUIT",
                        CIRCUIT_NUM = "9TH")

f5a <- read_csv("0-data/uscourts/district_ns.csv") |> 
  bind_rows(arkansas_hack, guam_hack) |> 
  right_join(f5a) |> 
  mutate(DATE = as.Date(DATE, "%Y/%m/%d"),
         QTR_ENDED = format(DATE, "%m/%d/%y"),
         YEAR = year(DATE),
         FISCAL_YEAR = year(floor_date(DATE + 1, unit = "year")),
         ST_ABRV = state.abb[match(STATE,toupper(state.name))],
         ST_ABRV = ifelse(STATE == "DISTRICT OF COLUMBIA", "DC", ST_ABRV)) |> 
  arrange(DATE) |> 
  filter(!DATE %in% wrong_counties)

miss_date <- unique(f5a$DATE)

# Now bind_rows with the f5a_year: the FJC counts fill in only the dates that
#  have no published table (2008-09-30, 2009-03-31, 2009-06-30, 2009-12-31) or
#  a wrong one (wrong_counties)
f5a <- f5a_year1 |> 
  filter(!(DATE %in% miss_date)) |> 
  bind_rows(f5a) |> 
  arrange(DATE, DISTRICT_NS, FIPS)

# # A mild QA check
# f5a |>
#   group_by(DATE) |>
#   tally() |> View()

write_csv(f5a, paste0(local_dir, "/f5a.csv"))
write_rds(f5a, paste0(local_dir, "/f5a.rds"))


# ---- 3-month ------------------------------------------------------------


# The original f5a data are for the 12-month period, but we want this as a
#  quarterly measure since those are the intervals of observation.

# f5a_qtr <- f5a |> 
#   select(DISTRICT_NS, CIRCUIT_NUM, FIPS, DATE, TOTAL_FILINGS:NBCHAP_13,
#          CHAP_9:TOTAL_BCHAP_OTHER) |> 
#   group_by(DISTRICT_NS, CIRCUIT_NUM) |> 
#   complete(FIPS, DATE) |> 
#   replace(is.na(.), 0)
# 
# f5a_both <- f5a_qtr |> 
#   full_join(f5a_qtrly) |> 
#   arrange(DATE, DISTRICT_NS, FIPS)
# 
# fart <- f5a_both |> 
#   group_by(DISTRICT_NS, FIPS) |> 
#   mutate(fart = TOTAL_FILINGS - lag(TOTAL_FILINGS_qtr) -
#            lag(TOTAL_FILINGS_qtr, 2) - lag(TOTAL_FILINGS_qtr, 3))
# 
# 
# write_csv(f5a_qtr, paste0(local_dir, "/f5a_quarterly.csv"))
# write_rds(f5a_qtr, paste0(local_dir, "/f5a_quarterly.rds"))

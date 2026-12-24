# Monthly Bankruptcy Filings: F-2 Tables

library(lubridate)
library(readxl)
library(stringr)
library(tidyverse)
library(zoo)

source("R/parse-uscourts.R")

# F-2 Tables, start quarterly on 31 March 2001 then continue indefinitely. The
#  files start of as .xls files, although there are two random years which are
#  pdfs, but it seems like they have shifted to the .xlsx format now.

# Create a directory for the data
local_dir    <- "0-data/uscourts/f2_one"
data_source  <- paste0(local_dir, "/raw")
if (!file.exists(local_dir)) dir.create(local_dir, recursive = T)
if (!file.exists(data_source)) dir.create(data_source)

f2_files <- dir(data_source, full.names = T, pattern = ".xls")

# ---- excel-files --------------------------------------------------------

# Each file holds the three months of a quarter. Up to 2018-06-30 that is
#  three sheets, one per month. From 2018-09-30 chapters 9, 12 and 15 are
#  lumped as "other" on each month's sheet and broken out on a second sheet,
#  so there are six: month 1, month 1 (9, 12, 15), month 2, ... The layout
#  of each sheet is read from its header (sheet_layout()), and the title of
#  each sheet must name the month it is used for.

xls_f2 <- map(f2_files, function(x){
  f2_date <- file_date(x, "f2_one")
  print(format(f2_date, "%Y/%m/%d"))
  f2_sheets <- excel_sheets(x)
  
  sheets <- map(seq_along(f2_sheets), function(y) {
    temp1 <- read_excel(x, col_names = F, sheet = y)
    temp1[, colSums(is.na(temp1)) < nrow(temp1)]
  })
  layouts <- map_chr(seq_along(sheets),
                     ~ sheet_layout(sheets[[.x]], x, .x))
  
  if (identical(layouts, rep("old", 3))) {
    sheet_month <- 1:3
  } else if (identical(layouts, rep(c("2018", "other"), 3))) {
    sheet_month <- rep(1:3, each = 2)
  } else {
    parse_fail(x, NULL, "unexpected sheet layouts (",
               paste(layouts, collapse = ", "), "); expected three monthly ",
               "sheets, or three pairs of a monthly sheet and its chapter ",
               "9/12/15 sheet")
  }
  if ((f2_date >= as.Date("2018-09-30")) != (layouts[1] == "2018")) {
    # The layout comes from the sheets; the date is only a cross-check
    parse_fail(x, NULL, "the \"other chapters\" layout is expected from ",
               "2018-09-30 on, and only then")
  }
  
  temp <- map(seq_along(sheets), function(y) {
    month <- as.numeric(format(f2_date, "%m")) - 3 + sheet_month[y]
    month_end <- as.Date(as.yearmon(paste0(format(f2_date, "%Y/"), month),
                                    "%Y/%m"), frac = 1)
    
    col_names <- switch(layouts[y], old = f2_names, "2018" = f2_names_2018,
                        other = f2_names_other)
    temp1 <- fit_columns(sheets[[y]], col_names, x, y)
    check_period(temp1, x, y, month_end)
    
    results <- district_rows(temp1, col_names, x, y, f2_date)
    
    results$month <- month
    results$DATE <- month_end
    
    return(results)
  })
  
  results <- bind_rows(temp)
  
  # Hack for 2018-09-30 and beyond
  results <- results |> 
    group_by(DISTRICT_NS, DATE, month) |> 
    summarise(across(everything(), ~first(na.omit(.x))),
              .groups = "drop_last")
  
  return(results)
})

# xls_f2

# ---- pacer --------------------------------------------------------------

# Files in raw/pacer, if any, are named like xx_YYYY-MM-DD.xls (no such files
#  at present).
f2_files <- dir(paste0(data_source, "/pacer"), full.names = T,
                pattern = ".xls")

pacer_f2 <- map(f2_files, function(x){
  # Error currently: Error in read_fun(path = path, sheet_i = sheet, limits =
  # limits, shim = shim,  : basic_string::_M_construct null not valid
  temp <- read_excel(x, col_names = F)
  # Alternative
  # temp <- gdata::read.xls(x)
  
  pacer_date <- file_date(x, ".{2}", sep = "[-_]")
  
  temp <- temp[, colSums(is.na(temp)) < nrow(temp)]
  temp <- fit_columns(temp, f2_names, x)
  
  results <- district_rows(temp, f2_names, x, NULL, pacer_date)
  
  results$DATE <- pacer_date
  
  results$month <- month(results$DATE)
  
  return(results)
})

# ---- clean-up -----------------------------------------------------------

f2_one <- bind_rows(pacer_f2, xls_f2)

# Next, need to remove the Circuits and Total. Then turn values to numeric.
#  There's a problem with commas when coerced to numeric, remove commas
#  (circuits is defined in R/parse-uscourts.R)
f2_one <- f2_one |> 
  filter(!(DISTRICT_NS %in% circuits)) |> 
  # (the data are still grouped by DISTRICT_NS and DATE, which across()
  #  leaves out by itself)
  mutate(across(!any_of(c("DISTRICT_NS", "DATE", "month")),
                ~str_replace(.x, "-", "0")),
         across(!any_of(c("DISTRICT_NS", "DATE", "month")), parse_number))

# 2018-09-30 combines Arkansas Eastern and Western into one, not sure why
arkansas_hack <- data.frame(STATE = "ARKANSAS", DISTRICT = "ARKANSAS",
                            DISTRICT_NS = "AR", CIRCUIT = "EIGHTH CIRCUIT",
                            CIRCUIT_NUM = "8TH")
# Guam hack
guam_hack <- data.frame(STATE = "GUAM", DISTRICT = "GUAM",
                        DISTRICT_NS = "GU", CIRCUIT = "NINTH CIRCUIT",
                        CIRCUIT_NUM = "9TH")

f2_one <- read_csv("0-data/uscourts/district_ns.csv") |> 
  bind_rows(arkansas_hack, guam_hack) |> 
  right_join(f2_one) |> 
  mutate(QTR_ENDED = quarter(DATE, with_year = T),
         YEAR = year(DATE),
         # Federal fiscal year runs October 1 to September 30, so October,
         #  November and December belong to the next fiscal year
         FISCAL_YEAR = year(DATE %m+% months(3)),
         ST_ABRV = state.abb[match(STATE,toupper(state.name))],
         ST_ABRV = ifelse(STATE == "DISTRICT OF COLUMBIA", "DC", ST_ABRV)) |> 
  arrange(DATE)

# # A mild QA check
# f2_one |> 
#   group_by(DATE) |> 
#   tally() |> View()

write_csv(f2_one, paste0(local_dir, "/f2_one.csv"))
write_rds(f2_one, paste0(local_dir, "/f2_one.rds"))

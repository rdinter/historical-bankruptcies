# Quarterly Bankruptcy Filings: F-2 Tables

# ---- start --------------------------------------------------------------

# Need to read in the two missing xls files (2004-12-31 and 2005-03-31),
#  which are only PDFs
# sudo apt install default-jdk
# sudo R CMD javareconf
# install.packages("rJava")
# pak::pak("ropensci/tabulapdf")
library(tabulapdf)

# library(gdata)
library(readxl)
library(xlsx)
library(stringi)
library(stringr)
library(tidyverse)

source("R/parse-uscourts.R")

# F-2 Tables, start quarterly on 31 March 2001 then continue indefinitely. The
#  files start of as .xls files, although there are two random years which are
#  pdfs, but it seems like they have shifted to the .xlsx format now.

# Create a directory for the data
local_dir    <- "0-data/uscourts/f2_three"
data_source <- paste0(local_dir, "/raw")
if (!file.exists(local_dir)) dir.create(local_dir, recursive = T)
if (!file.exists(data_source)) dir.create(data_source)

f2_files <- dir(data_source, full.names = T, pattern = ".xls")

# ---- excel-files --------------------------------------------------------

xls_f2 <- map(f2_files, function(x){
  print(x)
  period_end <- file_date(x, "f2_three")
  temp    <- tryCatch(read_excel(x, col_names = F),
                      error = function(e) xlsx::read.xlsx(x, 1))
  
  # remove columns full of NA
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
  col_names <- if (layout == "2018") f2_names_2018 else f2_names
  
  temp <- fit_columns(temp, col_names, x, 1)
  check_period(temp, x, 1, period_end)
  
  results <- district_rows(temp, col_names, x, 1, period_end)
  
  results$DATE <- format(period_end, "%Y/%m/%d")
  
  if (layout == "2018") {
    if (length(excel_sheets(x)) < 2) {
      parse_fail(x, NULL, "no second (chapter 9/12/15) sheet")
    }
    temp2 <- read_excel(x, sheet = 2)
    if (sheet_layout(temp2, x, 2) != "other") {
      parse_fail(x, 2, "expected the chapter 9/12/15 sheet")
    }
    temp2 <- fit_columns(temp2, f2_names_other, x, 2)
    results2 <- district_rows(temp2, f2_names_other, x, 2, period_end)
    
    results <- results2 |> 
      select(DISTRICT_NS, CHAP_9, CHAP_12, CHAP_15) |> 
      right_join(results)
  }
  
  return(results)
})

# ---- pdf-files ----------------------------------------------------------

# Need to read in the two missing xls files (2004-12-31 and 2005-03-31),
#  which are only PDFs

f2_pdf <- dir(data_source, full.names = T, pattern = ".pdf")
f2_pdf <- f2_pdf[grepl("2004_12_31|2005_03_31", f2_pdf)]

# Read in those dang pdf files
pdf_f2 <- map(f2_pdf, function(x) {
  pdf_date <- file_date(x, "f2_three")
  temp <- extract_tables(x, col_names = FALSE)
  
  temp_df <- map(temp, function(y) {
    # if there are more than 15 columns, then we need to squish.
    df <- select(y, where(~!is.logical(.)))
    
    if (ncol(df) > 15) {
      j5 <- df |> 
        mutate(X14 = coalesce(as.character(X14), as.character(X15))) |> 
        select(-X15)
    } else {
      j5 <- df
    }
    
    result <- as.matrix(j5[,colSums(is.na(j5)) < nrow(j5)])
    colnames(result) <- NULL
    
    return(as.data.frame(result))
  })
  
  temp <- bind_rows(temp_df)
  
  # The PDF tables have no header rows to check, so check the number of
  #  columns, the row labels and the counts
  if (ncol(temp) != length(f2_names)) {
    parse_fail(x, NULL, "expected ", length(f2_names), " columns in the ",
               "PDF tables but found ", ncol(temp))
  }
  names(temp) <- f2_names
  
  # Remove punctuation and white spaces
  temp$DISTRICT_NS <- clean_label(temp$DISTRICT_NS)
  check_districts(temp$DISTRICT_NS, pdf_date, x)
  check_counts(temp, f2_names[-1], x)
  
  temp$DATE <- format(pdf_date, "%Y/%m/%d")
  
  return(temp)
})

# ---- archived -----------------------------------------------------------

f2_three <- bind_rows(xls_f2, pdf_f2) |> 
  mutate(DATE = as.Date(DATE, "%Y/%m/%d"))

# Next, need to remove the Circuits and Total. Then turn values to numeric.
#  There's a problem with commas when coerced to numeric, remove commas
#  (circuits is defined in R/parse-uscourts.R)
f2_three <- f2_three |> 
  filter(!(DISTRICT_NS %in% circuits)) |> 
  mutate(across(-c(DISTRICT_NS, DATE), ~as.integer(gsub(",", "", .x))))

f2_three[is.na(f2_three)] <- 0

# The line above also zero-fills columns that a table format never reports.
#  Put those back to NA so "not reported" is not published as "zero filings":
#  - before 2018-09-30 there is no "other" (9/15) breakdown
#  - from 2018-09-30 onward chapter 12 is on a separate sheet with no
#    business/non-business split, so BCHAP_12 is not reported
f2_three <- f2_three |>
  mutate(TOTAL_OTHER = if_else(DATE < "2018-09-30",
                               NA_real_, TOTAL_OTHER),
         TOTAL_BCHAP_OTHER = if_else(DATE < "2018-09-30",
                                     NA_real_, TOTAL_BCHAP_OTHER),
         CHAP_9 = if_else(DATE < "2018-09-30", NA_real_, CHAP_9),
         CHAP_15 = if_else(DATE < "2018-09-30", NA_real_, CHAP_15),
         BCHAP_12 = if_else(DATE >= "2018-09-30", NA_real_, BCHAP_12))

archived <- read_csv("0-data/uscourts/archived/f2_three/f2_three_archive.csv")

f2_three <- archived |> 
  filter(!is.na(DISTRICT_NS), DATE < "2001-03-31") |> 
  select(DATE, DISTRICT_NS, CHAP_12) |> 
  bind_rows(f2_three) |> 
  arrange(DATE)

# ADD IN TEMPORARY IMPUTATION METHOD FOR QUARTERLY DATA
j5 <- read_rds("0-data/uscourts/archived/f2/f2_temp.rds") |> 
  filter(!is.na(STATE), DATE < "1995-12-31") |> 
  select(DATE, DISTRICT_NS, impute)

f2_three <- bind_rows(f2_three, j5) |> 
  arrange(DATE) |> 
  mutate(impute = ifelse(is.na(impute), CHAP_12, impute))

# ---- clean-up -----------------------------------------------------------

library("lubridate")

# 2018-09-30 combines Arkansas Eastern and Western into one, not sure why
arkansas_hack <- data.frame(STATE = "ARKANSAS", DISTRICT = "ARKANSAS",
                            DISTRICT_NS = "AR", CIRCUIT = "EIGHTH CIRCUIT",
                            CIRCUIT_NUM = "8TH")
# Guam hack
guam_hack <- data.frame(STATE = "GUAM", DISTRICT = "GUAM",
                        DISTRICT_NS = "GU", CIRCUIT = "NINTH CIRCUIT",
                        CIRCUIT_NUM = "9TH")

f2_three_final <- read_csv("0-data/uscourts/district_ns.csv") |> 
  bind_rows(arkansas_hack, guam_hack) |> 
  right_join(f2_three) |> 
  mutate(YEAR = year(DATE),
         QTR_ENDED = format(DATE, "%m/%d/%y"),
         FISCAL_YEAR = year(floor_date(DATE + 1, unit = "year")),
         ST_ABRV = state.abb[match(STATE,toupper(state.name))],
         ST_ABRV = case_when(STATE == "DISTRICT OF COLUMBIA" ~ "DC",
                             STATE == "PUERTO RICO" ~ "PR",
                             STATE == "VIRGIN ISLANDS" ~ "VI",
                             STATE == "NORTHERN MARIANA ISLANDS" ~ "NMI",
                             STATE == "GUAM" ~ "GU",
                             TRUE ~ ST_ABRV)) |> 
  select(STATE:DATE, TOTAL_FILINGS, CHAP_7, CHAP_11, CHAP_12, everything()) |> 
  arrange(DATE, CIRCUIT, STATE, DISTRICT_NS)

# # A mild QA check
# f2_three_final |>
#   group_by(DATE) |>
#   tally() |> View()

write_csv(f2_three_final, paste0(local_dir, "/f2_three.csv"))
write_rds(f2_three_final, paste0(local_dir, "/f2_three.rds"))

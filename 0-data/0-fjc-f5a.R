# Counting bankruptcy filings by county and quarter from the FJC case data
# https://www.fjc.gov/research/idb
#  bankruptcy-cases-filed-terminated-and-pending-fy-2008-present
#
# Writes 0-data/fjc/IDB/f5a_quarterly.csv: one row per quarter, court district
#  and county of the first debtor, with the filings in those three months.
#  0-uscourts-f5a.R uses it for the few dates that have no F-5A table.
#
# Run 0-fjc-data.R first. Takes about 5 minutes.

# ---- start --------------------------------------------------------------

library(lubridate)
library(tidyverse)

local_dir   <- "0-data/fjc/IDB"
data_source <- paste0(local_dir, "/raw")

# The same two text files as in 0-fjc-parse.R. Together they hold every
#  yearly snapshot once. The files are named here, not listed from the folder,
#  because the other FJC files that may be there repeat the same snapshots.
fjc_inputs <- c("cpbank08to17.zip", "cpbank18on_0.zip")

districts <- read_csv("0-data/fjc/district_cross.csv",
                      col_types = cols(.default = "c")) |>
  rename_all(toupper)

# ---- read ---------------------------------------------------------------

# A snapshot holds every case filed or closed in a fiscal year or pending at
#  its end. Keep only the cases filed in the snapshot's own year (after
#  September 30 of the year before), so that each filing is counted once. awk
#  does this, and drops the other columns, before R sees the data.
read_filings <- function(file) {
  message("Reading ", file)
  unzip_cmd <- paste("unzip -p", shQuote(file.path(data_source, file)))
  header <- names(data.table::fread(cmd = paste(unzip_cmd, "| head -n 1"),
                                    sep = "\t", quote = "", header = TRUE))
  cols <- c("SNAPSHOT", "DISTRICT", "FILEDATE", "ORGFLCHP", "NTRDBT", "D1CNTY")
  if (!all(cols %in% header)) stop(file, " does not have the expected columns")
  field <- function(x) paste0("$", match(x, header))

  # Dates are mm/dd/yyyy
  awk <- paste0(
    "awk -F'\\t' -v OFS='\\t' '",
    "{ filed = substr(", field("FILEDATE"), ", 7, 4) ",
    "substr(", field("FILEDATE"), ", 1, 2) ",
    "substr(", field("FILEDATE"), ", 4, 2); ",
    "from = (substr(", field("SNAPSHOT"), ", 7, 4) - 1) \"0930\" } ",
    "NR == 1 || filed > from { print ",
    paste(field(cols), collapse = ", "), " }'")
  data.table::fread(cmd = paste(unzip_cmd, "|", awk), sep = "\t", quote = "",
                    colClasses = "character", na.strings = "") |>
    as_tibble()
}

filings <- map(set_names(fjc_inputs), read_filings) |>
  bind_rows(.id = "file")

# Every fiscal year from 2008 on must be there, each from one file only
snapshots <- filings |>
  distinct(file, SNAPSHOT) |>
  mutate(date = mdy(SNAPSHOT)) |>
  arrange(date)
if (!identical(snapshots$date,
               seq(as.Date("2008-09-30"), max(snapshots$date), by = "year"))) {
  print(snapshots, n = Inf)
  stop("The input files do not hold each fiscal year's snapshot exactly once")
}

# ---- count --------------------------------------------------------------

# Totals are of chapters 7, 11, 12 and 13. The chapter codes need no recoding:
#  every filing here is from after October 2005 (see 0-fjc-parse.R).
all_chap <- c("7", "11", "12", "13")

f5a_qtr <- filings |>
  mutate(QTR_ENDED = ceiling_date(mdy(FILEDATE), "quarter") - 1) |>
  count(QTR_ENDED, DISTRICT, D1CNTY, ORGFLCHP, NTRDBT) |>
  left_join(districts, by = "DISTRICT") |>
  group_by(QTR_ENDED, DISTRICT_NS, D1CNTY) |>
  summarise(
    TOTAL_FILINGS = sum(n[ORGFLCHP %in% all_chap]),
    CHAP_7  = sum(n[ORGFLCHP %in% "7"]),
    CHAP_11 = sum(n[ORGFLCHP %in% "11"]),
    CHAP_12 = sum(n[ORGFLCHP %in% "12"]),
    CHAP_13 = sum(n[ORGFLCHP %in% "13"]),
    TOTAL_BUSINESS_FILINGS = sum(n[ORGFLCHP %in% all_chap & NTRDBT %in% "b"]),
    BCHAP_7  = sum(n[ORGFLCHP %in% "7"  & NTRDBT %in% "b"]),
    BCHAP_11 = sum(n[ORGFLCHP %in% "11" & NTRDBT %in% "b"]),
    BCHAP_12 = sum(n[ORGFLCHP %in% "12" & NTRDBT %in% "b"]),
    BCHAP_13 = sum(n[ORGFLCHP %in% "13" & NTRDBT %in% "b"]),
    TOTAL_NON_BUSINESS_FILINGS =
      sum(n[ORGFLCHP %in% all_chap & NTRDBT %in% "c"]),
    NBCHAP_7  = sum(n[ORGFLCHP %in% "7"  & NTRDBT %in% "c"]),
    NBCHAP_11 = sum(n[ORGFLCHP %in% "11" & NTRDBT %in% "c"]),
    NBCHAP_12 = sum(n[ORGFLCHP %in% "12" & NTRDBT %in% "c"]),
    NBCHAP_13 = sum(n[ORGFLCHP %in% "13" & NTRDBT %in% "c"]),
    .groups = "drop") |>
  arrange(QTR_ENDED, DISTRICT_NS, D1CNTY)

if (anyNA(f5a_qtr$DISTRICT_NS)) {
  stop("Filings with a district code that is not in district_cross.csv")
}

write_csv(f5a_qtr, paste0(local_dir, "/f5a_quarterly.csv"))

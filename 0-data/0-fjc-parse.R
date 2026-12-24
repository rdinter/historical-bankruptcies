# Parsing the FJC Integrated Database (IDB) bankruptcy snapshots
# https://www.fjc.gov/research/idb
#  bankruptcy-cases-filed-terminated-and-pending-fy-2008-present
# Codebook: https://www.fjc.gov/sites/default/files/idb/codebooks/
#  Bankruptcy%20IDB%20Online%20Codebook%20rev%2002282023.pdf
#
# Writes, in 0-data/fjc/IDB:
#  - raw_business_new.csv/.rds: every snapshot record of business cases
#    (NTRDBT == "b"); not committed, it is large
#  - raw_ch12s_new.csv/.rds: every snapshot record of cases with chapter 12
#    as their original, current or closing chapter
#  - ch12s_post08_new.csv/.rds: the records of cases filed under chapter 12
#    during a snapshot year (SNAPFILE == 1)
# Every column is written as text, as it appears in the FJC text files:
#  dates are "%m/%d/%Y" and missing values are empty.
#
# Needs about 4 GB of memory and takes about 4 minutes. The zip files are read
#  without unzipping them first.

# ---- start --------------------------------------------------------------

library(stringr)
library(tidyverse)
sumn <- function(x) sum(x, na.rm = T)

# Create a directory for the data
local_dir    <- "0-data/fjc/IDB"
data_source <- paste0(local_dir, "/raw")
if (!file.exists(local_dir)) dir.create(local_dir, recursive = T)
if (!file.exists(data_source)) dir.create(data_source)

# ---- inputs -------------------------------------------------------------

# Each FJC snapshot covers one fiscal year (ending 09/30) and has one record
#  for every case filed or closed during the year, or pending at its end. The
#  FJC page publishes the same snapshots in several overlapping files, as text
#  and as SAS. The two cumulative text files hold every snapshot once:
#  - cpbank08to17.zip: snapshots FY2008-FY2017
#  - cpbank18on_0.zip: snapshots FY2018 on. FJC replaces this file, under the
#    same name, when it adds a year.
fjc_inputs <- c("cpbank08to17.zip", "cpbank18on_0.zip")

districts <- read_csv("0-data/fjc/district_cross.csv",
                      col_types = cols(.default = "c")) |>
  rename_all(toupper)

# ---- chapter codes ------------------------------------------------------

# ORGFLCHP CRNTCHP CLCHPT
#
# The codebook lists, for cases filed on or after October 17, 2005:
# 7 = Chapter 7
# 9 = Chapter 9
# 11 = Chapter 11
# 13 = Chapter 13
# 12 = Chapter 12
# 15a = Chapter 15 foreign main proceeding, or in the
# alternative, foreign nonmain proceeding
# 15m = Chapter 15 foreign main proceeding
# 15n = Chapter 15 foreign nonmain proceeding
# 15x = Chapter 15 (unknown whether main or nonmain; used for
#                   cases filed 10/17/05 through 10/16/2006)
# Blank = Missing
#
# and for cases filed before October 17, 2005 (back to April 1991):
# 1 = Chapter 7
# 4 = Chapter 9
# 5 = Chapter 11
# 7 = Chapter 13
# 304 = Section 304 (these cases had earlier been coded as 8)
# 9 = Chapter 12
# Blank = Missing
# (before April 1991 also 2 = Chapter 7 broker, 3 = Chapter 7 commodity
#  broker, 6 = Chapter 11 railroad)
#
# The released files do not use the older codes. In cpbank08to17.zip the
#  cases filed before 2005-10-17 have the chapter numbers themselves
#  (7, 9, 11, 12, 13, 304; for example 1,036,680 records with ORGFLCHP 13 and
#  2,112 with 12) and never 1, 2, 3, 4, 5 or 6. So the codes are read as
#  chapter numbers for every case. Recoding the older cases would turn
#  chapter 7 into 13 and chapter 9 into 12, which is what happened when the
#  recode was applied to every case (issue #20). If codes that only the older
#  scheme uses ever appear, the parser stops (see old_codes below).
chp <- function(x) {
  case_when(x %in% c("15a", "15m", "15n", "15x") ~ "15",
            T ~ x)
}

# Codes that exist only in the pre-October 17, 2005 scheme
old_codes <- c("1", "2", "3", "4", "5", "6")

# Result D1FDSP
# A = Standard Discharge
# B = Hardship Discharge
# D = Discharge Not Applicable
# E = Discharge Denied
# F = Discharge Waived
# G = Discharge Revoked
# H = Dismissed for Failure to Pay Filing Fee
# I = Dismissed for Failure to File Information
# J = Dismissed for Abuse
# K = Dismissed for Other Reason
# L = Inter-District Transfer
# M = Intra-District Transfer
# N = Discharge Withheld for Failure to Submit Certification
# of Financial Management Course and Pay Domestic
# Support Obligation
# 0 = Discharge Withheld for Failure to Submit Certification
# of Financial Management Course
# P = Discharge Withheld for Failure to Comply with Domestic
# Support Obligation
# R = Homestead Exemption/Felony Conviction
# S = Discharge Withheld for Other Reasons
# T = Dismissed for Failure to Make Plan Payments (beginning
#                                              with CM/ECF 3.3.1, 12/22/2008)
# U = Dismissed for Failure to Pay Filing Fee and to File
# Information (beginning with CM/ECF 3.3.1, 12/22/2008)
# X = Filed in Error (beginning with CM/ECF 3.3.1,
#                     12/22/2008)
# Y = Split or Deconsolidated (beginning with CM/ECF 3.3.2,
#                              05/27/2009)
# Z = Closed in Error (beginning with CM/ECF 3.3.1,
#                      12/22/2008)

# Values for cases filed April 1991 through approximately October 17, 2006
# 1 = Discharge Granted
# 2 = Discharge Denied
# 3 = Discharge Waived/Revoked
# 4 = Discharge Not Applicable
# 5 = Petition Dismissed
# 6 = Transferred to Another District
# 7 = Intra-District Transfer
# 8 = Other Court Purpose
# 0 = No Category Checked
# Blank = Missing / Case Still Pending

# y is the closing date, an empty string while the case is open
fdsp <- function(x, y) {
  case_when(x %in% c("A","B","D","4") ~ "discharge",
            x %in% c("H","I","J","K","T","U") ~ "dismiss",
            x %in% c("L","M") ~ "transfer",
            x %in% c("N","O","P","S") ~ "withheld",
            x %in% c("E","F","G","R","X","Y","Z")~"other",
            y == "" ~ "open",
            T ~ "")
}

pre_bapcpa_fdsp <- function(x, y) {
  case_when(x %in% c("1","4") ~ "discharge",
            x %in% c("5") ~ "dismiss",
            x %in% c("6","7") ~ "transfer",
            x %in% c("2","3","8","0") ~ "other",
            y == "" ~ "open",
            T ~ "")
}

# ---- read ---------------------------------------------------------------

# Only three kinds of records are kept: business cases, cases with chapter 12
#  in any chapter field, and records with an old-scheme chapter code (kept
#  only so the check below can see them). The full files hold tens of
#  millions of records and do not fit in memory, so awk drops the rest before
#  R sees them. The files are tab separated; every column is read as text.
read_fjc_text <- function(path) {
  unzip_cmd <- paste("unzip -p", shQuote(path))
  header <- names(data.table::fread(cmd = paste(unzip_cmd, "| head -n 1"),
                                    sep = "\t", quote = "", header = TRUE))
  field <- function(x) paste0("$", match(x, header))
  chapters <- field(c("ORGFLCHP", "CRNTCHP", "CLCHPT"))
  tests <- c(paste0(field("NTRDBT"), " == \"b\""),
             outer(chapters, paste0(" == \"", c("12", old_codes), "\""),
                   paste0))
  awk <- paste0("awk -F'\\t' 'NR == 1 || ", paste(tests, collapse = " || "),
                "'")
  data.table::fread(cmd = paste(unzip_cmd, "|", awk), sep = "\t", quote = "",
                    colClasses = "character", na.strings = NULL) |>
    as_tibble()
}

raw <- map(set_names(fjc_inputs), function(file) {
  message("Reading ", file)
  read_fjc_text(file.path(data_source, file))
})

# Every input file must have the same columns, in the same order
for (file in fjc_inputs) {
  if (!identical(names(raw[[file]]), names(raw[[1]]))) {
    stop(file, " does not have the same columns as ", fjc_inputs[1])
  }
}

j5 <- bind_rows(raw, .id = "file")
rm(raw)

# ---- snapshots ----------------------------------------------------------

# Every fiscal year from 2008 on must be there, each from one file only
snapshots <- j5 |>
  count(file, SNAPSHOT) |>
  mutate(date = as.Date(SNAPSHOT, "%m/%d/%Y")) |>
  arrange(date)
print(snapshots, n = Inf)

expected <- seq(as.Date("2008-09-30"), max(snapshots$date), by = "year")
if (!identical(snapshots$date, expected)) {
  stop("The input files do not hold each fiscal year's snapshot exactly once")
}

j5 <- select(j5, -file)

# ---- chapters -----------------------------------------------------------

old <- j5 |>
  filter(ORGFLCHP %in% old_codes | CRNTCHP %in% old_codes |
           CLCHPT %in% old_codes)
if (nrow(old) > 0) {
  print(count(old, ORGFLCHP, CRNTCHP, CLCHPT))
  stop(nrow(old), " records use chapter codes from the pre-October 17, ",
       "2005 scheme. Recode them before parsing (see chapter codes above).")
}

j5 <- j5 |>
  # CASEKEY changed in 2019 to not include the BK component
  mutate(CASEKEY   = str_remove(CASEKEY, "BK"),
         org_chap  = chp(ORGFLCHP),
         crnt_chap = chp(CRNTCHP),
         cl_chap   = chp(CLCHPT),
         result  = fdsp(D1FDSP, CLOSEDT),
         result2 = fdsp(D2FDSP, CLOSEDT))

# ---- business -----------------------------------------------------------

bus <- j5 |>
  filter(NTRDBT == "b") |>
  left_join(districts, by = "DISTRICT")

write_csv(bus, paste0(local_dir, "/raw_business_new.csv"))
write_rds(bus, paste0(local_dir, "/raw_business_new.rds"))

# ---- chapter 12 ---------------------------------------------------------

banks <- j5 |>
  filter(org_chap == "12" | crnt_chap == "12" | cl_chap == "12") |>
  left_join(districts, by = "DISTRICT")

# The tidy step keeps each case's latest snapshot, so a case may appear only
#  once in each snapshot
dups <- count(banks, CASEKEY, SNAPSHOT) |> filter(n > 1)
if (nrow(dups) > 0) {
  print(dups)
  stop(nrow(dups), " chapter 12 case(s) appear more than once in a snapshot")
}

write_csv(banks, paste0(local_dir, "/raw_ch12s_new.csv"))
write_rds(banks, paste0(local_dir, "/raw_ch12s_new.rds"))

banks <- filter(banks, SNAPFILE == "1", org_chap == "12")

write_csv(banks, paste0(local_dir, "/ch12s_post08_new.csv"))
write_rds(banks, paste0(local_dir, "/ch12s_post08_new.rds"))

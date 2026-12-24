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
# Needs about 6 GB of memory and 4 GB of temporary space (tempdir()) for the
#  unzipped SAS file, and takes about 20 minutes.

# ---- start --------------------------------------------------------------

library(haven)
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
#  FJC page publishes the same snapshots in several overlapping files: yearly
#  files, cumulative files (FY2008-2017 and FY2018 on) and 5 and 10 year
#  files. Two files together hold every snapshot:
#  - cpbank08to17.zip: text, snapshots FY2008-FY2017 (posted May 2024)
#  - cpbank17to26.zip: SAS, the 10 year file, snapshots FY2017-FY2026
#    (posted November 2026, the most recent full release)
# FY2017 is in both. Each snapshot is taken only from the newest file that has
#  it (the later row of this table), so no snapshot is read twice. When FJC
#  publishes a newer 10 year file, add it at the bottom and keep
#  cpbank08to17.zip for the years it no longer covers.
fjc_inputs <- tribble(
  ~file,              ~format,
  "cpbank08to17.zip", "text",
  "cpbank17to26.zip", "sas"
)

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

fdsp <- function(x, y) {
  case_when(x %in% c("A","B","D","4") ~ "discharge",
            x %in% c("H","I","J","K","T","U") ~ "dismiss",
            x %in% c("L","M") ~ "transfer",
            x %in% c("N","O","P","S") ~ "withheld",
            x %in% c("E","F","G","R","X","Y","Z")~"other",
            is.na(y) ~ "open",
            T ~ "")
}

pre_bapcpa_fdsp <- function(x, y) {
  case_when(x %in% c("1","4") ~ "discharge",
            x %in% c("5") ~ "dismiss",
            x %in% c("6","7") ~ "transfer",
            x %in% c("2","3","8","0") ~ "other",
            is.na(y) ~ "open",
            T ~ "")
}

# ---- read ---------------------------------------------------------------

# Only three kinds of records are kept: business cases, cases with chapter 12
#  in any chapter field, and records with an old-scheme chapter code (kept
#  only so the check below can see them). The full files hold tens of
#  millions of records and do not fit in memory.
keep_rows <- function(ntrdbt, chapters) {
  ntrdbt == "b" |
    Reduce(`|`, lapply(chapters, function(x) x %in% c("12", old_codes)))
}

# The FJC text files: tab separated, every column read as text. awk drops the
#  unwanted records (the same test as keep_rows()) before R sees them.
read_fjc_text <- function(path) {
  unzip_cmd <- paste("unzip -p", shQuote(path))
  header <- names(data.table::fread(cmd = unzip_cmd, sep = "\t", quote = "",
                                    nrows = 0))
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

# Write a SAS column as the text files show it: dates as "%m/%d/%Y", numbers
#  without trailing zeros or exponents, missing values empty.
sas_as_text <- function(x) {
  out <- if (inherits(x, "Date")) {
    format(x, "%m/%d/%Y")
  } else if (is.numeric(x)) {
    format(x, scientific = FALSE, digits = 15, trim = TRUE,
           drop0trailing = TRUE)
  } else {
    as.character(x)
  }
  out[is.na(x)] <- ""
  out
}

# The FJC SAS files, read in chunks of rows so that only the wanted records
#  are held in memory.
read_fjc_sas <- function(path, chunk = 2e6) {
  tmp <- tempfile()
  dir.create(tmp)
  on.exit(unlink(tmp, recursive = TRUE), add = TRUE)
  # The system unzip, as for the text files: R's internal one extracted
  #  nothing from cpbank17to26.zip (4 GB unzipped), without an error
  unzip(path, exdir = tmp, unzip = "unzip")
  sas <- dir(tmp, pattern = "\\.sas7bdat$", full.names = TRUE)
  stopifnot(length(sas) == 1)

  out <- list()
  skip <- 0
  repeat {
    x <- read_sas(sas, skip = skip, n_max = chunk)
    if (nrow(x) == 0) break
    x <- x[keep_rows(x$NTRDBT, list(x$ORGFLCHP, x$CRNTCHP, x$CLCHPT)), ]
    out[[length(out) + 1]] <- mutate(x, across(everything(), sas_as_text))
    skip <- skip + chunk
    message("  ", basename(path), ": ", format(skip, big.mark = ","),
            " records read")
  }
  bind_rows(out)
}

raw <- fjc_inputs |>
  mutate(rank = row_number(),
         data = map2(file, format, function(file, format) {
           path <- file.path(data_source, file)
           message("Reading ", path)
           if (format == "text") read_fjc_text(path) else read_fjc_sas(path)
         }))

# Every input file must have the same columns, in the same order
for (i in seq_len(nrow(raw))) {
  if (!identical(names(raw$data[[i]]), names(raw$data[[1]]))) {
    stop(raw$file[i], " does not have the same columns as ", raw$file[1])
  }
}

j5 <- raw |>
  select(file, rank, data) |>
  unnest(data)
rm(raw)

# ---- overlapping snapshots ----------------------------------------------

# Each snapshot is taken from the newest file that has it. A snapshot that two
#  files share should hold the same records; report how far they agree.
snap_source <- j5 |>
  distinct(SNAPSHOT, rank) |>
  group_by(SNAPSHOT) |>
  summarise(n_files = n(), keep = max(rank), .groups = "drop")

for (s in filter(snap_source, n_files > 1)$SNAPSHOT) {
  both   <- filter(j5, SNAPSHOT == s)
  newest <- filter(both, rank == max(rank)) |> select(-file, -rank)
  older  <- filter(both, rank != max(rank)) |> select(-file, -rank)
  message("Snapshot ", s, " is in more than one file: ",
          format(nrow(newest), big.mark = ","), " records kept from the ",
          "newest, ", format(nrow(older), big.mark = ","), " in older files, ",
          format(nrow(dplyr::intersect(newest, older)), big.mark = ","),
          " identical in both. The older copies are dropped.")
}

j5 <- j5 |>
  semi_join(snap_source, by = c("SNAPSHOT", "rank" = "keep")) |>
  select(-file, -rank)

message("Snapshots read: ",
        paste(sort(unique(as.Date(j5$SNAPSHOT, "%m/%d/%Y"))), collapse = ", "))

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

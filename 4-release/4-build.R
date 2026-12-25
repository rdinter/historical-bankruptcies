# Put the files of a data release together in 4-release/files
#
# Run from the repository root, after the validation scripts:
#   Rscript 4-release/4-build.R [revision]
#
# The version comes from the data: "data-2026-q3" for data through 2026-09-30.
#  Give a revision ("r2") to release corrected data for the same quarter.

suppressPackageStartupMessages(library(tidyverse))

source("R/read-parsed.R")

tidy_dir <- "1-tidy/bankruptcy"
out_dir  <- "4-release/files"

unlink(out_dir, recursive = TRUE)
dir.create(out_dir, recursive = TRUE)

# ---- version ------------------------------------------------------------

last_date <- max(read_csv(file.path(tidy_dir, "national_quarterly_all.csv"),
                          show_col_types = FALSE)$DATE)
version   <- paste0("data-", year(last_date), "-q", quarter(last_date))
revision  <- commandArgs(trailingOnly = TRUE)
if (length(revision) && nzchar(revision[1])) {
  if (!grepl("^r[0-9]+$", revision[1])) stop("a revision looks like \"r2\"")
  version <- paste0(version, "-", revision[1])
}

# ---- files --------------------------------------------------------------

files <- dir(tidy_dir, pattern = "\\.csv$")
county_files <- c("county_annual.csv", "county_12months.csv")
stopifnot(county_files %in% files)

copied <- file.copy(
  c(file.path(tidy_dir, setdiff(files, county_files)),
    "1-tidy/DATA_DICTIONARY.md", "CHANGELOG.md"), out_dir)
stopifnot(copied)

# The county data for 1990 to 2003 (except 1998) were shared by Ernie Goss.
#  They stay out of releases until republishing them is cleared.
goss_dates <- read_csv("0-data/uscourts/archived/f5a/f5a_goss.csv",
                       show_col_types = FALSE)$YEAR |>
  unique() |>
  paste0("-12-31") |>
  as.Date() |>
  setdiff(read_parsed("0-data/uscourts/f5a/f5a.csv")$DATE) |>
  as.Date()
if (length(goss_dates) != 13) {
  stop("expected 13 years of Goss data, found ", length(goss_dates))
}

for (f in county_files) {
  # As text, so that the rows that stay are not changed in any way
  county <- read_csv(file.path(tidy_dir, f),
                     col_types = cols(.default = "c"), na = character())
  kept <- county |>
    filter(!DATE %in% as.character(goss_dates)) |>
    # Counties that are only in the Goss data have no values left
    group_by(FIPS) |>
    filter(any(TOTAL_FILINGS != "NA")) |>
    ungroup()
  stopifnot(nrow(kept) > 0, all(as.character(goss_dates) %in% county$DATE))
  write_csv(kept, file.path(out_dir, f))
  message(f, ": ", nrow(county), " rows, ", nrow(kept), " released")
}

# ---- readme -------------------------------------------------------------

writeLines(c(
  "# U.S. bankruptcy filings, with a focus on chapter 12",
  "",
  paste0("Version ", version, ": U.S. Courts data through ", last_date, "."),
  "",
  "Source: https://github.com/rdinter/historical-bankruptcies",
  "",
  "- `DATA_DICTIONARY.md` describes every file and column.",
  "- `CHANGELOG.md` lists corrections.",
  "",
  "**Left out of this release:** the county data for 1990 to 1997 and 1999 to",
  "2003. `DATA_DICTIONARY.md` describes them, but `county_annual.csv` and",
  "`county_12months.csv` here have only 1998 and 2004 onward.",
  "",
  "License: Creative Commons Attribution 4.0 International (CC BY 4.0),",
  "https://creativecommons.org/licenses/by/4.0/"),
  file.path(out_dir, "README.md"))

writeLines(version, "4-release/version.txt")
message(version, ": ", length(dir(out_dir)), " files, ",
        round(sum(file.size(dir(out_dir, full.names = TRUE))) / 1e6), " MB")

# Validation checks for the FJC case-level chapter 12 files
#
# Run after 1-tidy/1-bankruptcy-fjc.R and before committing new data:
#   Rscript 1-tidy/1-validate-fjc.R
# To check files in another folder (for example an older copy), pass it:
#   Rscript 1-tidy/1-validate-fjc.R path/to/folder
#
# Stops with an error listing every failed check. Each check exists because
#  that kind of error has shipped before (issue #17):
#  - debt_limit was 1,500,000 for every case because it was assigned by
#    comparing "%m/%d/%Y" text with "YYYY-MM-DD" text
#  - closed was TRUE for every case because it tested the whole file instead
#    of each case

# ---- start --------------------------------------------------------------

suppressPackageStartupMessages({
  library(tidyverse)
})

source("R/fjc.R")

args <- commandArgs(trailingOnly = TRUE)
tidy_dir <- if (length(args) > 0) args[1] else "1-tidy/bankruptcy"
files <- c("ch12_bankruptcy.csv", "ch12_bankruptcy_f2008.csv")

failures <- character()
n_checks <- 0

# A check passes when `bad` has no rows. On failure the first few offending
#  rows are printed so the problem can be found quickly.
check_none <- function(bad, message) {
  n_checks <<- n_checks + 1
  if (nrow(bad) == 0) return(invisible(TRUE))
  cat("\nFAIL: ", message, " (", nrow(bad), " rows)\n", sep = "")
  print(head(bad, 10))
  failures <<- c(failures, message)
  invisible(FALSE)
}

limits <- read_ch12_limits()

# Close date of each case in its latest snapshot, from the parser's output
#  that the tidy step reads
raw_close <- read_fjc_raw("0-data/fjc/IDB/raw_ch12s_new.csv") |>
  mutate(SNAPSHOT = as.Date(SNAPSHOT, format = "%m/%d/%Y"),
         CLOSEDT = as.Date(CLOSEDT, format = "%m/%d/%Y")) |>
  group_by(CASEKEY) |>
  filter(SNAPSHOT == max(SNAPSHOT)) |>
  ungroup() |>
  select(CASEKEY, CLOSEDT)

# ---- checks -------------------------------------------------------------

for (file in files) {
  cases <- read_csv(file.path(tidy_dir, file),
                    col_types = cols(CASEKEY = col_character(),
                                     start = col_date(),
                                     close = col_date(),
                                     debt_limit = col_double(),
                                     closed = col_logical(),
                                     .default = col_guess()),
                    guess_max = 1e6, progress = FALSE)

  # debt_limit: the family-farmer limit in force on the date the case was
  #  first filed (start)
  limit_check <- cases |>
    mutate(expected = ch12_debt_limit(start, limits))

  check_none(limit_check |>
               filter(!coalesce(debt_limit == expected,
                                is.na(debt_limit) & is.na(expected))) |>
               select(CASEKEY, start, debt_limit, expected),
             paste0(file, ": debt_limit is not the limit in force at start"))

  check_none(tibble(n_values = n_distinct(na.omit(cases$debt_limit))) |>
               filter(n_values < 2),
             paste0(file, ": debt_limit has fewer than two distinct values"))

  # Chapter 12 began on the first effective date; only cases that started
  #  earlier (converted from other chapters) may lack a limit
  check_none(cases |>
               filter(is.na(debt_limit),
                      is.na(start) | start >= min(limits$date)) |>
               select(CASEKEY, start, debt_limit),
             paste0(file, ": debt_limit is missing for a case filed under ",
                    "chapter 12"))

  # closed: TRUE exactly when the case has a close date
  closed_check <- left_join(cases, raw_close, by = "CASEKEY")

  check_none(closed_check |>
               filter(is.na(closed) | closed != !is.na(CLOSEDT)) |>
               select(CASEKEY, closed, CLOSEDT, close),
             paste0(file, ": closed is not TRUE exactly when CLOSEDT is ",
                    "present"))

  check_none(closed_check |>
               filter(closed, !coalesce(close == CLOSEDT, FALSE)) |>
               select(CASEKEY, closed, CLOSEDT, close),
             paste0(file, ": close is not CLOSEDT for a closed case"))

  pre_ch12 <- sum(cases$start < min(limits$date), na.rm = TRUE)
  if (pre_ch12 > 0) {
    cat(file, ": ", pre_ch12, " case(s) started before ",
        format(min(limits$date)), " and have no debt_limit\n", sep = "")
  }
}

# ---- result -------------------------------------------------------------

if (length(failures) > 0) {
  stop(length(failures), " of ", n_checks, " FJC checks failed:\n- ",
       paste(failures, collapse = "\n- "), call. = FALSE)
}

cat("All", n_checks, "FJC checks passed.\n")

# Shared steps for the U.S. Courts table parsers (0-data/0-uscourts-f2-one.R,
#  0-data/0-uscourts-f2-three.R, 0-data/0-uscourts-f5a.R).
#
# The spreadsheets have title and header rows above the data and footnotes
#  below it. The data block is found by its row labels: it starts at the
#  first row whose label contains "TOTAL" (the national total) and ends at
#  Georgia Southern ("GAS"), the last district in the tables' order.
#
# Every step checks what it relies on and stops with a message naming the
#  file (and sheet) when a table does not have the expected shape, so a new
#  layout cannot silently produce wrong numbers:
#  - file names must end in _YYYY_MM_DD.<ext> with a month-end date
#    (file_date());
#  - the header text above the data must match the column names assigned to
#    each position (fit_columns()), and decides which layout a sheet has
#    (sheet_layout());
#  - the title's "period ending" month must match the file (check_period());
#  - the TOTAL row and, after it, a GAS row must be found (district tables
#    end at the first GAS row, the county table at the end of the first
#    GAS block);
#  - the row labels must be exactly the expected districts, circuits and
#    the national total (check_districts());
#  - every count must be a number, "-" or blank (check_counts()).

# ---- column names -------------------------------------------------------

# District tables (f2_one, f2_three) up to 2018-06-30
f2_names <- c("DISTRICT_NS", "TOTAL_FILINGS", "CHAP_7", "CHAP_11", "CHAP_12",
              "CHAP_13", "TOTAL_BUSINESS_FILINGS", "BCHAP_7", "BCHAP_11",
              "BCHAP_12", "BCHAP_13", "TOTAL_NON_BUSINESS_FILINGS",
              "NBCHAP_7", "NBCHAP_11", "NBCHAP_13")

# From 2018-09-30 chapters 9, 12 and 15 are grouped as "other" on the main
#  sheet ...
f2_names_2018 <- c("DISTRICT_NS", "TOTAL_FILINGS", "CHAP_7", "CHAP_11",
                   "CHAP_13", "TOTAL_OTHER", "TOTAL_BUSINESS_FILINGS",
                   "BCHAP_7", "BCHAP_11", "BCHAP_13", "TOTAL_BCHAP_OTHER",
                   "TOTAL_NON_BUSINESS_FILINGS", "NBCHAP_7", "NBCHAP_11",
                   "NBCHAP_13")

# ... and broken out on a separate sheet
f2_names_other <- c("DISTRICT_NS", "TOTAL_FILINGS", "CHAP_9", "CHAP_12",
                    "CHAP_15", "OTHERS")

# What the header text of each column must look like, after upper-casing and
#  removing everything but letters and digits (so "Total\nChapter\n7" is
#  "TOTALCHAPTER7"). The header text of a column is all its cells above the
#  "TOTAL" row. Chapter columns (CHAP_7, BCHAP_11, ...) must end in
#  "CHAP<n>" or "CHAPTER<n>"; the business and nonbusiness groups are
#  located by their total columns, whose header carries the group label.
header_patterns <- c(
  DISTRICT_NS = "DISTRICT",
  COUNTY = "COUNTY",
  FIPS = "CODE",
  TOTAL_FILINGS = "^(TOTALFILINGS|TOTALALLCHAPTERS|ALLFILINGSTOTAL)$",
  TOTAL_BUSINESS_FILINGS = "(^|[^N])BUSINESS",
  TOTAL_NON_BUSINESS_FILINGS = "NONBUSINESS",
  TOTAL_OTHER = "^TOTALOTHERCHAPTERS$",
  TOTAL_BCHAP_OTHER = "^OTHERCHAPTERS$",
  OTHERS = "^ALLOTHERCHAPTERS$"
)

header_pattern <- function(col_name) {
  chap <- regmatches(col_name, regexec("^N?B?CHAP_([0-9]+)$", col_name))[[1]]
  if (length(chap)) return(paste0("CHAP(TER)?", chap[2], "$"))
  if (!col_name %in% names(header_patterns)) {
    stop("no header pattern for column ", col_name, call. = FALSE)
  }
  header_patterns[[col_name]]
}

# Circuit rows and the national total, dropped by the parsers after the
#  district checks
circuits <- c("10TH", "11TH", "1ST", "2ND", "3RD", "4TH",
              "5TH", "6TH", "7TH", "8TH", "9TH", "TOTAL")

# ---- errors -------------------------------------------------------------

# Stop with a message that starts with the file (and sheet) name.
parse_fail <- function(file, sheet = NULL, ...) {
  where <- basename(file)
  if (!is.null(sheet)) where <- paste0(where, ", sheet ", sheet)
  stop(where, ": ", ..., call. = FALSE)
}

# ---- file names and dates -----------------------------------------------

# The period-end date in a file name such as f2_one_2018_09_30.xlsx (with
#  prefix "f2_one"). Stops if the name does not have that form or the date
#  is not the last day of a month.
file_date <- function(x, prefix, sep = "_") {
  pattern <- paste0("^", prefix, sep, "([0-9]{4})", sep, "([0-9]{2})", sep,
                    "([0-9]{2})\\.[A-Za-z]+$")
  parts <- regmatches(basename(x), regexec(pattern, basename(x)))[[1]]
  if (!length(parts)) {
    parse_fail(x, NULL, "unexpected file name, expected ", prefix, sep,
               "YYYY", sep, "MM", sep, "DD.<ext>")
  }
  d <- as.Date(paste(parts[2], parts[3], parts[4], sep = "-"), "%Y-%m-%d")
  if (is.na(d) || format(d + 1, "%d") != "01") {
    parse_fail(x, NULL, "the date in the file name is not a month end")
  }
  d
}

# Stop unless the title above the table says the period ends in the month
#  and year of `expected` (e.g. "... Period Ending July 31, 2018").
check_period <- function(df, file, sheet, expected) {
  begin <- table_start(df[[1]], file, sheet)
  title <- toupper(paste(stats::na.omit(df[[1]][seq_len(begin - 1)]),
                         collapse = " "))
  m <- regmatches(title, regexec(
    "END(ING|ED)\\s+([A-Z]{3})[A-Z]*\\.?\\s+[0-9]{1,2}\\s*,?\\s*([0-9]{4})",
    title))[[1]]
  if (!length(m)) {
    parse_fail(file, sheet, "no \"period ending <date>\" found in the title")
  }
  found <- paste(m[3], m[4])
  want <- toupper(paste(month.abb[as.integer(format(expected, "%m"))],
                        format(expected, "%Y")))
  if (found != want) {
    parse_fail(file, sheet, "the title says the period ends in ", found,
               " but ", want, " was expected")
  }
  invisible(TRUE)
}

# ---- table shape --------------------------------------------------------

# Remove punctuation and spaces from row labels and upper-case them.
clean_label <- function(x) {
  x <- gsub("[[:punct:]]", "", x)
  x <- gsub(" ", "", x)
  toupper(x)
}

# The first row whose label contains "TOTAL" (the national total).
table_start <- function(labels, file, sheet = NULL) {
  begin <- grep("TOTAL", clean_label(labels))
  if (!length(begin)) parse_fail(file, sheet, "no \"TOTAL\" row found")
  begin[1]
}

# The header text of each column: its cells above the "TOTAL" row, pasted
#  together, upper-cased, with everything but letters and digits removed.
header_text <- function(df, begin) {
  vapply(df[seq_len(begin - 1), , drop = FALSE], function(v) {
    gsub("[^A-Z0-9]", "", toupper(paste(stats::na.omit(v), collapse = " ")))
  }, character(1), USE.NAMES = FALSE)
}

# Check that `df` has the columns `col_names` in that order, by header text,
#  and return it with exactly those columns. Extra columns after the
#  expected ones are dropped only if they are a "Sort Order" column or hold
#  a single stray cell (as in a few files); any other difference stops.
fit_columns <- function(df, col_names, file, sheet = NULL) {
  n <- length(col_names)
  begin <- table_start(df[[1]], file, sheet)
  headers <- header_text(df, begin)

  if (ncol(df) < n) {
    parse_fail(file, sheet, "expected ", n, " columns (",
               paste(col_names, collapse = ", "), ") but found ", ncol(df))
  }

  problems <- character(0)
  if (ncol(df) > n) {
    extra <- (n + 1):ncol(df)
    stray <- vapply(extra, function(j) {
      headers[j] == "SORTORDER" || sum(!is.na(df[[j]])) <= 1
    }, logical(1))
    if (!all(stray)) {
      problems <- paste0("expected ", n, " columns but found ", ncol(df),
                         ", with unexpected column(s) ",
                         paste0(extra[!stray], " (\"", headers[extra[!stray]],
                                "\")", collapse = ", "))
    }
  }

  ok <- vapply(seq_len(n), function(j) {
    grepl(header_pattern(col_names[j]), headers[j])
  }, logical(1))
  if (!all(ok)) {
    bad <- which(!ok)
    problems <- c(problems,
                  paste0("column ", utils::head(bad, 3), " should be ",
                         col_names[utils::head(bad, 3)], " but its header is \"",
                         headers[utils::head(bad, 3)], "\""),
                  if (length(bad) > 3) {
                    paste0("and ", length(bad) - 3, " more column(s)")
                  })
  }
  if (length(problems)) {
    parse_fail(file, sheet, "the columns do not match the expected layout: ",
               paste(problems, collapse = "; "))
  }
  df[, seq_len(n)]
}

# Which layout a district or county sheet has, from its header text:
#  "other" for the chapter 9/12/15 sheet, "2018" for a main sheet with
#  "other chapters" columns (from 2018-09-30), "old" otherwise.
sheet_layout <- function(df, file, sheet = NULL) {
  headers <- header_text(df, table_start(df[[1]], file, sheet))
  if (any(grepl("CHAP(TER)?9$", headers))) return("other")
  if (any(grepl("OTHERCHAPTERS$", headers))) return("2018")
  "old"
}

# ---- districts ----------------------------------------------------------

district_ns <- utils::read.csv("0-data/uscourts/district_ns.csv")$DISTRICT_NS

# Stop unless `labels` are exactly the districts expected on `date`, plus
#  circuit rows and the national total. Arkansas Eastern and Western (ARE,
#  ARW) are reported as one district (AR) from 2018-09-30, and Guam is
#  labelled either "GUAM" or "GU". "DC" is both a circuit and a district, so
#  it may appear twice.
#  `required = FALSE` only checks for unknown and repeated labels.
check_districts <- function(labels, date, file, sheet = NULL,
                            required = TRUE) {
  expected <- setdiff(district_ns, c("ARE", "ARW", "GUAM"))
  expected <- c(expected,
                if (date < as.Date("2018-09-30")) c("ARE", "ARW") else "AR")
  known <- c(expected, "GUAM", "GU", circuits)

  unknown <- setdiff(labels, known)
  if (length(unknown)) {
    parse_fail(file, sheet, "unexpected row label(s) between TOTAL and GAS: ",
               paste(unknown, collapse = ", "))
  }
  counts <- table(labels)
  dups <- names(counts)[counts > ifelse(names(counts) == "DC", 2, 1)]
  if (length(dups)) {
    parse_fail(file, sheet, "repeated row label(s): ",
               paste(dups, collapse = ", "))
  }
  if (required) {
    guam <- sum(c("GUAM", "GU") %in% labels)
    missing <- c(setdiff(expected, labels), if (guam == 0) "GUAM/GU")
    if (length(missing)) {
      parse_fail(file, sheet, "missing district(s): ",
                 paste(missing, collapse = ", "))
    }
    if (guam > 1) parse_fail(file, sheet, "both GUAM and GU rows found")
  }
  invisible(TRUE)
}

# ---- counts -------------------------------------------------------------

# Stop unless every value in the columns `cols` of `df` is a count: a
#  whole number (commas allowed), "-" (none) or blank. The parsers turn
#  these into numbers afterwards; this makes sure a value that cannot be
#  read is an error instead of silently becoming NA (and then 0).
check_counts <- function(df, cols, file, sheet = NULL,
                         label = "DISTRICT_NS") {
  bad <- lapply(cols, function(j) {
    v <- df[[j]]
    if (is.numeric(v)) return(NULL)
    v <- trimws(as.character(v))
    i <- which(!(is.na(v) | v %in% c("", "-") |
                   grepl("^[0-9]{1,3}(,?[0-9]{3})*$", v)))
    if (!length(i)) return(NULL)
    paste0(df[[label]][i], "/", j, " = \"", v[i], "\"")
  })
  bad <- unlist(bad)
  if (length(bad)) {
    parse_fail(file, sheet, length(bad), " value(s) are not counts ",
               "(row/column = value): ",
               paste(utils::head(bad, 10), collapse = "; "))
  }
  invisible(TRUE)
}

# ---- district tables ----------------------------------------------------

# District tables: name the columns, clean DISTRICT_NS and keep the rows from
#  the first "TOTAL" row to the "GAS" row, dropping rows with no label.
#  Checks the row labels (check_districts()) and the counts.
#  `df` must already have the columns `col_names` (see fit_columns()).
district_rows <- function(df, col_names, file, sheet, date) {
  names(df) <- col_names
  df$DISTRICT_NS <- clean_label(df$DISTRICT_NS)

  begin <- table_start(df$DISTRICT_NS, file, sheet)
  # The first "GAS" row after "TOTAL" (footnotes below the table can list
  #  districts again)
  done <- which(df$DISTRICT_NS %in% "GAS" & seq_len(nrow(df)) > begin)[1]
  if (is.na(done)) {
    parse_fail(file, sheet, "no \"GAS\" (Georgia Southern) row found ",
               "after the \"TOTAL\" row")
  }

  results <- as.data.frame(df[begin:done, ])
  results <- dplyr::filter(results, !is.na(DISTRICT_NS))

  check_districts(results$DISTRICT_NS, date, file, sheet)
  check_counts(results, col_names[-1], file, sheet)
  results
}

# ---- county table (f5a) -------------------------------------------------

# County table: clean COUNTY, keep the rows from the first "TOTAL" row
#  to the end, turn blanks into NA and label each county row with its
#  district (rows with no FIPS code are district headings).
county_rows <- function(df, file, sheet = NULL) {
  df$COUNTY <- clean_label(df$COUNTY)

  begin <- table_start(df$COUNTY, file, sheet)

  results <- as.data.frame(df[begin:nrow(df), ])
  results[results == " "] <- ""
  results[results == ""] <- NA
  results$DISTRICT_NS <- ifelse(is.na(results$FIPS), results$COUNTY, NA)
  tidyr::fill(results, DISTRICT_NS)
}

# County table: drop the rows after the last county of Georgia Southern
#  ("GAS"), the last district: the first "GAS" heading and the rows up to
#  the next heading (footnotes). Then check the district headings.
through_gas <- function(results, file, sheet, date) {
  heading <- is.na(results$FIPS) & !is.na(results$COUNTY)
  gas <- which(heading & results$COUNTY == "GAS")[1]
  if (is.na(gas)) {
    parse_fail(file, sheet, "no \"GAS\" (Georgia Southern) heading found")
  }
  after <- which(heading & seq_len(nrow(results)) > gas)[1]
  done <- if (is.na(after)) nrow(results) else after - 1
  results <- results[seq(1, done), ]

  # Districts with no filings have no heading in some years, so only
  #  unknown and repeated headings stop here.
  check_districts(results$COUNTY[heading[seq(1, done)]], date, file, sheet,
                  required = FALSE)
  results
}

# County table: keep county rows (those with a FIPS code), turn the counts
#  TOTAL_FILINGS through `last` into integers and treat missing counts as 0.
county_counts <- function(results, last, file, sheet = NULL) {
  results <- dplyr::filter(results, !is.na(FIPS))
  cols <- names(dplyr::select(results, TOTAL_FILINGS:{{ last }}))
  check_counts(results, cols, file, sheet, label = "COUNTY")
  results <- results |>
    dplyr::mutate(dplyr::across(TOTAL_FILINGS:{{ last }},
                                ~ as.integer(gsub(",", "", .x))))
  results[is.na(results)] <- 0
  results
}

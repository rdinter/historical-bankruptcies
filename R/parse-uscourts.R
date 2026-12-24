# Shared steps for the U.S. Courts table parsers (0-data/0-uscourts-f2-one.R,
#  0-data/0-uscourts-f2-three.R, 0-data/0-uscourts-f5a.R).
#
# The spreadsheets have title and header rows above the data and footnotes
#  below it. The data block is found by its row labels: it starts at the
#  first row whose label contains "TOTAL" (the national total) and ends at
#  Georgia Southern ("GAS"), the last district in the tables' order.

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

# ---- helpers ------------------------------------------------------------

# Remove punctuation and spaces from row labels, optionally upper-casing them.
#  (Not every caller upper-cases; kept as it was so the output is unchanged.)
clean_label <- function(x, upper = FALSE) {
  x <- gsub("[[:punct:]]", "", x)
  x <- gsub(" ", "", x)
  if (upper) x <- toupper(x)
  x
}

# Keep the first `n` columns when a sheet has a different number. read_excel
#  sometimes picks up extra (or loses) columns.
keep_cols <- function(df, n = 15) {
  if (ncol(df) != n) df <- df[, 1:n]
  df
}

# District tables: name the columns, clean DISTRICT_NS and keep the rows from
#  the first "TOTAL" row to the first "GAS" row, dropping rows with no label.
district_rows <- function(df, col_names, upper = FALSE) {
  names(df) <- col_names
  df$DISTRICT_NS <- clean_label(df$DISTRICT_NS, upper)

  begin <- grep("TOTAL", df$DISTRICT_NS)
  # in case of another "TOTAL" instance
  if (length(begin) > 1) begin <- begin[1]

  done <- grep("GAS", df$DISTRICT_NS)
  # in case of another "GAS" instance
  if (length(done) > 1) done <- done[1]

  results <- as.data.frame(df[begin:done, ])
  dplyr::filter(results, !is.na(DISTRICT_NS))
}

# County table (f5a): clean COUNTY, keep the rows from the first "TOTAL" row
#  to the end, turn blanks into NA and label each county row with its
#  district (rows with no FIPS code are district headings).
county_rows <- function(df, upper = FALSE) {
  df$COUNTY <- clean_label(df$COUNTY, upper)

  begin <- grep("TOTAL", toupper(df$COUNTY))
  # in case of another "TOTAL" instance
  if (length(begin) > 1) begin <- begin[1]

  results <- as.data.frame(df[begin:nrow(df), ])
  results[results == " "] <- ""
  results[results == ""] <- NA
  results$DISTRICT_NS <- ifelse(is.na(results$FIPS), results$COUNTY, NA)
  tidyr::fill(results, DISTRICT_NS)
}

# County table: drop the rows after the last Georgia Southern ("GAS") row.
through_gas <- function(results) {
  done <- grep("GAS", toupper(results$DISTRICT_NS))
  results[seq(1, max(done)), ]
}

# County table: keep county rows (those with a FIPS code), turn the counts
#  TOTAL_FILINGS through `last` into integers and treat missing counts as 0.
county_counts <- function(results, last) {
  results <- results |>
    dplyr::filter(!is.na(FIPS)) |>
    dplyr::mutate(dplyr::across(TOTAL_FILINGS:{{ last }},
                                ~ as.integer(gsub(",", "", .x))))
  results[is.na(results)] <- 0
  results
}

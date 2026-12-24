# Update the U.S. Courts data when a new quarter is published
#
# .github/workflows/update.yml runs this every week. By hand, from the
#  repository root:
#
#   Rscript update-uscourts.R check   is there a new quarter?
#   Rscript update-uscourts.R update  download, parse, tidy, validate, and
#                                     update the README, dictionary and changelog
#   Rscript update-uscourts.R test    rebuild the current data from the raw
#                                     files and stop if anything differs
#
# "update" and "test" need the packages and Java listed in README.md. They
#  leave their changes in the working folder and commit nothing. "update" also
#  writes update-summary.md, the text of the pull request.
#
# The FJC case files are not updated here (see 0-data/0-fjc-data.R).

source("R/download.R")
source("R/fetch-table.R")

mode <- commandArgs(trailingOnly = TRUE)
if (!identical(length(mode), 1L) || !mode %in% c("check", "update", "test")) {
  stop("say what to do: check, update or test")
}

national_file <- "1-tidy/bankruptcy/national_quarterly_all.csv"
read_national <- function() {
  read.csv(national_file) |> transform(DATE = as.Date(DATE))
}

last_date <- max(read_national()$DATE)
# The day before the first day of the fourth month from now
next_date <- seq(last_date + 1, by = "3 months", length.out = 2)[2] - 1

# Table on the website, file prefix, first year
tables <- list(
  list("bankruptcy-filings/f-2-one-month", "f2_one", 2013),
  list("bankruptcy-filings/f-2-three-months", "f2_three", 2001),
  list("bankruptcy-filings/f-5a", "f5a", 2013))

# ---- check --------------------------------------------------------------

if (mode != "test") {
  published <- vapply(tables, function(x) {
    !is.null(fetch_page(paste0(
      "https://www.uscourts.gov/data-news/data-tables/",
      format(next_date, "%Y/%m/%d"), "/", x[[1]])))
  }, logical(1))
  names(published) <- vapply(tables, `[[`, "", 2)
  message("The data end at ", last_date, ". Published for ", next_date, ": ",
          if (any(published)) {
            paste(names(published)[published], collapse = ", ")
          } else {
            "nothing yet"
          })
  # Wait until all three tables are there
  output <- Sys.getenv("GITHUB_OUTPUT")
  if (nzchar(output)) {
    cat("new=", tolower(all(published)), "\ndate=", format(next_date), "\n",
        sep = "", file = output, append = TRUE)
  }
  if (mode == "check") quit(save = "no")
  if (!all(published)) stop("not all tables for ", next_date, " are published")
}

# ---- rebuild ------------------------------------------------------------

for (x in tables) {
  message("Downloading ", x[[2]])
  fetch_table(x[[1]], quarter_ends(x[[3]]), x[[2]],
              paste0("0-data/uscourts/", x[[2]]))
}

for (script in c("0-data/0-uscourts-f2-one.R", "0-data/0-uscourts-f2-three.R",
                 "0-data/0-uscourts-f5a.R", "1-tidy/1-bankruptcy-uscourts.R",
                 "1-tidy/1-validate.R")) {
  message("Running ", script)
  if (system2(file.path(R.home("bin"), "Rscript"), script) != 0) {
    stop(script, " failed")
  }
}

# ---- compare ------------------------------------------------------------

# Lines added to and removed from each data file since the last commit
changed <- system2("git", c("diff", "--name-only", "HEAD"), stdout = TRUE)

if (mode == "test") {
  if (length(changed)) {
    system2("git", c("diff", "--stat", "HEAD"))
    stop("the rebuilt data differ from the committed data")
  }
  message("The rebuilt data are the same as the committed data")
  quit(save = "no")
}

if (max(read_national()$DATE) != next_date) {
  stop("the new data do not end at ", next_date)
}

changes <- lapply(changed, function(f) {
  old <- system2("git", c("show", paste0("HEAD:", f)), stdout = TRUE)
  new <- readLines(f)
  gone <- setdiff(old, new)
  # The row of the current year is the only one expected to change
  if (basename(f) == "national_annual.csv") {
    gone <- gone[!startsWith(gone, paste0(format(next_date, "%Y"), ","))]
  }
  data.frame(file = f, added = length(new) - length(old),
             changed = length(gone))
}) |>
  do.call(what = rbind)
print(changes)

# ---- documents ----------------------------------------------------------

national <- read_national()
now  <- national[national$DATE == next_date, ]
year_ago <- seq(next_date + 1, by = "-1 year", length.out = 2)[2] - 1
then <- national[national$DATE == year_ago, ]
number <- function(x) format(x, big.mark = ",", trim = TRUE)

# Replace exactly one piece of text, or stop
replace_once <- function(file, pattern, replacement) {
  text  <- paste(readLines(file), collapse = "\n")
  found <- gregexpr(pattern, text, perl = TRUE)[[1]]
  if (length(found) != 1 || found == -1) {
    stop("expected one \"", pattern, "\" in ", file)
  }
  writeLines(sub(pattern, replacement, text, perl = TRUE), file)
}

replace_once("README.md",
             "Data last updated: \\w+ \\d{4}, through \\d{4}-\\d\\d-\\d\\d",
             paste0("Data last updated: ", format(Sys.Date(), "%B %Y"),
                    ", through ", next_date))
replace_once("1-tidy/DATA_DICTIONARY.md",
             "\\d{4}-\\d\\d-\\d\\d(?=; FJC case data through)",
             format(next_date))

corrected <- changes[changes$changed > 0, ]
entry <- c(
  paste0("## ", Sys.Date(), ": U.S. Courts data through ", next_date),
  "",
  "- One more quarter in the monthly, quarterly and county files.",
  paste0("- Chapter 12 filings in the quarter: ", number(now$CHAP_12), " (",
         number(then$CHAP_12), " a year earlier)."),
  if (nrow(corrected)) {
    paste0("- Existing rows changed in: ",
           paste0("`", basename(corrected$file), "` (", corrected$changed, ")",
                  collapse = ", "), ".")
  } else {
    paste0("- No existing row changed, except ", format(next_date, "%Y"),
           " in `national_annual.csv`.")
  })
changelog <- readLines("CHANGELOG.md")
top <- grep("^## ", changelog)[1]
writeLines(c(changelog[seq_len(top - 1)], entry, "", changelog[top:length(changelog)]),
           "CHANGELOG.md")

writeLines(c(
  paste0("Adds the U.S. Courts quarter ending ", next_date,
         " (tables F-2 monthly, F-2 quarterly and F-5A) and rebuilds the ",
         "tidy files."),
  "",
  paste0("| Quarter ending | ", year_ago, " | ", next_date, " |"),
  "|---|---|---|",
  paste0("| Chapter 12 filings | ", number(then$CHAP_12), " | ",
         number(now$CHAP_12), " |"),
  paste0("| All filings | ", number(then$TOTAL_FILINGS), " | ",
         number(now$TOTAL_FILINGS), " |"),
  "",
  "`1-tidy/1-validate.R` passed.",
  "",
  if (nrow(corrected)) {
    paste("**:warning: Some existing rows changed. Check them before merging:**",
          "U.S. Courts may have corrected an old table, or a parser misread",
          "one.")
  } else {
    "Only new rows were added; no existing row changed unexpectedly."
  },
  "",
  "| File | Rows added | Existing rows changed |",
  "|---|---|---|",
  paste0("| `", changes$file, "` | ", number(changes$added), " | ",
         number(changes$changed), " |"),
  "",
  paste("The README, data dictionary and changelog have the new date. After",
        "merging, the website rebuilds by itself."),
  "",
  "_Made by the Update data workflow (.github/workflows/update.yml)._"),
  "update-summary.md")
message("Updated to ", next_date)

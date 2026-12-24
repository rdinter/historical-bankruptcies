# Read a parsed U.S. Courts table (f2_one, f2_three, f5a) from its committed
#  CSV.
#
# The parsers also write .rds copies, but those are not tracked in git, so a
#  fresh clone does not have them and a local copy can fall out of step with
#  the committed CSV. Reading the CSV avoids both problems.
#
# Column types are fixed instead of guessed, so the result matches what the
#  parser wrote: counts are numbers, names and codes are text, DATE is a date.
#  QTR_ENDED is text ("12/31/86") in f2_three and f5a but a number (2013.4) in
#  f2_one, so it is guessed from the whole column.
read_parsed <- function(path) {
  text_cols <- c("STATE", "DISTRICT", "DISTRICT_NS", "CIRCUIT", "CIRCUIT_NUM",
                 "ST_ABRV", "COUNTY")
  header <- names(readr::read_csv(path, n_max = 0, show_col_types = FALSE))

  types <- rep(list(readr::col_double()), length(header))
  names(types) <- header
  types[intersect(text_cols, header)] <- list(readr::col_character())
  if ("DATE" %in% header) types$DATE <- readr::col_date()
  if ("QTR_ENDED" %in% header) types$QTR_ENDED <- readr::col_guess()

  readr::read_csv(path, col_types = do.call(readr::cols, types),
                  guess_max = Inf, progress = FALSE)
}

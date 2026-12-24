# Download one U.S. Courts data table (f2, f2_judicial, f2_one, f2_three,
#  f5a) for a set of dates. Used by 0-data/0-uscourts-data.R; needs
#  R/download.R.
#
# Each table is published at
#  https://www.uscourts.gov/data-news/data-tables/<YYYY/MM/DD>/<slug>
#  with one download button per format (usually a pdf and an xls or xlsx).
#  Every file is saved as <local_dir>/raw/<prefix>_YYYY_MM_DD.<ext>, where
#  <ext> is the text of the button's label before the first comma (for
#  example "xlsx, 120 KB" gives ".xlsx"). Files that already exist are not
#  downloaded again, and dates the table has not been published for (the page
#  is a 404) are skipped.
#
# Returns, invisibly, a data frame of the file names and their dates.

# "YYYY/MM/DD" for every quarter end from `from` through the current year,
#  ordered by quarter and then year (as the download loops always were).
quarter_ends <- function(from) {
  years <- as.character(from:format(Sys.Date(), "%Y"))
  qtr   <- c("/03/31", "/06/30", "/09/30", "/12/31")

  dates <- expand.grid(years, qtr)
  paste0(dates$Var1, dates$Var2)
}

fetch_table <- function(slug, dates, prefix, local_dir) {
  data_source <- file.path(local_dir, "raw")
  if (!file.exists(data_source)) dir.create(data_source, recursive = TRUE)

  files <- purrr::map(dates, function(x) {
    page_url <- paste0("https://www.uscourts.gov/data-news/data-tables/", x,
                       "/", slug)
    page <- fetch_page(page_url)

    # The table has not been published for this date
    if (is.null(page)) return()

    links <- page |>
      rvest::html_elements(".button--download") |>
      rvest::html_attr("href")
    file_type <- page |>
      rvest::html_elements(".download-button__meta") |>
      rvest::html_text()
    file_type <- paste0(".", gsub(",.*$", "", file_type)) # text before ","

    file_name <- paste0(data_source, "/", prefix, "_", gsub("/", "_", x),
                        file_type)

    purrr::walk2(links, file_name, function(link, path) {
      if (!file.exists(path)) {
        download_file(xml2::url_absolute(link, page_url), path)
      }
    })

    data.frame(file_name = file_name, qtr = x)
  })

  invisible(dplyr::bind_rows(files))
}

# Install the R packages this repository's scripts need.
#
# Only packages that are missing are installed; nothing already installed is
#  updated or removed. Run from the repository root:
#
#   Rscript install-packages.R
#
# tabulapdf and xlsx need Java and rJava, sf needs the GDAL, GEOS and PROJ
#  system libraries, and gdata::read.xls needs Perl. See "Packages Needed" in
#  README.md for how to install those first.

cran <- c(
  "data.table", # fast reading of the large FJC files
  "gdata",      # fallback reader for some old .xls files (needs Perl)
  "gganimate",  # map animations in 2-eda
  "gifski",     # GIF renderer for gganimate
  "haven",      # SAS files from the FJC
  "httr",       # loaded by 0-data/0-ers.R
  "httr2",      # downloads from USCourts.gov and the FJC
  "knitr",      # FAQ.Rmd and the 2-eda reports
  "lubridate",  # dates
  "maps",       # state outlines for ggplot2::map_data()
  "readxl",     # Excel files
  "remotes",    # installs the GitHub packages below
  "rmarkdown",  # renders FAQ.Rmd and the 2-eda reports
  "rvest",      # web scraping
  "scales",     # axis labels in plots
  "sf",         # state and district geometry in 2-eda
  "stringi",    # string parsing in the quarterly parser
  "stringr",    # string parsing
  "tabulapdf",  # tables from PDF files (needs Java)
  "tidyverse",  # data munging
  "usmap",      # US maps in 2-eda
  "xlsx",       # fallback Excel reader (needs Java)
  "xml2",       # parsing the download pages
  "zipcodeR",   # ZIP code latitude and longitude for the FJC data
  "zoo"         # quarters and other time series helpers
)

# Package name = GitHub repository
github <- c(
  usdarnass = "rdinter/usdarnass" # NASS Quick Stats (CRAN has an older 0.1.0)
)

is_missing <- function(pkgs) {
  pkgs[!vapply(pkgs, requireNamespace, logical(1), quietly = TRUE)]
}

repos <- getOption("repos")
if (!"CRAN" %in% names(repos) || repos[["CRAN"]] == "@CRAN@") {
  repos[["CRAN"]] <- "https://cloud.r-project.org"
  options(repos = repos)
}

missing_cran <- is_missing(cran)
if (length(missing_cran) > 0) {
  message("Installing from CRAN: ", paste(missing_cran, collapse = ", "))
  install.packages(missing_cran)
}

missing_github <- github[is_missing(names(github))]
if (length(missing_github) > 0) {
  message("Installing from GitHub: ", paste(missing_github, collapse = ", "))
  remotes::install_github(unname(missing_github), upgrade = "never")
}

still_missing <- is_missing(c(cran, names(github)))
if (length(still_missing) > 0) {
  stop("These packages could not be installed: ",
       paste(still_missing, collapse = ", "), call. = FALSE)
}

message("All ", length(cran) + length(github), " packages are installed.")

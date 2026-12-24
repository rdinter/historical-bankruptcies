# Downloading the FJC Integrated Database (IDB) bankruptcy snapshots
# https://www.fjc.gov/research/idb/bankruptcy-cases-filed-terminated-and-pending-fy-2008-present

# ---- start --------------------------------------------------------------

library(rvest)
library(tidyverse)

source("R/download.R")

# Create a directory for the data
local_dir    <- "0-data/fjc/IDB"
data_source <- paste0(local_dir, "/raw")
if (!file.exists(local_dir)) dir.create(local_dir, recursive = T)
if (!file.exists(data_source)) dir.create(data_source)

# ---- download -----------------------------------------------------------

# 0-fjc-parse.R reads these two text files (about 2.4 GB). FJC replaces the
#  second one, under the same name, when it adds a year.
text_files <- c("cpbank08to17.zip", "cpbank18on_0.zip")

# FJC publishes the same data as SAS files too: one per year, and 5 and 10
#  year files. Set to TRUE to download everything on the page (about 7 GB in
#  all). The yearly ones are needed only to rerun 0-fjc-f5a.R, whose output
#  is in git.
sas_files <- FALSE

# Rvest links
# read in url from above, then extract the links that comply with:
links <- paste0("https://www.fjc.gov/research/idb/bankruptcy-cases-filed-",
                "terminated-and-pending-fy-2008-present") |> 
  fetch_page() |> 
  html_nodes(".views-field-field-description a") |> 
  html_attr("href")

links <- links[grepl("\\.zip$", links)]

missing <- setdiff(text_files, basename(links))
if (length(missing) > 0) {
  stop("Not on the FJC page any more: ", paste(missing, collapse = ", "),
       ". Check for a new name, and change it here and in 0-fjc-parse.R.",
       call. = FALSE)
}
if (!sas_files) links <- links[basename(links) %in% text_files]

link_files <- paste0(data_source, "/", basename(links))

# These are large files (hundreds of MB): allow up to 30 minutes each, and
#  wait between them so the server isn't overloaded. A file that is already
#  here is downloaded again only if FJC has replaced it. A failed download
#  does not stop the others, and leaves the old file in place; failures are
#  listed at the end.
failed <- map2(link_files, links, function(x, y) {
  tryCatch({
    if (needs_download(y, x)) {
      message("Downloading ", basename(x))
      Sys.sleep(runif(1, 30, 50))
      download_file(y, x, timeout = 30 * 60)
    } else {
      message(basename(x), " is up to date")
    }
    NULL
  }, error = function(e) conditionMessage(e))
}) |>
  compact()

if (length(failed) > 0) {
  stop("FJC downloads failed:\n", paste(unlist(failed), collapse = "\n"),
       call. = FALSE)
}

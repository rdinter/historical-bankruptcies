# Publish 4-release/files on Zenodo
#
# .github/workflows/release.yml runs this after 4-build.R. To run it by hand:
#   ZENODO_TOKEN=... Rscript 4-release/4-zenodo.R https://zenodo.org draft
#
# The first argument is the site: https://zenodo.org, or its test site
#  https://sandbox.zenodo.org. After it, in any order:
#   draft  upload everything but do not publish. A draft can be deleted; a
#          published record cannot. Running again without "draft" fills the
#          same draft again and publishes it.
#   first  needed for the first release on a site. Without it the script stops
#          when it finds no earlier version, instead of starting a second,
#          unconnected record.
#
# Writes the DOI to 4-release/doi.txt after publishing.
#
# API: https://developers.zenodo.org

library(httr2)

args  <- commandArgs(trailingOnly = TRUE)
site  <- args[1]
first <- "first" %in% args[-1]
draft_only <- "draft" %in% args[-1]
unknown <- setdiff(args[-1], c("draft", "first"))
if (length(unknown)) stop("unknown argument: ", toString(unknown))
token <- Sys.getenv("ZENODO_TOKEN")
if (!nzchar(token)) stop("ZENODO_TOKEN is not set")

files   <- dir("4-release/files", full.names = TRUE)
version <- readLines("4-release/version.txt")
if (!length(files)) stop("no files: run 4-release/4-build.R first")

title <- "U.S. Bankruptcy Filings, with a Focus on Chapter 12 Farm Bankruptcies"
repo  <- "https://github.com/rdinter/historical-bankruptcies"

metadata <- list(
  title            = title,
  upload_type      = "dataset",
  description      = paste0(
    "<p>Counts of U.S. bankruptcy filings by chapter: national and by court ",
    "district (monthly, quarterly and annual) and by county (12-month ",
    "totals), and case-level data on chapter 12 (family farmer) ",
    "bankruptcies. Compiled from U.S. Courts tables and the Federal Judicial ",
    "Center's Integrated Database.</p><p>DATA_DICTIONARY.md describes every ",
    "file and column, and README.md what this release leaves out. The code ",
    "is at <a href=\"", repo, "\">", repo, "</a>.</p>"),
  creators         = list(list(name  = "Dinterman, Robert",
                               orcid = "0000-0002-9055-6082")),
  access_right     = "open",
  license          = "cc-by-4.0",
  version          = version,
  publication_date = format(Sys.Date()),
  keywords         = list("bankruptcy", "chapter 12", "farm bankruptcy",
                          "agricultural finance", "United States"),
  related_identifiers = list(list(identifier = repo,
                                  relation   = "isSupplementTo")))

# ---- requests -----------------------------------------------------------

zenodo <- function(url, method = "GET") {
  request(url) |>
    req_method(method) |>
    req_auth_bearer_token(token) |>
    req_user_agent("data-release-script/1.0") |>
    req_timeout(600) |>
    req_error(body = function(resp) resp_body_string(resp))
}

# Reading, replacing and deleting can be repeated safely; POST cannot
again <- function(req) {
  req_retry(req, max_tries = 4,
            is_transient = function(resp) {
              resp_status(resp) %in% c(429, 500, 502, 503, 504)
            })
}

depositions <- paste0(site, "/api/deposit/depositions")

# Zenodo's own status filter also returns drafts as "published", so look at
#  each record instead
records <- zenodo(depositions) |>
  req_url_query(q = paste0("title:\"", title, "\""), all_versions = "true",
                size = 100) |>
  again() |>
  req_perform() |>
  resp_body_json()
records <- Filter(function(d) identical(d$title, title), records)
for (d in records) {
  message("Found ", if (isTRUE(d$submitted)) "published record " else "draft ",
          d$id, " (", d$metadata$version, ")")
}
is_published <- vapply(records, function(d) isTRUE(d$submitted), logical(1))

finish <- function(doi) {
  if (!length(doi) || !nzchar(doi)) {
    stop(version, " is on ", site, ", but its DOI is not known yet. ",
         "Run this again later")
  }
  writeLines(doi, "4-release/doi.txt")
  message(version, " is on ", site, " as ", doi)
}

# ---- draft --------------------------------------------------------------

published <- records[is_published]
if (length(unique(vapply(published, function(d) as.character(d$conceptrecid),
                         ""))) > 1) {
  stop("more than one record has this title on ", site)
}

done <- Filter(function(d) identical(d$metadata$version, version), published)
if (length(done)) {
  if (draft_only) stop(version, " is already published on ", site)
  # An earlier run got this far, then failed in a later step
  finish(done[[1]]$doi)
  quit(save = "no")
}

if (length(published)) {
  if (first) stop("there is an earlier version on ", site,
                  ", so this is not the first release")
  latest <- published[[which.max(vapply(published,
                                        function(d) as.numeric(d$id), 0))]]
  response <- zenodo(paste0(depositions, "/", latest$id,
                            "/actions/newversion"), "POST") |>
    req_perform() |>
    resp_body_json()
  draft <- zenodo(response$links$latest_draft) |>
    again() |>
    req_perform() |>
    resp_body_json()
} else {
  if (!first) stop("no earlier version on ", site, ". For the first release, ",
                   "say so; otherwise check the title in 4-zenodo.R")
  drafts <- records[!is_published]
  draft <- if (length(drafts)) {
    drafts[[1]]
  } else {
    zenodo(depositions, "POST") |>
      req_body_json(list(metadata = metadata)) |>
      req_perform() |>
      resp_body_json()
  }
}
if (isTRUE(draft$submitted)) stop("expected a draft, got a published record")

draft_url <- paste0(depositions, "/", draft$id)

# ---- upload -------------------------------------------------------------

# A new version starts with the files of the last one
draft <- zenodo(draft_url) |> again() |> req_perform() |> resp_body_json()
for (old in draft$files) {
  zenodo(paste0(draft_url, "/files/", old$id), "DELETE") |>
    again() |>
    req_perform()
}

invisible(zenodo(draft_url, "PUT") |>
  req_body_json(list(metadata = metadata)) |>
  again() |>
  req_perform())

for (f in files) {
  uploaded <- zenodo(paste0(draft$links$bucket, "/", basename(f)), "PUT") |>
    req_body_file(f, type = "application/octet-stream") |>
    again() |>
    req_perform() |>
    resp_body_json()
  if (sub("^md5:", "", uploaded$checksum) != unname(tools::md5sum(f))) {
    stop(basename(f), " did not arrive intact; nothing was published")
  }
  message("Uploaded ", basename(f))
}

draft <- zenodo(draft_url) |> again() |> req_perform() |> resp_body_json()
on_zenodo <- vapply(draft$files, function(x) x$filename, "")
if (!setequal(on_zenodo, basename(files))) {
  stop("the draft has other files than this release; nothing was published")
}

if (draft_only) {
  message("Draft of ", version, ", not published: ", site, "/uploads/",
          draft$id)
  quit(save = "no")
}

# ---- publish ------------------------------------------------------------

record <- zenodo(paste0(draft_url, "/actions/publish"), "POST") |>
  req_perform() |>
  resp_body_json()
finish(record$doi)

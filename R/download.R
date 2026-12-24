# Network helpers for the download scripts (0-data/0-uscourts-data.R,
#  0-data/0-fjc-data.R).
#
# Every request:
#  - uses https with certificate checks on (never turn them off; if a
#    certificate error appears, update the system's CA certificates instead);
#  - has a timeout, and retries up to 4 times, with increasing waits, when the
#    connection fails or the server is busy (HTTP 429, 502, 503 or 504);
#  - is throttled to about one request every two seconds per site, so the
#    servers are not hammered.
#
# Failures stop with an error naming the URL, instead of saving an error page
#  as if it were data.

user_agent <- "historical-bankruptcies (https://github.com/rdinter/historical-bankruptcies)"

polite_request <- function(url, timeout = 60) {
  httr2::request(url) |>
    httr2::req_user_agent(user_agent) |>
    httr2::req_timeout(timeout) |>
    httr2::req_retry(
      max_tries = 4, retry_on_failure = TRUE,
      is_transient = function(resp) {
        httr2::resp_status(resp) %in% c(429, 502, 503, 504)
      }) |>
    httr2::req_throttle(capacity = 30, fill_time_s = 60)
}

# Perform a request without printing a progress bar for every throttle wait
#  (hundreds of them in a full run, which bury real messages in the log).
#  Messages about retries are still shown.
perform <- function(req, ...) {
  old <- options(httr2_progress = FALSE)
  on.exit(options(old), add = TRUE)
  withCallingHandlers(
    httr2::req_perform(req, ...),
    message = function(m) {
      if (grepl("throttling delay", conditionMessage(m))) {
        invokeRestart("muffleMessage")
      }
    }
  )
}

# Fetch and parse an HTML page. Returns NULL when the page does not exist
#  (HTTP 404): U.S. Courts answers that way for a table that has not been
#  published for a date. Any other error stops.
fetch_page <- function(url) {
  resp <- polite_request(url) |>
    httr2::req_error(is_error = function(resp) FALSE) |>
    perform()

  status <- httr2::resp_status(resp)
  if (status == 404) return(NULL)
  if (status >= 400) {
    stop("HTTP ", status, " fetching ", url, call. = FALSE)
  }
  xml2::read_html(httr2::resp_body_string(resp))
}

# Download a file to `path`. The file is written to `path.part` first and only
#  renamed when the download is complete, so an interrupted download never
#  leaves a partial file that looks finished. An HTML response (an error or
#  login page instead of the file) or an empty file is an error.
download_file <- function(url, path, timeout = 10 * 60) {
  part <- paste0(path, ".part")
  on.exit(unlink(part), add = TRUE)

  resp <- tryCatch(
    polite_request(url, timeout) |> perform(path = part),
    error = function(e) {
      stop("Download failed for ", url, ": ", conditionMessage(e),
           call. = FALSE)
    }
  )

  type <- httr2::resp_content_type(resp)
  if (!is.na(type) && startsWith(type, "text/html")) {
    stop("Got an HTML page instead of a file from ", url, call. = FALSE)
  }
  if (!file.exists(part) || file.size(part) == 0) {
    stop("Empty download from ", url, call. = FALSE)
  }

  file.rename(part, path)
  invisible(path)
}

# The size in bytes of the file at `url`, without downloading it. NA when the
#  server does not say.
remote_size <- function(url) {
  resp <- polite_request(url) |>
    httr2::req_method("HEAD") |>
    perform()
  size <- httr2::resp_header(resp, "content-length")
  if (is.null(size)) NA_real_ else as.numeric(size)
}

# Is a download needed: is there no local file, or has the file on the server
#  been replaced by one of another size? For files that are republished under
#  the same name.
needs_download <- function(url, path) {
  if (!file.exists(path)) return(TRUE)
  size <- remote_size(url)
  !is.na(size) && size != file.size(path)
}

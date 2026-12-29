# Stop if a page of the built website links to, or shows, a missing file
#
# Run by website/build.sh. Links to other websites are not checked.

site <- "website/_site"
url  <- "https://www.robertdinterman.com/historical-bankruptcies/"

pages <- list.files(site, "\\.html$", recursive = TRUE)
# Skip Quarto's own files and the old presentations, which are not built here
pages <- grep("^(site_libs|3-presentations)/", pages, value = TRUE,
              invert = TRUE)
if (!"index.html" %in% pages) stop("no index.html in ", site)

# GitHub Pages finds a page without .html, and a folder by its index.html
on_site <- function(path) {
  full <- file.path(site, path)
  (file.exists(full) & !dir.exists(full)) |
    file.exists(paste0(full, ".html")) |
    file.exists(file.path(full, "index.html"))
}

problems <- character()
for (page in pages) {
  html  <- xml2::read_html(file.path(site, page))
  links <- xml2::xml_text(xml2::xml_find_all(html, "//a/@href | //img/@src"))
  own   <- startsWith(links, url)
  links <- unique(c(sub(url, "/", links[own], fixed = TRUE),
                    links[!own & !grepl("^([a-z]+:|//|#)", links)]))
  paths <- utils::URLdecode(sub("[?#].*", "", links))
  paths <- ifelse(startsWith(paths, "/"), sub("^/", "", paths),
                  file.path(dirname(page), paths))
  problems <- c(problems, sprintf("%s: %s", page, links)[!on_site(paths)])
}
if (length(problems)) {
  stop("broken links on the website:\n", paste(problems, collapse = "\n"))
}
message("All links on ", length(pages), " pages work")

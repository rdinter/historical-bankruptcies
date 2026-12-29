# Copy the Markdown pages to website/_build, ready for Quarto
#
# Run by website/build.sh, after render-site.R. The source pages stay as they
#  are. In the copies:
#  - README.md becomes index.md, because Quarto does not render README files
#  - each page gets a title, for the browser tab and search results
#  - links to things that are not on the website go to GitHub instead

build  <- "website/_build"
github <- "https://github.com/rdinter/historical-bankruptcies"

tracked <- system("git ls-files", intern = TRUE)

# Pages made by render-site.R. The figure pages show their R Markdown title
#  because they have no heading of their own for the whole page.
figure_pages <- c("2-eda/2-eda-time.md", "2-eda/2-eda-maps.md",
                  "2-eda/2-eda-maps-fjc.md")
pages <- c(setdiff(grep("\\.md$", tracked, value = TRUE),
                   c("AGENTS.md", "CLAUDE.md")),
           "FAQ.md", figure_pages)

as_index <- function(path) sub("(^|/)README\\.md", "\\1index.md", path)

# Where a relative link should go, seen from the page's folder
new_target <- function(link, folder) {
  if (grepl("^([a-z]+:|#|/)", link)) return(link)
  path <- sub("#.*", "", link)
  full <- sub("^\\./", "", file.path(folder, sub("/$", "", path)))
  while (grepl("[^/]+/\\.\\./", full)) full <- sub("[^/]+/\\.\\./", "", full)

  if (startsWith(full, ".github/")) return(paste0(github, "/blob/main/", full))
  if (dir.exists(full) && !file.exists(file.path(full, "README.md"))) {
    return(paste0(github, "/tree/main/", full))
  }
  as_index(link)
}

for (page in pages) {
  text <- readLines(page, warn = FALSE, encoding = "UTF-8")

  found <- gregexpr("(?<=\\]\\()[^) ]+(?=\\))", text, perl = TRUE)
  regmatches(text, found) <- lapply(regmatches(text, found), function(links) {
    vapply(links, new_target, "", folder = dirname(page), USE.NAMES = FALSE)
  })

  if (page %in% figure_pages) {
    rmd   <- sub("md$", "Rmd", page)
    title <- c(title = rmarkdown::yaml_front_matter(rmd)$title)
  } else {
    heading <- grep("^# ", text, value = TRUE)[1]
    if (is.na(heading)) stop("no heading in ", page)
    title <- c(pagetitle = gsub("^# |`", "", heading))
  }
  header <- c("---", sprintf('%s: "%s"', names(title), title))
  # The old website had these pages at README.html
  if (basename(page) == "README.md" && page != "README.md") {
    header <- c(header, "aliases: [README.html]")
  }

  out <- file.path(build, as_index(page))
  dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
  writeLines(c(header, "---", "", text), out, useBytes = TRUE)
}
message(length(pages), " pages ready for Quarto")

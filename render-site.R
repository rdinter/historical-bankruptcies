# Render the R Markdown pages of the website
#
# .github/workflows/site.yml runs this, then Jekyll turns the Markdown into the
#  site. The .md files and figures it writes are not in git (see .gitignore).
#  To look at them locally, run from the repository root:
#   Rscript render-site.R
#
# 2-eda/2-eda-maps-fjc.Rmd is not here: it needs packages that have left CRAN,
#  so its last output stays in git.

pages <- c("FAQ.Rmd", "2-eda/2-eda-time.Rmd", "2-eda/2-eda-maps.Rmd")

for (page in pages) {
  message("Rendering ", page)
  rmarkdown::render(page, quiet = TRUE, envir = new.env())
}

# Stop if a page, or the README, shows a figure that was not made
site <- "https://www.robertdinterman.com/historical-bankruptcies/"
missing <- character()
for (page in c(sub("Rmd$", "md", pages), "README.md")) {
  text <- readLines(page, warn = FALSE)
  images <- unlist(regmatches(
    text, gregexpr("(?<=src=\"|\\]\\()[^\")]+\\.(png|gif)", text, perl = TRUE)))
  if (!length(images)) stop("no figures found in ", page)
  on_site <- startsWith(images, site)
  files <- ifelse(on_site, sub(site, "", images, fixed = TRUE),
                  file.path(dirname(page), images))
  missing <- c(missing, files[!file.exists(files)])
}
if (length(missing)) {
  stop("figures missing: ", paste(missing, collapse = ", "))
}
message("All figures are there")

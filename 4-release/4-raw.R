# Zip the raw U.S. Courts and ERS files for a backup release
#
# Run from the repository root of a folder that has the raw downloads, which
#  are not in git:
#   Rscript 4-release/4-raw.R [folder with the raw files]
#
# Makes one zip per source in 4-release/raw, with paths from the repository
#  root, so unzipping there puts every file back. MANIFEST.csv lists each file
#  with its size and MD5 checksum. The script publishes nothing.
#
# Left out:
#  - the 1990-2003 county files in archived/f5a, shared by Ernie Goss, because
#    republishing them has not been cleared
#  - the FJC files (8 GB), which www.fjc.gov still has (see 0-data/0-fjc-data.R)

root <- commandArgs(trailingOnly = TRUE)
root <- normalizePath(if (length(root)) root[1] else ".")
out_dir <- file.path(normalizePath("4-release"), "raw")

unlink(out_dir, recursive = TRUE)
dir.create(out_dir)

# ---- find ---------------------------------------------------------------

old <- setwd(root)
files <- dir(c("0-data/uscourts", "0-data/ers"), recursive = TRUE,
             full.names = TRUE, pattern = "\\.(pdf|xls|xlsx|zip)$",
             ignore.case = TRUE)
files <- files[!startsWith(files, "0-data/uscourts/archived/f5a/")]
files <- setdiff(files, "0-data/uscourts/archived/README.pdf")
stopifnot(!grepl("goss", files, ignore.case = TRUE))

# "f5a" for 0-data/uscourts/f5a/raw/..., "ers" for 0-data/ers/...
parts  <- strsplit(files, "/")
source <- vapply(parts, function(x) if (x[2] == "ers") "ers" else x[3], "")

# A folder without the ignored downloads would make a backup with holes
expected <- c("archived", "ers", "f2", "f2_judicial", "f2_one", "f2_three",
              "f5a")
if (!setequal(source, expected)) {
  stop("expected files for ", toString(expected), "; found ",
       toString(unique(source)))
}
last_dates <- vapply(c("f2_one", "f2_three", "f5a"), function(s) {
  max(gsub("_", "-", sub(".*_(\\d{4}_\\d\\d_\\d\\d)\\..*", "\\1",
                         grep("/raw/", files[source == s], value = TRUE))))
}, "")
if (length(unique(last_dates)) != 1) {
  stop("the raw files end at different dates: ", toString(last_dates))
}

# ---- zip ----------------------------------------------------------------

manifest <- data.frame(zip = paste0("raw-", source, ".zip"), file = files,
                       bytes = file.size(files),
                       md5 = unname(tools::md5sum(files)))
stopifnot(manifest$bytes > 0)

for (z in unique(manifest$zip)) {
  utils::zip(file.path(out_dir, z), manifest$file[manifest$zip == z],
             flags = "-qX9")
}
setwd(old)
write.csv(manifest, file.path(out_dir, "MANIFEST.csv"), row.names = FALSE)

# ---- check --------------------------------------------------------------

check_dir <- tempfile("raw-check")
for (z in unique(manifest$zip)) {
  utils::unzip(file.path(out_dir, z), exdir = check_dir)
}
unzipped <- dir(check_dir, recursive = TRUE)
stopifnot(setequal(unzipped, manifest$file),
          unname(tools::md5sum(file.path(check_dir, manifest$file))) ==
            manifest$md5)
unlink(check_dir, recursive = TRUE)

quarter <- as.Date(last_dates[1])
message("raw-", format(quarter, "%Y"), "-q",
        (as.integer(format(quarter, "%m")) + 2) %/% 3, ": ", nrow(manifest),
        " files, ", round(sum(file.size(dir(out_dir, full.names = TRUE))) /
                            1e6), " MB zipped")

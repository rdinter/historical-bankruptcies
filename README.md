# Farmer Bankruptcy Data

**Data last updated: December 2026, through 2026-09-30** (U.S. Courts filings; FJC case-level data through fiscal year 2026). See the [changelog](CHANGELOG.md) for corrections and the [data dictionary](1-tidy/DATA_DICTIONARY.md) for what each file and column means.

This repository is meant as a way to disseminate data related to bankruptcies in the United States with a specific focus on farmer bankruptcies -- usually referred to as chapter 12. Chapter 12 was enacted in 1986 as a response to the 1980s farm crisis and it went into effect on November 26, 1986.

![](https://www.robertdinterman.com/historical-bankruptcies/2-eda/figures/recent_raw_state.png)

Please see the [Frequently Asked Questions](https://www.robertdinterman.com/historical-bankruptcies/FAQ) section to better understand farm bankruptcies (ie chapter 12), the data, and the limitations in interpreting the data.

The data are at differing levels of observation with [national](1-tidy/bankruptcy/national_annual.csv) annually for both the calendar year and the fiscal year since the passage of Chapter 12. The government fiscal years goes from October 1 to September 30 for each year. In 1995, these [national](1-tidy/bankruptcy/national_quarterly.csv) values are available at the quarterly level as well as at the court [district](1-tidy/bankruptcy/district_quarterly.csv) level. In 2001, information on all other chapters of bankruptcy (business and non-business) are available for [national](1-tidy/bankruptcy/national_quarterly_all.csv) and [district](1-tidy/bankruptcy/district_quarterly_all.csv). In 2007, the data are available at the monthly level onward for both the [national](1-tidy/bankruptcy/national_monthly.csv) and [district](1-tidy/bankruptcy/district_monthly.csv). And if you would like data on the [individual filings of chapter 12 bankruptcies](1-tidy/bankruptcy/ch12_bankruptcy_f2008.csv), they are available from the start of the 2008 government fiscal year onward.

Please see the [data issues](https://www.robertdinterman.com/historical-bankruptcies/FAQ) for these data sources before using the data in an analysis.

<!--- County level data are available annually from 1990 onward and quarterly from September 2008 onward. County level data is generally problematic for bankruptcies because the listed county is for the residence of the bankruptcy filer and this may not correspond to where a business operates. For farmers, we do not find this to be a major issue as a filer of chapter 12 must be active in farming and most farmers will reside at or near their farming operation. --->


## Download and Cite

Each release has all the data files, on [Zenodo](https://doi.org/10.5281/zenodo.25619357) and on [GitHub](https://github.com/rdinter/historical-bankruptcies/releases). The county data for 1990 to 1997 and 1999 to 2003 are only in this repository. To cite the data, use the DOI [10.5281/zenodo.25619357](https://doi.org/10.5281/zenodo.25619357), which always leads to the latest version, or the DOI of the version you used.

## Repository Organization

For most users, the raw data are of the most importance and they are referenced above. However, this project is open-source and meant to be allow users to replicate the results to cross-check the validity of the data. If any errors are found, please submit a pull request.

- Raw data can be found in the [0-data](0-data); the original court files are in the [raw-2026-q3 release](https://github.com/rdinter/historical-bankruptcies/releases/tag/raw-2026-q3)
- Tidy data can be found in [1-tidy](1-tidy)
- Some generic figures can be found in [2-eda](2-eda)
    - [National Time Series](https://www.robertdinterman.com/historical-bankruptcies/2-eda/2-eda-time) of chapter 12 filings. From 1986 onward as well as 2005 onward to reflect the BAPCPA influence. 
    - [National Maps](https://www.robertdinterman.com/historical-bankruptcies/2-eda/2-eda-maps) of chapter 12 filings by either court districts or state.
    - [National Maps with Location](https://www.robertdinterman.com/historical-bankruptcies/2-eda/2-eda-maps-fjc) of chapter 12 filings from October 2007 onward

## License

- **Data** in [1-tidy/bankruptcy](1-tidy/bankruptcy): [CC BY 4.0](LICENSE-DATA.md). You may use and change them for any purpose if you give credit. The 1990 to 2003 county data are not covered, see the link.
- **Code**: [GPL-3](LICENSE).

## Website

The [website](https://www.robertdinterman.com/historical-bankruptcies/) is built by GitHub Actions ([site.yml](.github/workflows/site.yml)) when data or pages change on `main`. The rendered pages and their figures are not in this repository. To make them yourself, run `Rscript render-site.R`. To build the whole website, install [Quarto](https://quarto.org/) and then run `bash website/build.sh`; the result is in `website/_site`.

## Updates

GitHub Actions checks U.S. Courts for a new quarter every week ([update.yml](.github/workflows/update.yml)). When there is one, it opens a pull request with the new data, or an issue if something went wrong. To do the same by hand, run `Rscript update-uscourts.R update`. The FJC case data come out once a year and are updated by hand ([automated.R](automated.R)).

## Packages Needed

The scripts were last run with R 4.6. To install every package they need that is not already installed, run this from the repository root:

```sh
Rscript install-packages.R
```

It only installs what is missing; it does not update or remove anything. To do the same by hand:

```R
install.packages(c("data.table", "gdata", "gganimate", "gifski",
                   "httr", "httr2", "knitr", "lubridate", "maps", "readxl",
                   "remotes", "rmarkdown", "rvest", "scales", "sf", "stringi",
                   "stringr", "tabulapdf", "tidyverse", "usmap", "xlsx",
                   "xml2", "zipcodeR", "zoo"))
remotes::install_github("rdinter/usdarnass")
```

`usdarnass` is installed from GitHub because CRAN has an older version (0.1.0).

### System requirements

- **Java** for `tabulapdf` and `xlsx`, which use it through `rJava`. Install a JDK, tell R about it, then install `rJava`:
    - Ubuntu: `sudo apt install default-jdk` then `sudo R CMD javareconf` (or install the prebuilt `sudo apt install r-cran-rjava`).
    - macOS: `brew install openjdk`, follow Homebrew's note to link it, then `sudo R CMD javareconf`.
    - Check with `R -e 'library(rJava); .jinit()'`.
- **GDAL, GEOS and PROJ** for `sf`. Ubuntu: `sudo apt install libgdal-dev libgeos-dev libproj-dev libudunits2-dev`. macOS: the CRAN binary of `sf` includes them.
- **Perl** for `gdata::read.xls`, a fallback for a few old Excel files. It is preinstalled on Ubuntu and macOS.

### What each package is for

- data.table - fast reading of the large FJC files
- gdata, xlsx - fallback readers for old Excel files that `readxl` cannot read
- gganimate, gifski, maps, sf, usmap - maps and map animations in [2-eda](2-eda)
- httr2, rvest, xml2 - downloading from USCourts.gov and the FJC (`httr` is still loaded by `0-data/0-ers.R`)
- knitr, rmarkdown - rendering the FAQ and the 2-eda reports
- lubridate - dates
- readxl - reading Excel files
- remotes - installing `usdarnass` from GitHub
- scales - axis labels in plots
- stringi, stringr - string parsing
- tabulapdf - reading tables from the PDF reports (replaces `tabulizer`, which left CRAN)
- tidyverse - data munging
- usdarnass - downloading data from NASS Quick Stats
- zipcodeR - latitude and longitude for ZIP codes in the FJC data (replaces `zipcode`, which left CRAN)
- zoo - quarters and other time series helpers

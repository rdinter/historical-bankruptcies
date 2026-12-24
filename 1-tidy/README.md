# Tidy Folder

This section tidies up raw datasets into useable form based on projects of interest.

- [bankruptcy](bankruptcy/)

The data are at differing levels of observation with [national](bankruptcy/national_annual.csv) annually for both the calendar year and the fiscal year since the passage of Chapter 12. The government fiscal years goes from October 1 to September 30 for each year. In 1995, these [national](bankruptcy/national_quarterly.csv) values are available at the quarterly level as well as at the court [district](bankruptcy/district_quarterly.csv) level. In 2001, information on all other chapters of bankruptcy (business and non-business) are available for [national](bankruptcy/national_quarterly_all.csv) and [district](bankruptcy/district_quarterly_all.csv). And in 2007, the data are available at the monthly level onward for both the [national](bankruptcy/national_monthly.csv) and [district](bankruptcy/district_monthly.csv). Please see the [data issues](https://www.robertdinterman.com/historical-bankruptcies/FAQ) for these data sources before using the data in an analysis.

The [data dictionary](DATA_DICTIONARY.md) describes every file in `bankruptcy/`: what a row is, coverage dates, and each column. Corrections to the published files are listed in the [changelog](../CHANGELOG.md).

## Reading the data

- **Missing means not reported, not zero.** A blank (`NA`) value means the source table did not report that number. Examples: `BCHAP_12` (business chapter 12) from 2018-09-30 onward, when U.S. Courts stopped splitting chapter 12 into business and non-business filings; and the Arkansas districts, which are reported as `ARKANSAS EASTERN` / `ARKANSAS WESTERN` before 2018-09-30 and as one combined `ARKANSAS` district from then on (monthly: from 2018-07-31). A `0` always means zero filings were reported.
- **Chapters 9 and 15, and "other chapters".** From 2018-09-30 onward (monthly: from 2018-07-31), U.S. Courts reports chapters 9, 12 and 15 together as "other chapters". The `*_quarterly_all.csv` and `*_monthly.csv` files have `CHAP_9`, `CHAP_15`, `TOTAL_OTHER` (chapters 9 + 12 + 15) and `TOTAL_BCHAP_OTHER` (the business filings among them). From then on `TOTAL_FILINGS = CHAP_7 + CHAP_11 + CHAP_13 + TOTAL_OTHER`. Before that date these four columns are `NA`, because the older tables did not report them.
- **Imputed values.** District chapter 12 counts before 1995-12-31 are imputed, which is why some annual totals are fractional. [district_quarterly_imputed.csv](bankruptcy/district_quarterly_imputed.csv) marks these rows with `IMPUTED = TRUE`. In [national_annual.csv](bankruptcy/national_annual.csv), `QUARTERS_IMPUTED` and `QUARTERS_IMPUTED_FISCAL` give the number of imputed quarters in each year.
- **Partial years.** In [national_annual.csv](bankruptcy/national_annual.csv), `QUARTERS` and `QUARTERS_FISCAL` give the number of quarters of data behind each calendar and fiscal year total. `COMPLETE` and `COMPLETE_FISCAL` are `FALSE` when a year has fewer than four quarters: the current year, and fiscal 1987, which begins before the data do. Don't compare an incomplete year with full years.

## Validation

`1-validate.R` checks the raw and tidy data for consistency before new data are committed. It checks, among other things, for duplicate or missing periods, that business + non-business filings equal the total, that three months add up to the quarter, that national totals equal the sum of districts, and that no output runs past the latest release. It stops with an error if any check fails:

```sh
Rscript 1-tidy/1-validate.R
```

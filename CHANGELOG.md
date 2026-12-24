# Changelog

Data corrections and changes to the published files in
[1-tidy/bankruptcy/](1-tidy/bankruptcy/), newest first. Column meanings are in
the [data dictionary](1-tidy/DATA_DICTIONARY.md).

## 2026-12-24: older monthly and county data from PACER ([#26](https://github.com/rdinter/historical-bankruptcies/pull/26))

- `national_monthly.csv` and `district_monthly.csv` start at 2007-01-31
  instead of 2013-01-31. Existing rows are unchanged.
- `county_annual.csv` and `county_12months.csv` gain 2004-12-31, 2005-12-31,
  2006-12-31 and 2007-12-31.
- **County values changed for 14 dates:** 2008-12-31, 2009-09-30 and every
  quarter end from 2010-03-31 to 2012-12-31. Published F-5A tables replace
  counts made from FJC case data. National sums fall by 0.05% to 0.16%, and
  chapter 12 by 1 to 8 cases per date.
- Both county files gain FIPS 2190 (Outer Ketchikan, Alaska), which has a
  value only for 2004-12-31.

## 2026-12-23: tidy step reads the committed CSVs ([#15](https://github.com/rdinter/historical-bankruptcies/pull/15))

- The U.S. Courts tidy step and validation now read the committed parsed
  CSVs (`f2_one.csv`, `f2_three.csv`, `f5a.csv`) instead of untracked `.rds`
  copies, so a fresh clone can rebuild `1-tidy/bankruptcy/`.
- `0-data/uscourts/f2_one/f2_one.rds` is no longer tracked in git; it
  duplicated `f2_one.csv`.
- No change to any published tidy file: all 12 outputs rebuilt byte-for-byte
  identical.

## 2026-12-23: chapter 9, chapter 15 and "other chapters" columns ([#14](https://github.com/rdinter/historical-bankruptcies/pull/14))

- `national_quarterly_all.csv`, `district_quarterly_all.csv`,
  `national_monthly.csv` and `district_monthly.csv` gain four columns at the
  end: `CHAP_9`, `CHAP_15`, `TOTAL_OTHER` (chapters 9 + 12 + 15) and
  `TOTAL_BCHAP_OTHER`. They are filled from 2018-09-30 (monthly: 2018-07-31),
  when U.S. Courts started reporting them, and `NA` before.
- Existing columns, their order, the row counts and every existing value are
  unchanged.
- The county files do not have these columns.

## 2026-12-23: fiscal year in the monthly parsed data ([#13](https://github.com/rdinter/historical-bankruptcies/pull/13))

- `0-data/uscourts/f2_one/f2_one.csv`: October and November months had the
  previous fiscal year in `FISCAL_YEAR` (for example 2024-10-31 was fiscal
  2024 instead of 2025). Fixed in 2,428 district-month rows; nothing else
  changed.
- The files in `1-tidy/bankruptcy/` have no monthly fiscal-year column and
  are unaffected.

## 2026-12-22: missing values, imputed and partial-year flags, validation ([#2](https://github.com/rdinter/historical-bankruptcies/pull/2))

- **`NA` instead of `0` for values that were not reported.** Before this
  change, sums turned unreported values into `0`, so they looked like zero
  filings. Affected: `BCHAP_12` from 2018-09-30 (monthly: 2018-07-31), the
  Arkansas district names in the periods they were not reported, and county
  rows missing from the source tables. The parsed quarterly data
  (`f2_three.csv`) keep unreported counts as `NA` too.
- **New flags.** `district_quarterly_imputed.csv` gains `IMPUTED` (`TRUE` for
  the back-solved district chapter 12 counts before 1995-12-31).
  `national_annual.csv` gains `QUARTERS`, `QUARTERS_IMPUTED`, `COMPLETE` and
  their `_FISCAL` versions, so partial and imputed years can be told apart.
- **Aggregations corrected** in all U.S. Courts tidy outputs, and outputs no
  longer run past the latest quarter in the raw data.
- **Validation script** `1-tidy/1-validate.R`, run before committing new data.

## 2026-12-20: raw data through 2026-06-30, two data errors fixed (commits `e38cf56`, `e95f02b`)

- U.S. Courts raw data updated through the quarter ending 2026-06-30, and
  the tidy files rebuilt.
- **2025-03-31 published as zero chapter 12 filings.** `national_quarterly.csv`
  showed 0 chapter 12 filings nationally for the quarter ending 2025-03-31;
  the actual count is 88. The tidy outputs had not been rebuilt after the
  previous raw update.
- **2023-06-30 counted three times in the monthly files.** `national_monthly.csv`
  showed 113,942 total filings for June 2023 (and the other columns for that
  month were inflated the same way); the actual count is 38,446.

## Before December 2026

The data were updated roughly every quarter or two from 2020 to 2023, then
through 2024-12-31 (May 2025) and through 2025-12-31 (February 2026). In
April and May 2025 the download and parsing scripts were changed for the new
uscourts.gov website layout and for `tabulapdf`, which replaced `tabulizer`.
Earlier fixes include a monthly parsing correction (May 2020) and FJC case
keys without the `BK` prefix (May 2020). This history was not tracked as data
corrections at the time; see `git log` for details.

# Data dictionary for `1-tidy/bankruptcy/`

This file describes every CSV in [bankruptcy/](bankruptcy/): what one row is,
the period it covers, and what each column means. Coverage dates were computed
from the files as of the latest data update (U.S. Courts data through
2026-06-30; FJC case data through fiscal year 2023). See
[CHANGELOG.md](../CHANGELOG.md) for corrections to these files.

## Conventions used in all files

- **Counts are numbers of bankruptcy cases filed** in the period, as reported
  by the Administrative Office of the U.S. Courts (tables F-2 and F-5A). They
  are not people or dollars.
- **`NA` (a blank cell) means "not reported", never zero.** A `0` means zero
  filings were reported. Common reasons for `NA`: the source table format did
  not have that column at the time, a district was reported under a different
  name in that period (Arkansas, below), or a county had no row in the source
  table for that period.
- **`DATE` is the last day of the period** (month end or quarter end), written
  `YYYY-MM-DD`.
- **Length of the period.** The U.S. Courts F-2 tables come in three versions:
  12-month (filings in the 12 months ending on the date), 3-month (the quarter
  ending on the date) and 1-month (the month ending on the date). The
  national and district quarterly files use 3-month periods; the monthly files
  use 1-month periods; the county files use 12-month periods. Each file's
  section says which.
- **Calendar year vs. fiscal year.** The federal government's fiscal year runs
  October 1 to September 30 and is named after the year it ends in: fiscal
  2026 is 2025-10-01 to 2026-09-30. Columns and files say "fiscal" when they
  use it; everything else is calendar.
- **Chapter 12 starts in late 1986.** It took effect on 1986-11-26. The tidy
  quarterly files start with the quarter ending 1987-03-31 (or later); the
  quarter ending 1986-12-31 is in the raw data but not in the tidy files.
- **Districts.** `DISTRICT` is the bankruptcy court district in upper case
  (95 distinct values, including Guam, Puerto Rico, the Virgin Islands and the
  Northern Mariana Islands), `STATE` the state or territory (55 values) and
  `CIRCUIT` the federal circuit (for example `EIGHTH CIRCUIT`). **Arkansas:**
  up to 2018-06-30 U.S. Courts reports `ARKANSAS EASTERN` and
  `ARKANSAS WESTERN` separately; from 2018-09-30 (monthly: 2018-07-31) it
  reports one combined `ARKANSAS` district. Each name is `NA` (or has no row)
  in the periods it was not reported. To build an Arkansas series across 2018,
  add Eastern and Western before the change.

### Filing-count columns

These columns appear in `national_quarterly_all.csv`,
`district_quarterly_all.csv`, `national_monthly.csv`, `district_monthly.csv`
and (without the last four) the two county files. All are counts of cases filed
in the period.

| Column | Meaning |
|---|---|
| `TOTAL_FILINGS` | All bankruptcy filings, all chapters. |
| `CHAP_7`, `CHAP_11`, `CHAP_12`, `CHAP_13` | Filings under chapter 7, 11, 12 (family farmers and fishermen) and 13. |
| `TOTAL_BUSINESS_FILINGS` | Filings by businesses, all chapters. |
| `BCHAP_7`, `BCHAP_11`, `BCHAP_12`, `BCHAP_13` | Business filings under chapter 7, 11, 12, 13. |
| `TOTAL_NON_BUSINESS_FILINGS` | Filings by individuals with primarily consumer (non-business) debts, all chapters. |
| `NBCHAP_7`, `NBCHAP_11`, `NBCHAP_13` | Non-business filings under chapter 7, 11, 13. There is no non-business chapter 12 column. |
| `CHAP_9` | Chapter 9 (municipalities) filings. From 2018-09-30 (monthly: 2018-07-31); `NA` before. |
| `CHAP_15` | Chapter 15 (cross-border) filings. Same coverage as `CHAP_9`. |
| `TOTAL_OTHER` | "Other chapters" as U.S. Courts reports them: `CHAP_9 + CHAP_12 + CHAP_15`. Same coverage as `CHAP_9`. |
| `TOTAL_BCHAP_OTHER` | Business filings among the "other chapters". Same coverage as `CHAP_9`. So far it equals `TOTAL_OTHER` in every period. |

How the columns relate:

- `TOTAL_FILINGS = TOTAL_BUSINESS_FILINGS + TOTAL_NON_BUSINESS_FILINGS` in
  every row of the national files.
- From 2018-09-30 (monthly: 2018-07-31):
  `TOTAL_FILINGS = CHAP_7 + CHAP_11 + CHAP_13 + TOTAL_OTHER`, and
  `TOTAL_BUSINESS_FILINGS = BCHAP_7 + BCHAP_11 + BCHAP_13 + TOTAL_BCHAP_OTHER`.
- Before that date `TOTAL_FILINGS` is larger than
  `CHAP_7 + CHAP_11 + CHAP_12 + CHAP_13` (nationally by 3 to 85 cases a
  quarter), because the older tables did not list the remaining chapters
  separately. In the national quarterly file `CHAP_12` equals `BCHAP_12` in
  every quarter before 2018-09-30: chapter 12 filings were all counted as
  business filings.
- **`BCHAP_12` is `NA` from 2018-09-30 (monthly: 2018-07-31) onward**, because
  U.S. Courts stopped splitting chapter 12 into business and non-business
  filings. Use `CHAP_12` for chapter 12 in those periods.

## National files

### `national_annual.csv`

One row per year, national chapter 12 filings for both the calendar year and
the fiscal year with that number. Years 1987 to 2026. Built by adding up the
national quarterly chapter 12 counts (including imputed quarters, below).

| Column | Meaning |
|---|---|
| `YEAR` | Calendar year, and also the fiscal year with the same number for the `_FISCAL` columns. |
| `CHAP_12_FISCAL` | Chapter 12 filings in fiscal year `YEAR` (October of `YEAR - 1` to September of `YEAR`). |
| `CHAP_12` | Chapter 12 filings in calendar year `YEAR`. |
| `QUARTERS_FISCAL` | Number of quarters of data behind `CHAP_12_FISCAL` (1 to 4). |
| `QUARTERS_IMPUTED_FISCAL` | How many of those quarters are imputed. |
| `COMPLETE_FISCAL` | `TRUE` when `QUARTERS_FISCAL` is 4. |
| `QUARTERS` | Number of quarters of data behind `CHAP_12` (1 to 4). |
| `QUARTERS_IMPUTED` | How many of those quarters are imputed. |
| `COMPLETE` | `TRUE` when `QUARTERS` is 4. |

- **Partial years.** Fiscal 1987 has 3 quarters (the quarter ending
  1986-12-31 is not included) and fiscal 2026 has 3 (through 2026-06-30);
  calendar 2026 has 2. Their `COMPLETE` / `COMPLETE_FISCAL` is `FALSE`. Do not
  compare an incomplete year with full years.
- **Imputed years.** All quarters before 1995-12-31 are imputed (calendar
  1987 to 1995 and fiscal 1987 to 1995; calendar 1995 has 3 imputed quarters).
  Imputed totals can be fractional, for example 6535.5 in calendar 1987.
- No column is `NA` in this file.

### `national_quarterly.csv`

One row per quarter: national chapter 12 filings in the quarter (3-month
period). Quarters ending 1995-12-31 to 2026-06-30, no imputed values.

| Column | Meaning |
|---|---|
| `DATE` | Last day of the quarter. |
| `CHAP_12` | Chapter 12 filings in the quarter, summed over districts. |

### `national_quarterly_all.csv`

One row per quarter: national filings for all chapters in the quarter (3-month
period). Quarters ending 2001-03-31 to 2026-06-30.

Columns: `DATE` (last day of the quarter), then the
[filing-count columns](#filing-count-columns). `BCHAP_12` is `NA` from
2018-09-30; `CHAP_9`, `CHAP_15`, `TOTAL_OTHER` and `TOTAL_BCHAP_OTHER` are `NA`
before 2018-09-30.

### `national_monthly.csv`

One row per month: national filings for all chapters in the month (1-month
period). Months ending 2013-01-31 to 2026-06-30.

Columns: `DATE` (last day of the month), then the
[filing-count columns](#filing-count-columns). `BCHAP_12` is `NA` from
2018-07-31; `CHAP_9`, `CHAP_15`, `TOTAL_OTHER` and `TOTAL_BCHAP_OTHER` are `NA`
before 2018-07-31. The three months of a quarter add up to that quarter in
`national_quarterly_all.csv`.

## District files

### `district_quarterly.csv`

One row per district and quarter: chapter 12 filings in the quarter (3-month
period). Quarters ending 1995-12-31 to 2026-06-30, 95 districts in every
quarter.

| Column | Meaning |
|---|---|
| `DATE` | Last day of the quarter. |
| `DISTRICT`, `STATE`, `CIRCUIT` | Court district, state and circuit (see [Conventions](#conventions-used-in-all-files)). |
| `CHAP_12` | Chapter 12 filings. `NA` only for the Arkansas district names in the periods they were not reported (`ARKANSAS` before 2018-09-30; `ARKANSAS EASTERN` and `ARKANSAS WESTERN` from 2018-09-30). |

### `district_quarterly_imputed.csv`

Same as `district_quarterly.csv` but starting with the quarter ending
1987-03-31 (to 2026-06-30), with one extra column.

| Column | Meaning |
|---|---|
| `DATE`, `DISTRICT`, `STATE`, `CIRCUIT`, `CHAP_12` | As in `district_quarterly.csv`. |
| `IMPUTED` | `TRUE` when `CHAP_12` is imputed rather than reported. Every row from 1987-03-31 to 1995-09-30 is imputed, except the `NA` rows for the combined `ARKANSAS` name (`IMPUTED = FALSE`); every later row is reported. |

Before 1995-12-31 U.S. Courts published chapter 12 by district only for
12-month periods. The quarterly values were back-solved from those 12-month
tables (method in
[0-data/uscourts/archived/README.md](../0-data/uscourts/archived/README.md)),
so they are estimates and can be fractional (164 rows are). `NA` has the same
Arkansas meaning as above; the combined `ARKANSAS` name is `NA` from
1987-03-31 to 2018-06-30.

### `district_quarterly_all.csv`

One row per district and quarter: filings for all chapters in the quarter
(3-month period). Quarters ending 2001-03-31 to 2026-06-30.

Columns: `DATE`, `DISTRICT`, `STATE`, `CIRCUIT`, then the
[filing-count columns](#filing-count-columns). `NA` pattern as in
`national_quarterly_all.csv`. Rows are only present when the district reported
a total for the quarter, so the Arkansas names have no rows (rather than `NA`
rows) in the periods they were not reported: `ARKANSAS EASTERN` and
`ARKANSAS WESTERN` 2001-03-31 to 2018-06-30, `ARKANSAS` 2018-09-30 onward.
The districts add up to the national file.

### `district_monthly.csv`

One row per district and month: filings for all chapters in the month (1-month
period). Months ending 2013-01-31 to 2026-06-30.

Columns: `DATE`, `DISTRICT`, `STATE`, `CIRCUIT`, then the
[filing-count columns](#filing-count-columns). `NA` pattern as in
`national_monthly.csv`. Arkansas as in `district_quarterly_all.csv`, with the
change at 2018-07-31 (`ARKANSAS EASTERN` / `WESTERN` 2013-01-31 to 2018-06-30,
`ARKANSAS` from 2018-07-31).

## County files

Both county files have one row per county and date, for every county in
every date (3,255 counties). Counts are **12-month periods ending on `DATE`**,
by the county of residence of the (first) debtor, which may differ from where
a business operates. A county that appears in several court districts is
summed over them.

| Column | Meaning |
|---|---|
| `DATE` | Last day of the 12-month period. |
| `FIPS` | County FIPS code (state + county). **Stored as a number, so leading zeros are dropped**: Autauga County, Alabama is `1001`, not `01001`. Pad to 5 digits (for example `sprintf("%05d", FIPS)` in R) before joining to other county data. |
| `TOTAL_FILINGS` ... `NBCHAP_13` | The first 15 [filing-count columns](#filing-count-columns) (`TOTAL_FILINGS` to `NBCHAP_13`), over the 12 months. `CHAP_9`, `CHAP_15`, `TOTAL_OTHER` and `TOTAL_BCHAP_OTHER` are not in the county files. |

`NA` in a county file means the county had no row in the source table for
that period: all count columns are then `NA` together. About 40 to 180
counties a year are `NA`. `BCHAP_12` is also `NA` for every county from
2018-09-30 onward. From 2018-09-30 `TOTAL_FILINGS` includes chapters 9 and 15,
which have no column here.

Sources: 1990 to 2003 come from county data shared by Ernie Goss
(calendar years; see [0-data/uscourts/README.md](../0-data/uscourts/README.md));
2008-09-30 onward come from the F-5A tables (`0-data/uscourts/f5a/f5a.csv`).
There are no county data for 2004 to mid-2008.

### `county_annual.csv`

Calendar years: the 12-month periods ending December 31. Dates 1990-12-31 to
2003-12-31 and 2008-12-31 to 2025-12-31.

### `county_12months.csv`

Every available 12-month period: 1990-12-31 to 2003-12-31 (annual, from the
Goss data), then every quarter end from 2008-09-30 to 2026-06-30. Consecutive
rows for the same county overlap by 9 months, so do not add them up.

## FJC case-level files

### `ch12_bankruptcy.csv` and `ch12_bankruptcy_f2008.csv`

One row per bankruptcy case that was chapter 12 at filing, at the latest
report or at closing (`org_chap`, `crnt_chap` or `cl_chap` is 12), from the
Federal Judicial Center
[Integrated Database (IDB)](https://www.fjc.gov/research/idb/bankruptcy-cases-filed-terminated-and-pending-fy-2008-present).
Each case appears once, from its latest snapshot. `ch12_bankruptcy.csv` has
8,991 cases with `start` from 1979-08-15 to 2023-09-28;
`ch12_bankruptcy_f2008.csv` is the subset with `start` after 2007-09-30
(fiscal 2008 onward), 7,472 cases from 2007-10-01 to 2023-09-28. The FJC data
run through fiscal year 2023 (ending 2023-09-30); they are updated separately
from the U.S. Courts files.

Most columns are FJC IDB variables and keep their FJC name and codes; see the
FJC IDB codebook for full code lists. Dollar amounts are in dollars as
reported in the case.

| Column | Meaning |
|---|---|
| `D1CNTY` | County FIPS code of the first debtor. Stored as a number, so leading zeros are dropped (4 digits for states 01 to 09). |
| `INTPTLAT`, `INTPTLONG` | Latitude and longitude of the centre of `D1CNTY` (2015 Census Gazetteer). `NA` when the county did not match. |
| `CASEKEY` | FJC case identifier (with the `BK` prefix removed). Text with leading zeros; read it as text. |
| `start_year` | Calendar year of `start`. |
| `FILEFY` | FJC fiscal year of filing. It can differ from the fiscal year of `start` (277 cases) because `start` uses the original filing date for reopened or transferred cases. |
| `D1ZIP` | ZIP code of the first debtor as given by FJC, mostly 9 digits (ZIP+4, often ending `0000`). Text with leading zeros. |
| `DISTRICT_NS` | Court district abbreviation (for example `DE`, `FLN`). |
| `NOB` | FJC nature-of-business code (for example `n`, `f`, `z`). See the FJC codebook. |
| `debt_limit` | Intended to be the chapter 12 debt limit in effect at filing, in dollars. **Currently 1,500,000 in every row; see the note below.** |
| `result` | Outcome grouped from the FJC disposition code of the first debtor: `discharge`, `dismiss`, `transfer`, `withheld` or `other`. `NA` for cases still open at the end of the data. |
| `PRFILE` | Prior filing by the debtor (`Y`/`N`). |
| `D1FPRSE`, `D2FPRSE` | First / second debtor filed pro se, without a lawyer (`y`/`n`). `D2FPRSE` is `NA` when there is no second debtor. |
| `JOINT` | Joint petition (`y`/`n`). |
| `ECRDTRS` | FJC estimated-number-of-creditors code. See the FJC codebook. |
| `DBTRTYP` | FJC type-of-debtor code (for example `i`, `p`, `u`). See the FJC codebook. |
| `CASETYP` | `v` (voluntary) in every row. |
| `org_chap`, `crnt_chap`, `cl_chap` | Chapter at original filing, currently (latest report) and at closing: `11`, `12` or `13`. Old FJC chapter codes before 2005-10-16 are converted to chapter numbers. `cl_chap` is `NA` for open cases. |
| `SEQ` | FJC sequence number: how many times the case has been reopened (0 = never). |
| `start` | Filing date: the original filing date for split, transferred or reopened cases, otherwise the filing date. |
| `close` | Closing date. **For cases still open, set to the end of the last fiscal year in the data (2023-09-30).** |
| `closed` | `TRUE` in every row; see the note below. Use `result` or `cl_chap` (`NA` = open) instead. |
| `duration`, `duration_day` | `close - start`, in days. |
| `duration_weeks` | The same in weeks (fractional). |
| `duration_months` | Number of calendar months between `start` and `close`. |
| `assets` | Total assets (FJC `TOTASSTS`), dollars. |
| `real_property`, `personal_property` | Real and personal property (`REALPROP`, `PERSPROP`), dollars. |
| `liabilities` | Total liabilities (`TOTLBLTS`), dollars. |
| `secured` | Secured claims (`SECURED`), dollars. |
| `unsecured1`, `unsecured2` | Unsecured priority and unsecured non-priority claims (`UNSECPR`, `UNSECNPR`), dollars. |
| `debts`, `discharged`, `not_discharged` | Total debts, discharged debts and debts not discharged (`TOTDBT`, `DSCHRGD`, `NDSCHRGD`), dollars. |
| `income_average`, `income_current` | Average and current monthly income (`AVGMNTHI`, `CNTMNTHI`), dollars per month. |
| `expenses_average` | Average monthly expenses (`AVGMNTHE`), dollars per month. |
| `zip` | First 5 digits of `D1ZIP` (text, leading zeros kept). |
| `latitude`, `longitude` | Location of `zip` from the `zipcodeR` package. `NA` when the ZIP did not match. |
| `lat`, `long` | `latitude` / `longitude`, or the county centre (`INTPTLAT` / `INTPTLONG`) when the ZIP did not match. |

`NA` in the financial and debtor columns means FJC did not report the value
for that case. Many cases have `NA` for `debts`, `discharged` and the income
columns.

**Known problems in these two files (not yet fixed):**

- `debt_limit` is 1,500,000 in every row, including cases filed after 2005
  when the limit was higher. The code compares the filing date with the
  cut-off dates before converting it from text to a date, so the comparison
  is wrong. Do not use this column; the limits over time are in the
  [FAQ](../FAQ.md).
- `closed` is `TRUE` in every row because it is computed over the whole file,
  not per case.

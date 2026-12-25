# Data dictionary for `1-tidy/bankruptcy/`

This file describes every CSV in [bankruptcy/](bankruptcy/): what one row is,
the period it covers, and what each column means. Coverage dates were computed
from the files as of the latest data update (U.S. Courts data through
2026-09-30; FJC case data through fiscal year 2026). See
[CHANGELOG.md](../CHANGELOG.md) for corrections to these files.

## Conventions used in all files

- **Counts are numbers of bankruptcy cases filed** in the period, as reported
  by the Administrative Office of the U.S. Courts (tables F-2 and F-5A). They
  are not people or dollars.
- **`NA` (a blank cell) means "not reported", never zero.** A `0` means zero
  filings were reported. Common reasons for `NA`: the source table format did
  not have that column at the time, a district was reported under a different
  name in that period (Arkansas, below), or a county had no row in the source
  table for that period (in the county files this most likely means zero
  filings; see [County files](#county-files)).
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
- **Chapter 12 starts in late 1986.** It took effect on 1986-11-26. The
  chapter 12 series start with the quarter ending 1987-03-31 (or later). The
  combined F-2 three-month file (`0-data/uscourts/f2_three/f2_three.csv`) has
  rows dated 1986-12-31, but they hold no chapter 12 values (no district has a
  reported or imputed value), so there is no separate value for that quarter:
  its filings are folded into the 1987-03-31 quarter.
  See [`national_annual.csv`](#national_annualcsv).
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
  quarter, median about 20), because the older tables did not list the
  remaining chapters separately. The difference is chapters 9 and 15 (and
  section 304 cases, which chapter 15 replaced in October 2005): from
  2018-09-30, when the tables report them, the national difference is exactly
  `CHAP_9 + CHAP_15` in every quarter (median 36). In the national quarterly file `CHAP_12` equals `BCHAP_12` in
  every quarter before 2018-09-30: chapter 12 filings were all counted as
  business filings.
- **`BCHAP_12` is `NA` from 2018-09-30 (monthly: 2018-07-31) onward**, because
  U.S. Courts stopped splitting chapter 12 into business and non-business
  filings. Use `CHAP_12` for chapter 12 in those periods.

## National files

### `national_annual.csv`

One row per year, national chapter 12 filings for both the calendar year and
the fiscal year with that number. Years 1987 to the
current year. Built by adding up the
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

- **Partial years.** The current calendar and fiscal years can have fewer
  than 4 quarters. Fiscal 1987 has 3 because chapter
  12 took effect on 1986-11-26 and the quarterly series starts with the quarter
  ending 1987-03-31: there is no value for the quarter ending 1986-12-31 (see
  [Conventions](#conventions-used-in-all-files)). Before 1995-12-31 the
  quarters are imputed from twelve-month F-2 tables (below), so the roughly
  five weeks of filings from 1986-11-26 to 1986-12-31 have no quarter of their
  own: the back-solving method folds them into the 1987-03-31 quarter, which
  equals the twelve-month total ending 1987-03-31 (see
  [`0-data/uscourts/archived/README.md`](../0-data/uscourts/archived/README.md#backsolving-quarterly-data)).
  So fiscal 1987 still covers every chapter 12 filing of that fiscal year,
  even though it has only 3 quarters and `COMPLETE_FISCAL` is `FALSE`, and
  calendar 1987 includes the 1986 filings. Calendar 1986 has no row. Their `COMPLETE` / `COMPLETE_FISCAL` is `FALSE`. Do not
  compare an incomplete year with full years.
- **Imputed years.** All quarters before 1995-12-31 are imputed (calendar
  1987 to 1995 and fiscal 1987 to 1995; calendar 1995 has 3 imputed quarters).
  They were back-solved from the twelve-month F-2 tables (method in
  [0-data/uscourts/archived/README.md](../0-data/uscourts/archived/README.md)).
  Imputed totals can be fractional, for example 6535.5 in calendar 1987.
- No column is `NA` in this file.

### `national_quarterly.csv`

One row per quarter: national chapter 12 filings in the quarter (3-month
period). Quarters ending 1995-12-31 to the latest, no imputed values.

| Column | Meaning |
|---|---|
| `DATE` | Last day of the quarter. |
| `CHAP_12` | Chapter 12 filings in the quarter, summed over districts. |

### `national_quarterly_all.csv`

One row per quarter: national filings for all chapters in the quarter (3-month
period). Quarters ending 2001-03-31 to the latest.

Columns: `DATE` (last day of the quarter), then the
[filing-count columns](#filing-count-columns). `BCHAP_12` is `NA` from
2018-09-30; `CHAP_9`, `CHAP_15`, `TOTAL_OTHER` and `TOTAL_BCHAP_OTHER` are `NA`
before 2018-09-30.

### `national_monthly.csv`

One row per month: national filings for all chapters in the month (1-month
period). Months ending 2007-01-31 to the latest. 2007 to 2012 come from PACER
copies of the same F-2 table, later months from the U.S. Courts website.

Columns: `DATE` (last day of the month), then the
[filing-count columns](#filing-count-columns). `BCHAP_12` is `NA` from
2018-07-31; `CHAP_9`, `CHAP_15`, `TOTAL_OTHER` and `TOTAL_BCHAP_OTHER` are `NA`
before 2018-07-31. The three months of a quarter add up to that quarter in
`national_quarterly_all.csv`.

## District files

### `district_quarterly.csv`

One row per district and quarter: chapter 12 filings in the quarter (3-month
period). Quarters ending 1995-12-31 to the latest, 95 districts in every
quarter.

| Column | Meaning |
|---|---|
| `DATE` | Last day of the quarter. |
| `DISTRICT`, `STATE`, `CIRCUIT` | Court district, state and circuit (see [Conventions](#conventions-used-in-all-files)). |
| `CHAP_12` | Chapter 12 filings. `NA` only for the Arkansas district names in the periods they were not reported (`ARKANSAS` before 2018-09-30; `ARKANSAS EASTERN` and `ARKANSAS WESTERN` from 2018-09-30). |

### `district_quarterly_imputed.csv`

Same as `district_quarterly.csv` but starting with the quarter ending
1987-03-31 (to the latest), with one extra column. It starts at 1987-03-31
because there is no chapter 12 value for the quarter ending 1986-12-31 (see
[Conventions](#conventions-used-in-all-files)).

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
(3-month period). Quarters ending 2001-03-31 to the latest.

Columns: `DATE`, `DISTRICT`, `STATE`, `CIRCUIT`, then the
[filing-count columns](#filing-count-columns). `NA` pattern as in
`national_quarterly_all.csv`. Rows are only present when the district reported
a total for the quarter, so the Arkansas names have no rows (rather than `NA`
rows) in the periods they were not reported: `ARKANSAS EASTERN` and
`ARKANSAS WESTERN` 2001-03-31 to 2018-06-30, `ARKANSAS` 2018-09-30 onward.
The districts add up to the national file.

### `district_monthly.csv`

One row per district and month: filings for all chapters in the month (1-month
period). Months ending 2007-01-31 to the latest. 2007 to 2012 come from PACER
copies of the same F-2 table, later months from the U.S. Courts website.

Columns: `DATE`, `DISTRICT`, `STATE`, `CIRCUIT`, then the
[filing-count columns](#filing-count-columns). `NA` pattern as in
`national_monthly.csv`. Arkansas as in `district_quarterly_all.csv`, with the
change at 2018-07-31 (`ARKANSAS EASTERN` / `WESTERN` 2007-01-31 to 2018-06-30,
`ARKANSAS` from 2018-07-31).

## County files

Both county files have one row per county and date, for every county in
every date (3,256 counties). Counts are **12-month periods ending on `DATE`**,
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
counties a year are `NA`. **A county with no row most likely had zero
filings**: the U.S. Courts F-5A table appears to list only counties with
filings. The files still keep these as `NA`, following the rule that `NA`
means "not reported in the source table". The evidence:

- Since 2013, the 409 counties that are `NA` in at least one period are small:
  their median 12-month `TOTAL_FILINGS` when reported is 2, against 60 for the
  2,847 counties that are never `NA`.
- FIPS 51515 (Bedford city, Virginia) merged into Bedford County in 2013. Its
  reported filings fall from about 20 a year in 2013 to 2 by 2016-03-31, and
  it is `NA` from 2016-06-30 on.

Set these `NA`s to zero only if that assumption suits your use. One
exception: for the four FJC-based dates (below), the build drops a county when
it had no FJC filings in the last quarter of the 12 months, so there `NA` means
zero filings in that quarter, and the 12-month count may be above zero. `BCHAP_12` is also `NA` for every county from
2018-09-30 onward. From 2018-09-30 `TOTAL_FILINGS` includes chapters 9 and 15,
which have no column here.

Sources (all via `0-data/uscourts/f5a/f5a.csv`, built by
`0-data/0-uscourts-f5a.R`, apart from the Goss data):

| Dates | Source |
|---|---|
| 1990-12-31 to 2003-12-31, except 1998 | County data shared by Ernie Goss (calendar years; see [0-data/uscourts/README.md](../0-data/uscourts/README.md)). |
| 1998-12-31; 2004-12-31 to 2008-12-31 (calendar years); 2009-09-30; 2010-03-31 to 2012-12-31 (every quarter) | U.S. Courts F-5A tables from PACER (`0-data/uscourts/f5a/pacer_counties.zip`). The 1998 table matches the Goss data exactly. |
| 2015-03-31, 2015-06-30, 2015-09-30 | FJC case counts, made the same way as in the next row, because the published F-5A tables are wrong (see below). |
| 2008-09-30, 2009-03-31, 2009-06-30, 2009-12-31 | Rolling 12-month sums of FJC IDB case counts by debtor county (`0-data/fjc/IDB/f5a_quarterly.csv`), because there is no F-5A table for these dates. |
| 2013-03-31 onward | U.S. Courts F-5A tables from the website, one per quarter. |

The FJC case counts include closed cases. FJC publishes one snapshot per fiscal
year, with every case filed or closed during that year and every case still open
at its end, so a case that opened and closed within the year is in it. Each case
is counted once, in the fiscal year it was filed. This works only for filings
from 2007-10-01 on, when the snapshots start (see
[Which cases are included](#which-cases-are-included)), so FJC counts cannot fill
the missing dates before 2008-09-30.

How the sources compare with the national F-2 totals (four quarters added up),
summed over all counties:

- F-5A tables, 2004 to 2014: within 0.2% for total filings, except 2006-12-31
  (0.6% low). Chapter 12 is within 0.6%, except 2006-12-31 (348 against 354)
  and 2007-12-31 (376 against 364). The two tables are published separately
  and revised at different times.
- The four FJC-based dates: 0.2% to 0.3% high for total filings and up to 0.6%
  high for chapter 12.
- Where both FJC counts and an F-5A table exist, their totals are within 0.3%
  of each other. From 2013 on, apart from three dates in 2015 (below), 97% or more
  of counties agree to within 5% or one filing on each date.

In the 2008-12-31 table the county rows add up to 14 filings less than its own
total (12 in Minnesota, 2 in North Carolina Middle).

**Published tables not used: 2015-03-31, 2015-06-30 and 2015-09-30.** On these
three dates the published F-5A tables credit about 5%, 5% and 2% of all filings
to the wrong counties, so `county_12months.csv` has FJC case counts instead.
For example, the published totals for Stanislaus County, CA (6099) go 1,514,
3,665, 3,138, 1,706, 1,121 over the five quarters from 2014-12-31 to
2015-12-31. FJC case counts go 1,514, 1,379, 1,242, 1,136, 1,121. The U.S.
Courts Excel and PDF files have the same numbers, so this is not a parsing
error. National totals change by 0.1% or less. `county_annual.csv` does not
have these dates.

### `county_annual.csv`

Calendar years: the 12-month periods ending December 31, every year from
1990-12-31 to the latest.

### `county_12months.csv`

Every available 12-month period: each year end from 1990-12-31 to 2007-12-31,
then every quarter end from 2008-09-30 to the latest. Consecutive quarterly
rows for the same county overlap by 9 months, so do not add them up.

## FJC case-level files

### `ch12_bankruptcy.csv` and `ch12_bankruptcy_f2008.csv`

One row per bankruptcy case that was chapter 12 at filing, at the latest
report or at closing (`org_chap`, `crnt_chap` or `cl_chap` is 12), from the
Federal Judicial Center
[Integrated Database (IDB)](https://www.fjc.gov/research/idb/bankruptcy-cases-filed-terminated-and-pending-fy-2008-present).
Each case appears once, from its latest snapshot. `ch12_bankruptcy.csv` has
9,730 cases with `start` from 1979-08-15 to 2026-09-29;
`ch12_bankruptcy_f2008.csv` is the subset with `start` after 2007-09-30
(fiscal 2008 onward), 8,237 cases from 2007-10-01 to 2026-09-29. The FJC data
run through fiscal year 2026 (ending 2026-09-30); they are updated separately
from the U.S. Courts files.

#### Which cases are included

The FJC snapshots start with fiscal year 2008. Each one has every case filed or
closed during the fiscal year, or still open at its end.

- **Filed from 2007-10-01 on:** all cases, open or closed. For each fiscal year
  from 2008 to 2026, the number filed as chapter 12 is within 6% of the U.S.
  Courts count.
- **Filed before 2007-10-01:** only cases that were still open on that date, or
  were reopened later. Cases closed before then are missing, more of them the
  further back you go:

| Fiscal year filed | Chapter 12 filings in this file | U.S. Courts count | Share |
|---|---|---|---|
| 1998 | 8 | 873 | 1% |
| 2000 | 30 | 543 | 6% |
| 2003 | 212 | 694 | 31% |
| 2005 | 219 | 362 | 60% |
| 2007 | 344 | 361 | 95% |

(Cases with `org_chap` 12, by the fiscal year of `start`, against
`CHAP_12_FISCAL` in `national_annual.csv`.)

So do not use `ch12_bankruptcy.csv` to count filings before fiscal 2008, or to
study how those older cases ended or how long they took: the ones in the file
are mostly those that took longest. Use `ch12_bankruptcy_f2008.csv` for that,
and the national and district files for older counts.

#### Columns

Most columns are FJC IDB variables and keep their FJC name and codes. Code
meanings below are from the FJC codebook, *Bankruptcy Petition NewSTATS
Snapshots Database (BPNS) Codebook*, February 2023 (file "rev 02282023"),
linked from the IDB page above:
<https://www.fjc.gov/sites/default/files/idb/codebooks/Bankruptcy%20IDB%20Online%20Codebook%20rev%2002282023.pdf>.
Several codes changed over time; the codebook gives separate code lists for
cases filed before April 1991, April 1991 to about 2006-10-16, and from
2006-10-17 (when courts moved to CM/ECF 3.1). The lists below follow the
original filing date (`start`). Values marked "not in the codebook" appear in
the data but the codebook does not define them for that period.

| Column | Meaning |
|---|---|
| `D1CNTY` | County of residence of the first-listed debtor, as a 5-digit FIPS code (2 state + 3 county digits; codebook). `88888` = outside home state, `99999` = outside the U.S. (14 cases together). **Text with leading zeros**: 1,319 cases start with `0` (states 01 to 09), for example `01089`. Read it as text; as a number the zero is lost. The county files store `FIPS` as a number without the zero, so convert one of them before joining. |
| `INTPTLAT`, `INTPTLONG` | Latitude and longitude of the centre of `D1CNTY` (2015 Census Gazetteer). `NA` when the county did not match. |
| `CASEKEY` | FJC case identifier (with the `BK` prefix removed). Text with leading zeros; read it as text. |
| `start_year` | Calendar year of `start`. |
| `FILEFY` | FJC fiscal year of filing. It can differ from the fiscal year of `start` (310 cases) because `start` uses the original filing date for reopened or transferred cases. |
| `D1ZIP` | ZIP code of the first debtor as given by FJC, mostly 9 digits (ZIP+4, often ending `0000`). Text with leading zeros. |
| `DISTRICT_NS` | Court district abbreviation (for example `DE`, `FLN`). |
| `NOB` | Nature of business, for business bankruptcies only (codebook). From 2006-10-17: `s` stockbroker, `c` commodity broker, `b` clearing bank, `x` railroad, `r` single asset real estate, `h` health care business, `n` non-profit organization, `o` other, blank (`NA`) consumer debt; a trailing `t` marked tax-exempt before January 2011. April 1991 to 2006-10-16: `1` farming, `2` professional, `3` retail/wholesale, `4` transportation, `5` manufacturing/mining, `6` construction, `7` real estate, `8` other business, `9` stockbroker or commodity broker, `0` railroad/non-business/no category, `Z` out of range, blank missing (before April 1991 the same without `9`, plus `X` not collected). The codebook says the field was not required June 1998 to 2006-10-16, and lists `!`, `?`, `f`, `p`, `m`, `t`, `u`, `w` as unexplained values in older cases. **Caution:** 8,515 of the 8,578 cases filed from 2006-10-17 have `n`, which the codebook defines as non-profit organization; that is implausible for chapter 12 debtors, and the codebook does not explain it. Lower-case `z` (444 older cases) may be the codebook's `Z` (out of range); the codebook does not say. |
| `debt_limit` | Chapter 12 debt limit for family farmers in effect on `start`, in dollars, from `0-data/ch12_debt_limits.csv` (1,500,000 in 1986 to 12,562,250 from 2025-04-01). `NA` for the 4 cases that started before chapter 12 existed (1986-11-26). Family fishermen have a lower limit, which is not in this column. |
| `result` | Outcome grouped from the FJC disposition code of the first debtor: `discharge`, `dismiss`, `transfer`, `withheld` or `other`. `open` for the 1,100 cases still open at the end of the data. Never missing. |
| `PRFILE` | Whether the debtors filed a bankruptcy case in the previous 8 years, as reported on the petition (codebook: `y`/`n`; these files have upper case `Y`/`N`). `NA` = not reported. |
| `D1FPRSE`, `D2FPRSE` | Whether the first / second listed debtor was pro se (not represented by an attorney) as of the latest record: `y` pro se, `n` not pro se (codebook). Before the separate debtor 2 field (2006-10-17), a single case-level value was stored in `D1FPRSE`, `y` meaning at least one debtor was pro se. `D2FPRSE` is `NA` when there is no second debtor. |
| `JOINT` | `y` joint petition (by spouses), `n` individual petition (codebook). The codebook notes it is not generally updated in the original case when a case is split. |
| `ECRDTRS` | Estimated number of creditors at filing, as a range code (codebook). From 2006-10-17: `A` 1-49, `B` 50-99, `C` 100-199, `D` 200-999, `E` 1,000-5,000, `F` 5,001-10,000, `G` 10,001-25,000, `H` 25,001-50,000, `I` 50,001-100,000, `J` over 100,000, `0` no category checked. April 1991 to 2006-10-16: `1` 1-15, `2` 16-49, `3` 50-99, `4` 100-199, `5` 200-999, `6` 1,000 or more, `0` no category. Before April 1991: `1` 1-15, `2` 16-49, `3` 50-99, `4` 100-999, `5` 1,000 or more, `0` no category, `X` not collected in this format. The letter codes also appear in 331 cases with an original filing date before 2006-10-17 (for example reopened or converted cases), so read the code by its letter or digit rather than by `start` alone. |
| `DBTRTYP` | Legal form of the debtor (codebook). From 2006-10-17: `i` individual, `p` partnership, `u` corporation (publicly or closely held), LLP or LLC, `n` other, `!` missing. Older cases use digit codes, for example `0` non-business filing/no category checked and `6` other (June 1998 to 2006-10-16), and `X` (not collected before 1991, railroad June 1998 to 2006). `?` = missing. The letter codes also appear in many older cases (1,137 cases filed before 2006-10-17). |
| `CASETYP` | `v` voluntary, `i` involuntary petition (codebook). Every row here is `v`; chapter 12 cases can only be voluntary. |
| `org_chap`, `crnt_chap`, `cl_chap` | Chapter at original filing, currently (latest report) and at closing: `7`, `11`, `12` or `13`, as FJC recorded it. A case is in the file if any of the three is `12`. `cl_chap` is `NA` for open cases. |
| `SEQ` | Whether the case is an original filing or a reopening (codebook): `0` original, `1` first reopen, `2` second reopen, and so on to `9`. `!` is an invalid value (1 case here; the codebook notes such values in several extracts). |
| `start` | Filing date: the original filing date for split, transferred or reopened cases, otherwise the filing date. |
| `close` | Closing date. **For cases still open, set to the end of the last fiscal year in the data (2026-09-30).** |
| `closed` | `TRUE` if the case has a closing date, `FALSE` if it was still open at the end of the data (1,100 cases). |
| `duration`, `duration_day` | `close - start`, in days. |
| `duration_weeks` | The same in weeks (fractional). |
| `duration_months` | Number of calendar months between `start` and `close`. |
| `assets` | Total assets (FJC `TOTASSTS`): real property (Schedule A) plus personal property (Schedule B), from the Summary of Schedules. |
| `real_property`, `personal_property` | Real property from Schedule A (`REALPROP`) and personal property from Schedule B (`PERSPROP`). |
| `liabilities` | Total liabilities (`TOTLBLTS`): secured (Schedule D) + unsecured priority (Schedule E) + unsecured non-priority (Schedule F) claims, with missing parts counted as zero. |
| `secured` | Secured claims, Schedule D (`SECURED`). |
| `unsecured1`, `unsecured2` | Unsecured priority claims, Schedule E (`UNSECPR`), and unsecured non-priority claims, Schedule F (`UNSECNPR`). |
| `debts` | Total debt (`TOTDBT`) = `discharged` + `not_discharged`. Missing when `not_discharged` is missing. It can differ from `liabilities` because missing parts count as missing here, not zero. |
| `discharged` | Debt presumptively discharged (`DSCHRGD`): secured + unsecured priority + unsecured non-priority claims minus non-dischargeable debt, missing if any part is missing. Based on assumptions set out in BAPCPA; **not** the actual amount discharged in the case. |
| `not_discharged` | Predominantly non-dischargeable debt from Schedules E and F (`NDSCHRGD`): domestic support, taxes owed to governments, student loans, pension obligations and similar. |
| `income_current` | Current monthly income (`CNTMNTHI`) from the means-test form (22A, 22B or 22C, for chapters 7, 11 and 13). |
| `income_average` | Average monthly income from Schedule I (`AVGMNTHI`). |
| `expenses_average` | Average monthly expenses from Schedule J (`AVGMNTHE`). |
| `zip` | First 5 digits of `D1ZIP` (text, leading zeros kept). |
| `latitude`, `longitude` | Location of `zip` from the `zipcodeR` package. `NA` when the ZIP did not match. |
| `lat`, `long` | `latitude` / `longitude`, or the county centre (`INTPTLAT` / `INTPTLONG`) when the ZIP did not match. |

Notes on the money columns, from the codebook: the values are provided by
the debtors and not validated by the courts; they reflect the case record at
the time of the snapshot, so may include amended schedules; and BAPCPA
requires them only for individual debtors with mainly consumer debts, so
they are often missing for chapter 12 cases. The codebook does not state the unit; the
values read as whole dollars (monthly amounts for the income and expense
columns). The codebook does not say which form chapter 12 debtors use for
current monthly income.

`NA` in the financial and debtor columns means FJC did not report the value
for that case. Many cases have `NA` for `debts`, `discharged` and the income
columns (for example `income_current` in 5,257 of 9,730 cases).

**Unlikely amounts.** Amounts are as FJC published them and some look like
errors in the filing. Case `11268178156200` has liabilities of $1,886,356,961
against assets of $922,142, and case `113G1191018700` has $320,080,689 against
$1,542,902. Check for outliers before adding up or averaging the money columns.

# F-5A 

[f5a.csv](f5a.csv)

Keep in mind that these values are for the 12-month period preceding the date.

## Sources

| 12 months ending | source |
|---|---|
| 1998-12-31, 2004-12-31 to 2008-12-31 (each year), 2009-09-30, 2010-03-31 to 2012-12-31 (each quarter) | F-5A tables from PACER, in [pacer_counties.zip](pacer_counties.zip). The U.S. Courts website does not have them, so the zip file is kept in git. |
| 2008-09-30, 2009-03-31, 2009-06-30, 2009-12-31 | Counted from the FJC case data, because there is no F-5A table for these dates. |
| 2015-03-31, 2015-06-30, 2015-09-30 | Counted from the FJC case data, because the published tables have many filings in the wrong counties. |
| 2013-03-31 onward (each other quarter) | F-5A tables from the U.S. Courts website, downloaded by `0-data/0-uscourts-data.R`. |

Notes on the PACER files:

- `f5a_2009_09_30.xls` was first named `f5a_2009_12_31.xls`. Its title and totals are for the 12 months ending September 30, 2009, so it was renamed in the zip file.
- The county rows of 2008-12-31 add up to 14 filings less than the table's own total: 12 in Minnesota and 2 in North Carolina Middle.

## Tables in PACER

Go to: https://pcl-legacy.uscourts.gov/statistics then select the "U.S. Bankruptcy F-5a" menu.

# F-2 One Month

[f2_one.csv](f2_one.csv): monthly filings by district since 2007-01-31.

- 2007-01-31 to 2012-12-31 come from [pacer_monthly.zip](pacer_monthly.zip): 72 F-2 tables, one per month, downloaded from PACER. The U.S. Courts website does not have them, so the zip file is kept in git.
- 2013-01-31 onward come from the quarterly files on the U.S. Courts website, which hold three monthly tables each. `0-data/0-uscourts-data.R` downloads them.

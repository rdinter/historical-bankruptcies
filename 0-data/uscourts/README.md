# USCourts Data

Data here comes from what has generally been titled the Administrative Office of the U.S. Courts. Some data are from the current for of the website at [USCourts.gov](http://www.uscourts.gov/). Others are from the [archived version](http://www.archive.org) of the website. And finally, some generous academics have shared data with us for certain files.

The original tables (PDF and Excel) are mostly not in this repository. They are in the [raw-2026-q3 release](https://github.com/rdinter/historical-bankruptcies/releases/tag/raw-2026-q3), one zip per folder; unzip them in the repository root to put the files back. The scripts read the parsed `.csv` files, the PACER zips and the Goss files, which are all here.

The folders have the following important information:

- [archived](archived/README.html) - various data from previous iterations of the website. Also includes generous information from [Ernie Goss](https://business.creighton.edu/faculty-directory-profile/217/ernest-goss) for the county level data on bankruptcies from 1990 through 2003. Data represent the 12 month period ending on December 31st of each year.
- [f2](f2) - pretty empty because it overlaps the data from quarterly level data of f2 reports.
- [f2_judicial](f2_judicial) - the government fiscal year ends on 30 September and that is how these data are structured. These are the values at the district level for the previous 12 months.
- [f2_one](f2_one) - monthly level district values for bankruptcies since 2007-01-31. 2007 to 2012 come from PACER files (`pacer_monthly.zip`), 2013 onward from the U.S. Courts website.
- [f2_three](f2_three) - quarterly level district values for bankruptcies since 2001-03-31.
- [f5a](f5a) - quarterly level filings for the origin counties within each district. This implies that the filing level is the residence of the filer, but they may or may not be filing for the same district. Published tables from the U.S. Courts website start at 2013-03-31; `pacer_counties.zip` has older ones from PACER, for 1998 and 2004 to 2012. The [f5a README](f5a/README.md) lists the source of each date. The archived section covers 1990 to 2003.
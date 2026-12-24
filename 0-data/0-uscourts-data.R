# Downloading files from uscourts.gov on bankruptcy, the tables we want are:
#  f2, f2_judicial, f2_one, f2_three, and f5a

# ---- start --------------------------------------------------------------

source("R/download.R")
source("R/fetch-table.R")

# Each table is at
#  https://www.uscourts.gov/data-news/data-tables/<YYYY/MM/DD>/<slug>
#  and each file is saved as
#  0-data/uscourts/<prefix>/raw/<prefix>_YYYY_MM_DD.<ext>
#  (see R/fetch-table.R). Before the site was reorganised the pages were at
#  https://www.uscourts.gov/statistics/table/<table>/<group>/<YYYY/MM/DD>

# ---- f2 -----------------------------------------------------------------

# https://www.uscourts.gov/data-table-numbers/f-2

# f2 tables are at the district level and produced every quarter from
#  March 2001 onward. Each observations is for the 12-month period prior, so
#  while these are produced quarterly they are NOT quarterly data.

fetch_table("bankruptcy-filings/f-2", quarter_ends(2001), "f2",
            "0-data/uscourts/f2")

# ---- f2_judicial --------------------------------------------------------

# F-2 Tables, start in 1997 for September annually until 31 March 2001 then
#  it is quarterly. Each data file is the 12-months prior number of filings.
#  They start off as pdfs, then they are xls. There's a subset called
#  "Judicial Business" which appear to be the Stam and Dixon data. It's every
#  September 30th and details previous 12-months.

# Something kind of new?
# https://www.uscourts.gov/data-news/data-tables/2024/12/31/statistical-tables-federal-judiciary/f-2

fetch_table("judicial-business/f-2",
            paste0(1997:format(Sys.Date(), "%Y"), "/09/30"),
            "f2_judicial", "0-data/uscourts/f2_judicial")

# ---- f2_one -------------------------------------------------------------

# Monthly level data on bankruptcy filings begin on 31 March 2013. They appear
#  to always have a pdf, then mostly xls with at least one xlsx

fetch_table("bankruptcy-filings/f-2-one-month", quarter_ends(2013), "f2_one",
            "0-data/uscourts/f2_one")

# ---- f2_three -----------------------------------------------------------

# Quarterly (three-month) filings by district, from 31 March 2001.

fetch_table("bankruptcy-filings/f-2-three-months", quarter_ends(2001),
            "f2_three", "0-data/uscourts/f2_three")

# ---- f5a ----------------------------------------------------------------

# US Courts has county level observations for filings beginning in March 2013
#  there's a bit of conflict around what the FIPS mean
#  https://www.uscourts.gov/data-table-numbers/f-5a

fetch_table("bankruptcy-filings/f-5a", quarter_ends(2013), "f5a",
            "0-data/uscourts/f5a")

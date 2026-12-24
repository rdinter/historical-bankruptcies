# Robert Dinterman

# NOTE: ORGFLDT only applies to cases that were split, transferred or reopened
#  SEQ indicates how many times the case has been opened/reopened

# These dollar limits do sound arbitrary, and to some extent they are, simply 
#  reflecting a Congressional compromise going back 34 years to the original
#  passage of the Bankruptcy Code in 1978. The limits back then were only
#  $100,000 unsecured debt and $350,000 secured debt. These didn’t change until
#  more than doubling in 1994 to $250,000 and $750,000, respectively, with
#  inflationary increases every three years thereafter. The current amounts
#  have been in effect since April 1, 2010 and will change again on
#  April 1, 2013.
# https://wassonthornhill.com/the-chapter-13-debt-limits/

# ---- start --------------------------------------------------------------

library("lubridate")
library("stringr")
library("tidyverse")
library("zipcodeR")

source("R/fjc.R")

# zipcode <- read_rds("0-data/zipcodes/zip_codes.rds") %>% 
#   select(zip, latitude, longitude) %>% 
#   mutate(zip = as.character(zip))

zipcode <- zipcodeR::zip_code_db %>% 
  select(zip = zipcode, latitude = lat, longitude = lng) %>% 
  mutate(zip = as.character(zip))


meann <- function(x) mean(x, na.rm = T)
sumn  <- function(x) sum(x, na.rm = T)
Mode  <- function(x) {
  x  <- na.omit(x)
  ux <- unique(x)
  ux[which.max(tabulate(match(x, ux)))]
}
# instead of the slow group_by method:
first_non <- function(x) x[which(!is.na(x))[1]]
monnb <- function(d) {
  lt <- as.POSIXlt(as.Date(d, origin = "1900-01-01"))
  lt$year*12 + lt$mon 
  } 
# compute a month difference as a difference between two monnb's
mondf <- function(d1, d2) { monnb(d1) - monnb(d2) }
# take it for a spin
mondf(as.Date("2008-01-01"), Sys.Date())

local_dir   <- "1-tidy/bankruptcy"
if (!file.exists(local_dir)) dir.create(local_dir)

# ---- case-level --------------------------------------------------------

# Other variables to consider:
#  # of creditors - ECRDTRS (estimated)
#  pro se - D1FPRSE (filing pro se, first listed debtor)
#  previous filer - PRFILE (prior filing)
#  corporation - DBTRTYP (type of debtor) 
#  involuntary - CASETYP (involuntary versus voluntary)

ch12_limits <- read_ch12_limits()

# One row per case from its latest snapshot, for both the farm and business
#  files. end_fy_date stands in as the close date of cases still open.
case_level <- function(raw, end_fy_date) {
  raw %>% 
    # Dates
    mutate_at(vars(SNAPSHOT, ORGFLDT, FILEDATE, CLOSEDT,
                   D1CHGDT, D2CHGDT, D1FDSPDT, D2FDSPDT),
              ~as.Date(., format = "%m/%d/%Y")) %>% 
    mutate(start = if_else(is.na(ORGFLDT), FILEDATE, ORGFLDT),
           close = if_else(is.na(CLOSEDT), end_fy_date, CLOSEDT),
           start_year = year(start),
           # Family-farmer debt limit in force when the case was first filed
           #  (start, the same date the durations count from). NA for cases
           #  that start before chapter 12 existed.
           debt_limit = ch12_debt_limit(start, ch12_limits)) %>% 
    group_by(CASEKEY) %>% 
    filter(SNAPSHOT == max(SNAPSHOT)) %>% 
    ungroup() %>% 
    mutate(duration = close - start,
           duration_day = difftime(close, start, units = "days"),
           duration_weeks = difftime(close, start, units = "weeks"),
           duration_months = mondf(close, start),
           closed = !is.na(CLOSEDT)) %>% 
    select(CASEKEY, start_year, FILEFY, D1CNTY, D1ZIP, DISTRICT_NS, NOB,
           debt_limit, result, PRFILE, D1FPRSE, JOINT, D2FPRSE, ECRDTRS,
           DBTRTYP, CASETYP, org_chap, crnt_chap, cl_chap, SEQ,
           duration, duration_day, duration_weeks, duration_months,
           start, close,
           closed,
           assets = TOTASSTS,
           real_property = REALPROP,
           personal_property = PERSPROP,
           liabilities = TOTLBLTS,
           secured = SECURED,
           unsecured1 = UNSECPR,
           unsecured2 = UNSECNPR,
           debts = TOTDBT,
           discharged = DSCHRGD,
           not_discharged = NDSCHRGD,
           income_average = AVGMNTHI,
           income_current = CNTMNTHI,
           expenses_average = AVGMNTHE)
}

# ---- ch12 ---------------------------------------------------------------

farm <- read_fjc_raw("0-data/fjc/IDB/raw_ch12s_new.csv")

# Extract out the latest date of a close, convert it to date and use for the
#  open cases.
end_fy_date <- as.Date(paste0(max(farm$CLOSECY, na.rm = T), "-09-30"))

j5 <- case_level(farm, end_fy_date)

county <- read_delim("0-data/shapefiles/raw/2015_Gaz_counties_national.zip",
                     "\t", escape_double = FALSE, trim_ws = TRUE) %>% 
  type_convert()

j6 <- j5 %>% 
  type_convert() %>% 
  mutate(zip = str_sub(D1ZIP, 1, 5),
         D1CNTY = as.character(D1CNTY)) %>% 
  left_join(zipcode)

j7 <- county %>% 
  select(D1CNTY = GEOID, INTPTLAT, INTPTLONG) %>% 
  right_join(j6) %>% 
  mutate(lat = if_else(is.na(latitude), INTPTLAT, latitude),
         long = if_else(is.na(longitude), INTPTLONG, longitude))

write_csv(j7, paste0(local_dir, "/ch12_bankruptcy.csv"))
write_rds(j7, paste0(local_dir, "/ch12_bankruptcy.rds"))

j8 <- filter(j7, start > "2007-09-30")

write_csv(j8, paste0(local_dir, "/ch12_bankruptcy_f2008.csv"))

# ---- business -----------------------------------------------------------

# raw_business_new.csv is not committed (it is large), so this only runs
#  where 0-data/0-fjc-parse.R has been run. Its outputs are not committed
#  either. The chapter 13 debt limits that used to be computed here were never
#  kept in the output, so they were removed.
bus_file <- "0-data/fjc/IDB/raw_business_new.csv"

if (file.exists(bus_file)) {
  bus <- read_fjc_raw(bus_file)

  j5 <- case_level(bus, end_fy_date) %>% 
    type_convert()

  write_csv(j5, paste0(local_dir, "/business_bankruptcy.csv"))
  write_rds(j5, paste0(local_dir, "/business_bankruptcy.rds"))
} else {
  message("Skipping business cases: ", bus_file, " not found. ",
          "Run 0-data/0-fjc-parse.R to create it.")
}

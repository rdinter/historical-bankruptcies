# Data releases

Each quarterly update can be published as a GitHub Release and on Zenodo, where it gets a DOI. The files are everything in [1-tidy/bankruptcy](../1-tidy/bankruptcy), the data dictionary and the changelog. The county data for 1990 to 1997 and 1999 to 2003 are left out, because republishing them has not been cleared.

## Making a release

1. Merge the data update into `main`.
2. Go to Actions > **Release data** > Run workflow, and run it with **draft**. This uploads everything to Zenodo but publishes nothing.
3. Look at the draft under [your uploads](https://zenodo.org/me/uploads) on Zenodo. To start over, delete it there.
4. Run the workflow again with **publish**. It fills the same draft again, publishes it, and makes a GitHub Release with the same files. **A published Zenodo record cannot be deleted.**

Tick **No earlier version is published on this site** for both runs of the very first release, and never after that. Changes made to a draft by hand are overwritten: change `4-zenodo.R` instead. Fill in **Revision** (`r2`) only to release corrected data for a quarter that already has a release.

If a run fails, run it again with the same choices. It does not publish the same version twice. The one exception: if the first release did reach Zenodo, untick **No earlier version**.

## Setup (once)

1. Sign in to [zenodo.org](https://zenodo.org/). ORCID works.
2. Open the [new token page](https://zenodo.org/account/settings/applications/tokens/new/). Give the token a name, tick `deposit:write` and `deposit:actions`, and create it. Copy it right away: it is shown only once.
3. Open this repository's [new secret page](https://github.com/rdinter/historical-bankruptcies/settings/secrets/actions/new). Name the secret `ZENODO_TOKEN`, paste the token and save.

Never put a token in a file, an issue or a pull request. Leave this repository switched off on Zenodo's [GitHub page](https://zenodo.org/account/settings/github/), which would make a second record for each release.

The **sandbox** choice is optional. It publishes on [sandbox.zenodo.org](https://sandbox.zenodo.org), Zenodo's test site, and makes no GitHub Release. It needs a separate account there and its own token, saved as `ZENODO_SANDBOX_TOKEN`. The sandbox's ORCID button uses ORCID's test site, so a normal ORCID account does not work.

## Backup of the raw files

The raw U.S. Courts downloads are not in git. `Rscript 4-release/4-raw.R` zips them, with the scanned and older source files that are, into `4-release/raw` and checks every file. Run it in a folder that has all the downloads (or give that folder as the argument), then attach the zips and `MANIFEST.csv` to a GitHub Release with the tag that the script prints, such as `raw-2026-q3`. They do not go to Zenodo.

To put the files back, unzip them in the repository root.

The backup leaves out the FJC files (8 GB, still on [fjc.gov](https://www.fjc.gov/research/idb)) and the 1990 to 2003 county files in `0-data/uscourts/archived/f5a`, which have not been cleared for republishing.

## Files

- `4-build.R` puts the files together in `files/` (not in git).
- `4-zenodo.R` publishes them on Zenodo. The title, author, license and description are at the top.
- `4-raw.R` makes the raw backup in `raw/` (not in git).

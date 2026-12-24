# Data releases

Each quarterly update can be published as a GitHub Release and on Zenodo, where it gets a DOI. The files are everything in [1-tidy/bankruptcy](../1-tidy/bankruptcy), the data dictionary and the changelog. The county data for 1990 to 1997 and 1999 to 2003 are left out, because republishing them has not been cleared.

## Making a release

1. Merge the data update into `main`.
2. Go to Actions > **Release data** > Run workflow.
3. Run it with **sandbox** first. This is a full trial on [sandbox.zenodo.org](https://sandbox.zenodo.org) and makes no GitHub Release.
4. Look at the sandbox record, then run it with **zenodo**. **A published Zenodo record cannot be deleted.**

Tick **First release** the first time on each site. Fill in **Revision** (`r2`) only to release corrected data for a quarter that already has a release.

If a run fails, run it again with the same choices. It does not publish the same version twice. The one exception: if the first release did reach Zenodo, untick **First release**.

## Setup

Two [Actions secrets](https://docs.github.com/actions/security-guides/using-secrets-in-github-actions) with Zenodo tokens (scopes `deposit:write` and `deposit:actions`): `ZENODO_TOKEN` and `ZENODO_SANDBOX_TOKEN`. Leave the repository switched off in Zenodo's own GitHub settings, which would make a second record for each release.

## Files

- `4-build.R` puts the files together in `files/` (not in git).
- `4-zenodo.R` publishes them on Zenodo. The title, author, license and description are at the top.

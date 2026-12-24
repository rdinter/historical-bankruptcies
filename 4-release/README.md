# Data releases

Each quarterly update can be published as a GitHub Release and on Zenodo, where it gets a DOI. The files are everything in [1-tidy/bankruptcy](../1-tidy/bankruptcy), the data dictionary and the changelog. The county data for 1990 to 1997 and 1999 to 2003 are left out, because republishing them has not been cleared.

## Making a release

1. Merge the data update into `main`.
2. Go to Actions > **Release data** > Run workflow.
3. Run it with **sandbox** first. This is a full trial on [sandbox.zenodo.org](https://sandbox.zenodo.org) and makes no GitHub Release.
4. Look at the sandbox record, then run it with **zenodo**. **A published Zenodo record cannot be deleted.**

Tick **First release** the first time on each site. Fill in **Revision** (`r2`) only to release corrected data for a quarter that already has a release.

If a run fails, run it again with the same choices. It does not publish the same version twice. The one exception: if the first release did reach Zenodo, untick **First release**.

## Setup (once)

The workflow needs two Zenodo tokens: one for the test site (sandbox) and one for the real site. Do the sandbox first; the real one can wait until the trial has worked.

1. Create an account on [sandbox.zenodo.org](https://sandbox.zenodo.org/). It is separate from a zenodo.org account.
2. Open the sandbox's [new token page](https://sandbox.zenodo.org/account/settings/applications/tokens/new/). Give the token a name, tick `deposit:write` and `deposit:actions`, and create it. Copy it right away: it is shown only once.
3. Open this repository's [new secret page](https://github.com/rdinter/historical-bankruptcies/settings/secrets/actions/new). Name the secret `ZENODO_SANDBOX_TOKEN`, paste the token and save.
4. Do the trial release (above, with **sandbox** and **First release**).
5. Repeat steps 1 to 3 on [zenodo.org](https://zenodo.org/) with its own [new token page](https://zenodo.org/account/settings/applications/tokens/new/), and name the secret `ZENODO_TOKEN`.

Never put a token in a file, an issue or a pull request. Leave this repository switched off on Zenodo's [GitHub page](https://zenodo.org/account/settings/github/), which would make a second record for each release.

## Files

- `4-build.R` puts the files together in `files/` (not in git).
- `4-zenodo.R` publishes them on Zenodo. The title, author, license and description are at the top.

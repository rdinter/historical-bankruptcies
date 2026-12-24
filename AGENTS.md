# Notes for coding agents

## Branches: use a separate worktree, never switch the main folder

The maintainer keeps `/home/robert/github/historical-bankruptcies` open in VS
Code on `main` and edits it directly. Do not run `git switch`/`git checkout`
to another branch in this folder: it changes every file under the editor.

For branch work, create a git worktree next to it, then work only there:

```sh
git worktree add ../historical-bankruptcies-<topic> -b <branch>
```

Remove it after the branch is merged: `git worktree remove ../historical-bankruptcies-<topic>`.

## Ignored data does not follow branches or worktrees

Raw downloads (`0-data/**/raw/`, about 7 GB including FJC zips) and the
parsers' `.rds` copies (`*.rds` is ignored under `0-data/uscourts/`) are not
in git. A new worktree will not have them, and running a parser in one folder
overwrites the ignored `.rds` there regardless of branch.

- The U.S. Courts tidy step and `1-tidy/1-validate.R` read the committed
  parsed CSVs (`f2_one.csv`, `f2_three.csv`, `f5a.csv`) through
  `read_parsed()` in `R/read-parsed.R`, so they run in a fresh worktree
  without any `.rds`. Read parsed data the same way in new code.
- The FJC tidy step (`1-tidy/1-bankruptcy-fjc.R`) and
  `1-tidy/1-validate-fjc.R` read the committed
  `0-data/fjc/IDB/raw_ch12s_new.csv` through `read_fjc_raw()` in `R/fjc.R`.
- For raw inputs, symlink the main folder's `raw/` directory instead of
  copying it. Parsers only read it; only the download scripts write to it.
  `0-data/fjc/IDB/raw/` holds a tracked `.gitignore`, so symlink the zip
  files into it instead of replacing the directory.
- Before regenerating an ignored `.rds` in the main folder, back it up. Never
  leave the main folder's `.rds` files out of step with `main`.

## Data changes

- Run `Rscript 1-tidy/1-validate.R` after regenerating data, and
  `Rscript 1-tidy/1-validate-fjc.R` after regenerating the FJC case-level
  files. Do not commit outputs that fail them.
- Raw data, tidy outputs and code changes go in separate commits.
- When a regenerated file changes, check that only the intended values
  changed (same rows, same columns) and say so in the pull request.
- A data update (new raw release) must update the "Data last updated" line
  at the top of `README.md` and add an entry to `CHANGELOG.md`. Any
  correction or change to the files in `1-tidy/bankruptcy/` also gets a
  `CHANGELOG.md` entry, and new or changed columns go in
  `1-tidy/DATA_DICTIONARY.md`.

## Planned work and pull requests

Known problems and planned work are GitHub issues on
`rdinter/historical-bankruptcies`. Refer to them by issue number.

For each issue:

1. Create a worktree and branch from `origin/main` (see above).
2. Make the change, regenerate any affected data, and run
   `Rscript 1-tidy/1-validate.R`. When fixing a data bug, add a check that
   fails on the old data.
3. Commit (code, raw/parsed data and tidy outputs separately), push the
   branch and open a pull request that says `Closes #<issue>`.
4. The maintainer reviews and merges. Do not merge pull requests yourself.

One pull request per issue. Ask the maintainer before anything outside this:
merging, rewriting history, force-pushing `main`, or changing what the
repository commits (see the repository-size issue).

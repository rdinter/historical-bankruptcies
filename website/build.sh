#!/usr/bin/env bash
# Build the website in website/_site. Run Rscript render-site.R first.
set -euo pipefail

cd "$(dirname "$0")/.."
quarto="${QUARTO_PATH:-quarto}"
build=website/_build
site=website/_site

rm -rf "$site" "$build"
mkdir -p "$build/2-eda"

# Pages, with their figures
Rscript website/stage.R
cp -r FAQ_files "$build/"
cp -r 2-eda/2-eda-*_files "$build/2-eda/"
cp website/{_quarto.yml,dark.scss,style.css} "$build/"

"$quarto" render "$build"
mv "$build/_site" "$site"
rm -rf "$build"

# Data and other files keep their address on the website: README and FAQ link to
#  them, and so may others. Hidden files, Markdown and website/ stay out.
git ls-files -z -- ':!.*' ':!*.md' ':!website' ':!*/README.html' |
  xargs -0 cp --parents -t "$site"
mkdir -p "$site/2-eda/figures"
cp -r 2-eda/figures/. "$site/2-eda/figures/"

Rscript website/check-links.R
echo "The website is in $site/"

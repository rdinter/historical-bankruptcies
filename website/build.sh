#!/usr/bin/env bash
# Build the site from generated Markdown without changing source pages.
set -euo pipefail

cd "$(dirname "$0")/.."
quarto="${QUARTO_PATH:-quarto}"
build=website/_build

rm -rf website/_site "$build"
mkdir -p "$build/2-eda"

cp README.md "$build/index.md"
cp CHANGELOG.md LICENSE-DATA.md "$build/"
mkdir -p "$build/1-tidy"
cp 1-tidy/DATA_DICTIONARY.md "$build/1-tidy/"
mkdir -p "$build/0-data/uscourts/archived"
cp 0-data/uscourts/README.md "$build/0-data/uscourts/"
cp 0-data/uscourts/archived/README.md "$build/0-data/uscourts/archived/"
cp FAQ.md "$build/FAQ.md"
cp FAQ_files "$build/" -r
cp 2-eda/2-eda-*.md "$build/2-eda/"
cp 2-eda/2-eda-*_files "$build/2-eda/" -r
cp website/{_quarto.yml,dark.scss,style.css} "$build/"

"$quarto" render "$build"
mv "$build/_site" website/_site
rm -rf "$build"
echo "The website is in website/_site/"

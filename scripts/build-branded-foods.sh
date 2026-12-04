#!/bin/sh
# Builds the branded foods index from USDA FoodData Central Branded Foods. The index is not
# committed (it's ~95 MB); see docs/branded-foods-index.md for loading it into the app.
#
#   scripts/build-branded-foods.sh [output.sqlite]
#
# Writes ~/Library/Developer/MacroMajor/BrandedFoods.sqlite unless given a path.
# Set USDA_CACHE to a directory holding the zip to skip downloading it again (~450 MB).
# Needs ~3 GB of free disk for the unzipped CSVs and ~2.5 GB of memory; takes ~8 minutes.
set -eu

RELEASE=FoodData_Central_branded_food_csv_2026-10-29
BASE_URL=https://fdc.nal.usda.gov/fdc-datasets

root=$(cd "$(dirname "$0")/.." && pwd)
output=${1:-$HOME/Library/Developer/MacroMajor/BrandedFoods.sqlite}
cache=${USDA_CACHE:-$root/.build/usda}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$cache" "$(dirname "$output")"

zip="$cache/$RELEASE.zip"
if [ ! -f "$zip" ]; then
  echo "Downloading $RELEASE"
  curl --fail --location --silent --show-error --output "$zip.part" "$BASE_URL/$RELEASE.zip"
  mv "$zip.part" "$zip"
fi
unzip -q "$zip" -d "$work"

# The zip holds a single folder named after the release.
swift run -c release --package-path "$root/MacroMajorKit" build-food-databases branded \
  --release "$work/$RELEASE" \
  --output "$output"

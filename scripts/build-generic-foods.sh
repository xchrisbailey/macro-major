#!/bin/sh
# Rebuilds the bundled Generic foods database from USDA FoodData Central downloads.
#
#   scripts/build-generic-foods.sh
#
# Set USDA_CACHE to a directory holding the zips to skip downloading them again.
# The output is deterministic: the same releases give a byte-identical file.
#
# Foundation foods without household portions take the Measures of the SR Legacy or FNDDS
# food named in scripts/foundation-measure-sources.csv. That file is reviewed by hand; the
# build fails if a row no longer matches a release, so a new release means a new review.
# scripts/generic-food-aliases.csv works the same way for extra search names ("flat white").
set -eu

FOUNDATION=FoodData_Central_foundation_food_csv_2026-04-30
SR_LEGACY=FoodData_Central_sr_legacy_food_csv_2018-04
# FNDDS 2021-2023, the latest survey release as of December 2026.
FNDDS=FoodData_Central_survey_food_csv_2024-10-31
BASE_URL=https://fdc.nal.usda.gov/fdc-datasets

root=$(cd "$(dirname "$0")/.." && pwd)
output="$root/MacroMajor/Resources/FoodData/GenericFoods.sqlite"
cache=${USDA_CACHE:-$root/.build/usda}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$cache" "$(dirname "$output")"

for release in "$FOUNDATION" "$SR_LEGACY" "$FNDDS"; do
  zip="$cache/$release.zip"
  if [ ! -f "$zip" ]; then
    echo "Downloading $release"
    curl --fail --location --silent --show-error --output "$zip.part" "$BASE_URL/$release.zip"
    mv "$zip.part" "$zip"
  fi
  mkdir "$work/$release"
  unzip -q "$zip" -d "$work/$release"
done

# Each zip holds a single folder named after the release.
swift run -c release --package-path "$root/MacroMajorKit" build-food-databases generic \
  --foundation "$work/$FOUNDATION/$FOUNDATION" \
  --sr-legacy "$work/$SR_LEGACY/$SR_LEGACY" \
  --fndds "$work/$FNDDS/$FNDDS" \
  --measure-sources "$root/scripts/foundation-measure-sources.csv" \
  --aliases "$root/scripts/generic-food-aliases.csv" \
  --output "$output"

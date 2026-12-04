#!/bin/sh
# Packages a built branded foods index as the BrandedFoods Apple-hosted asset pack, ready to
# upload to App Store Connect or to serve locally with `xcrun ba-serve`. See
# docs/branded-foods-asset-pack.md.
#
#   scripts/package-branded-foods.sh [index.sqlite] [out.aar]
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
index=${1:-$HOME/Library/Developer/MacroMajor/BrandedFoods.sqlite}
output=${2:-$root/.build/asset-packs/BrandedFoods.aar}

# The manifest's file selectors are relative to the directory ba-package runs in, and the
# file's path inside the pack is what the app asks Background Assets for.
staging="$root/.build/asset-packs/BrandedFoods"
rm -rf "$staging"
mkdir -p "$staging" "$(dirname "$output")"
cp -c "$index" "$staging/BrandedFoods.sqlite" 2>/dev/null || cp "$index" "$staging/BrandedFoods.sqlite"
cp "$root/AssetPacks/BrandedFoods/manifest.json" "$staging/manifest.json"

case $output in
    /*) ;;
    *) output="$PWD/$output" ;;
esac
(cd "$staging" && xcrun ba-package evaluate manifest.json && xcrun ba-package package manifest.json -o "$output")
rm -rf "$staging"
ls -l "$output"

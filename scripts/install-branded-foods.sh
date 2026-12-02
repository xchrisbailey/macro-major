#!/bin/sh
# Copies a built branded foods index into the app's container on a simulator, where the app
# looks for its development copy. The app must have been installed there first; relaunch it
# afterwards. See docs/branded-foods-index.md.
#
#   scripts/install-branded-foods.sh <simulator udid> [index.sqlite]
set -eu

udid=${1:?usage: install-branded-foods.sh <simulator udid> [index.sqlite]}
index=${2:-$HOME/Library/Developer/MacroMajor/BrandedFoods.sqlite}

container=$(xcrun simctl get_app_container "$udid" com.xchrisbailey.MacroMajor data)
destination="$container/Library/Application Support/FoodData"
mkdir -p "$destination"
cp "$index" "$destination/BrandedFoods.sqlite"
echo "Copied $index to $destination"

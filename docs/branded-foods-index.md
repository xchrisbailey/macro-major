# Branded foods index

The branded foods index is a read-only SQLite file built from USDA FoodData Central's Branded Foods CSV release by `build-food-databases branded` (MacroMajorKit). It isn't committed: it's about 95 MB. It ships as an Apple-hosted asset pack (ADR 0001; see docs/branded-foods-asset-pack.md). Debug builds also load a **development copy** from their own container when the pack isn't on the phone.

## Build it

```sh
scripts/build-branded-foods.sh            # → ~/Library/Developer/MacroMajor/BrandedFoods.sqlite
scripts/build-branded-foods.sh out.sqlite # or any path
```

- The script downloads the release zip (~450 MB) into `.build/usda`. Set `USDA_CACHE` to a folder that already holds the zip to skip the download.
- It needs about 3 GB of free disk and 2.5 GB of memory, and takes about 8 minutes on an M-series Mac.
- To move to a newer USDA release, change `RELEASE` in the script.

From the 2026-10-29 release (2,010,212 records) it keeps 396,466 Foods with 427,057 barcodes:

| Step | Records |
| --- | --- |
| Older records of the same barcode dropped (newest publication wins) | 1,566,794 |
| Discontinued products dropped | 2,012 |
| Records without plausible calories and Macros dropped | 14,175 |
| Records without a usable barcode dropped | 173 |
| Package sizes folded into one Food (same name, brand and nutrients) | 30,591 |

## Load it into the app

Release builds only use the asset pack (docs/branded-foods-asset-pack.md). Debug builds open `Library/Application Support/FoodData/BrandedFoods.sqlite` in their data container when the pack isn't on the phone (`BrandedFoodsIndex.developmentCopyIfPresent`), which is how the Simulator gets Branded foods without the pack. Without either, search skips Branded foods (saying they're still downloading) and barcode lookups start with Custom foods. After copying the file in, relaunch the app.

**Simulator** (install the app first):

```sh
scripts/install-branded-foods.sh <simulator udid> [index.sqlite]
```

**Device** (not yet tried on hardware):

```sh
xcrun devicectl device copy to --device <device id> \
  --domain-type appDataContainer --domain-identifier com.xchrisbailey.MacroMajor \
  --source ~/Library/Developer/MacroMajor/BrandedFoods.sqlite \
  --destination "Library/Application Support/FoodData/BrandedFoods.sqlite"
```

## What's in it

- One Food per product. Its `FoodReference` identifier is the canonical `Barcode` of the newest package size. USDA gives a product a new FDC id each time its record changes, but the barcode stays the same, so Log entries still resolve after a refresh. Every package size's barcode finds the Food.
- Names are in normal case with the brand appended unless the name already has it, for example "Greek Yogurt, Vanilla (Chobani)". The cleanup drops the brand from the front of the name, the package size from the end, and a repeated flavour ("Saltine Crackers, Saltine").
- Values are per 100 g. USDA gives drinks per 100 ml, and a millilitre counts as a gram, as it does for Open Food Facts products. The label serving is one Measure, such as "serving, 2 Tbsp" (32 g), and the Portion screen starts in it.
- Full-text prefix search over the name (brand included). Search waits for three letters (`BrandedFoodsIndex.minimumQueryLength`): one or two letters match a large share of the products, and ranking them took 150–300 ms on a Mac.

# Implementation notes (v1 build)

Notes the agents wrote while building v1: verified API behaviour, simulator recipes, data-source quirks and per-ticket handoffs. They describe the code as of the v1 merge; the code is the source of truth when they disagree. Paths like `<data cache>` were local caches during the build; rebuild them with the scripts in `scripts/`.


Toolchain on this Mac: **Xcode 27.2 (27B52)**, SDK `iPhoneSimulator27.2.sdk`. Notes written 2026-12-01.
"Verified" = checked against the SDK, a local run, or the source. "Unverified" = from docs/memory only.

---

## Bedrock Swift package

Source: https://github.com/xchrisbailey/bedrock (HEAD `4341c0f`, 2026-12-01; no tags, so pin by `branch: main` or a revision). Verified by reading the source.

- `Package.swift` at repo root, swift-tools-version 6.0. Package name **`Bedrock`**, product **`Bedrock`** (library), target path `swift/Sources/Bedrock`.
- Platforms: iOS 16, macOS 13, watchOS 9, visionOS 1. No dependencies. Fine for an iOS 26 app and for a macOS `swift test` host (but keep Bedrock out of MacroMajorKit unless needed; it's UI tokens).
- `import Bedrock`. Public API:
  - `Colors.*` (semantic, dynamic light/dark): `bg bgSurface bgSubtle bgMuted border borderStrong text textMuted textSubtle primary primaryHover onPrimary primarySubtle primaryText accent onAccent accentSubtle accentText reward onReward rewardSubtle rewardText info infoSubtle infoText success successSubtle successText warning warningSubtle warningText danger onDanger dangerSubtle dangerText`
  - `Palette.*` ramps (`paper50…900`, `stone…`, `slate…`, `indigo…`, `teal…`, `coral…` etc; also `Palette.ramp(.teal)[600]`). Charts/illustration only (AGENTS B1).
  - `Space.s0 s1(4) s2(8) s3(12) s4(16) s5(20) s6(24) s8(32) s10(40) s12(48) s16(64)` — note no s7/s9/s11.
  - `Radius.xs(4) sm(6) md(10) lg(14) xl(20) full(9999)`.
  - `TypeStyle` statics: `.hero .display .title1 .title2 .title3 .body .callout .caption .code`, plus `.numeric` (same style, mono role, tracking 0). `TypeStyle.all`.
  - `View.bedrockType(_ style: TypeStyle)`; `Font.bedrock(_:fontSet:bold:)` for AttributedString runs / chart axis labels.
  - `FontSet.system | .geist | .katagami`, `.monoOnly`; `View.bedrockFontSet(_:)`; `EnvironmentValues.bedrockFontSet`.
- **How `.bedrockType` resolves fonts** (`BedrockType.swift`): `Font.custom(familyName, fixedSize: scaledSize).weight(weight)` where size is `@ScaledMetric` relative to the style's `textStyle` (Dynamic Type works). Bold Text bumps weight one step. Line height via `.lineSpacing` using `UIFont(name: family, size:)`.
- **`FontSet.katagami` family names** (not PostScript names): sans `"Katagami Sans"`, mono `"Katagami Mono"`, serif `"Katagami Serif"`, extras `text: "Katagami Text"`, `round: "Katagami Round"` (extras are not used by `.bedrockType`).
- Weights used by the type scale: regular (body, callout, code), medium (caption), semibold (title2, title3), bold (hero, display, title1). With Bold Text: regular→semibold, medium/semibold→bold, bold→heavy.
- Only `sans` and `mono` roles are used by the stock styles; `serif` is reachable only via a custom `TypeStyle` (initializer is internal → effectively never). So **Sans + Mono are what render**; Serif is needed only to satisfy the set fully.

## Katagami fonts

Source: https://github.com/Kevin-Liu-01/Katagami — latest release **v1.9.1** (2026-11-29). Licence **SIL OFL 1.1** (bundling allowed; ship `OFL.txt`; don't sell the fonts alone; Reserved Font Name "Plex" only affects CJK members).

- Release assets: https://github.com/Kevin-Liu-01/Katagami/releases/tag/v1.9.1
  - `Katagami-1.9.1-English.zip` (4.7 MB) — Latin set, all we need: https://github.com/Kevin-Liu-01/Katagami/releases/download/v1.9.1/Katagami-1.9.1-English.zip
  - `Katagami-1.9.1.zip` (75 MB) is everything incl. CJK; not needed (English-only v1).
- English zip contents: **variable TTFs** (`wght` axis), upright + italic for Sans, Mono, Serif, Text, Round, plus `OFL.txt`. Files are named like `KatagamiSans[wght].ttf`.
- Verified with CoreText (local script):

| File | Family name | Weight axis | Named instances (PostScript) |
|---|---|---|---|
| KatagamiSans[wght].ttf | `Katagami Sans` | 100–900, default 400 | `KatagamiSans-Thin…-Regular, -Medium, -SemiBold, -Bold, -ExtraBold, -Black` |
| KatagamiMono[wght].ttf | `Katagami Mono` | **100–700** | `KatagamiMono-Thin…-Bold` (no ExtraBold/Black; heavy → Bold) |
| KatagamiSerif[wght].ttf | `Katagami Serif` | 100–900 | `KatagamiSerif-…` |
| KatagamiSans-Italic[wght].ttf | `Katagami Sans` | 100–900 | `KatagamiSans-Italic, -BoldItalic, …` |

- CoreText resolves family name + weight trait to the right named instance on macOS (`"Katagami Sans"` + 0.4 → `KatagamiSans-Bold`, wght 700; 0.23 → Medium; 0.3 → SemiBold). So Bedrock's `Font.custom("Katagami Sans", …).weight(.bold)` works with the variable file — confirmed on the iOS Simulator too (see recipe below).
- **Downloaded, ready to bundle** (renamed to drop the `[wght]` brackets, which are awkward in plists/paths):
  `<data cache>/fonts/katagami/`
  - `KatagamiSans.ttf` (813 KB, sha256 35f29145…)
  - `KatagamiMono.ttf` (944 KB, sha256 499ce8e4…)
  - `KatagamiSerif.ttf` (954 KB, sha256 bcb27ed1…)
  - `KatagamiSans-Italic.ttf` (836 KB, optional; without it SwiftUI synthesizes oblique)
  - `OFL.txt` (ship in the bundle / show on the attribution screen)
  - Full unzipped release is in `.../data/fonts/katagami-release/English/` if Text/Round/italics are wanted later.
- Bundle recipe (**verified end to end** in the skeleton, the relevant section): TTFs in `MacroMajor/Resources/Fonts/` inside the synchronized group; a small `MacroMajor/Info.plist` containing only `UIAppFonts` = `["KatagamiSans.ttf","KatagamiMono.ttf","KatagamiSerif.ttf"]`, wired with `INFOPLIST_FILE = MacroMajor/Info.plist` **plus** `GENERATE_INFOPLIST_FILE = YES` (Xcode merges the generated keys in), and Info.plist excluded from the synchronized group's membership. The fonts land **flat at the bundle root**, so list bare filenames. Then `.bedrockFontSet(.katagami)` on the root view. On the iOS 27.2 Simulator `UIFont.fontNames(forFamilyName: "Katagami Sans")` returned 9 faces, "Katagami Mono" 7, and `.title1` (bold), `.hero.numeric` (mono bold) and `.body` (regular) rendered in Katagami with correct weights.

## iPhone Duo simulator

Verified on this Mac (booted a throwaway clone, then deleted it).

- Device type: `iPhone Duo` (`com.apple.CoreSimulator.SimDeviceType.iPhone-Duo`, model `iPhone19,4`). It only runs on the **special runtime `com.apple.CoreSimulator.SimRuntime.iOS-27-2-iPhone19-4`** (iOS 27.2, 24B91016s); the plain `iOS-27-2` runtime does not list it. `xcrun simctl create "Duo-tN" "iPhone Duo"` picks it automatically; pass the runtime id explicitly if it complains.
- Regular iPhone sims available on iOS 27.0/27.2: `iPhone 17`, `iPhone 17 Pro`, `iPhone 17 Pro Max`, `iPhone 17e` (iPhone 18 Pro types exist but no runtime lists them here).
- Displays (from the device type's `capabilities.plist` and `xcrun devicectl device info displays -d <udid>`):

| Display | `--display=` name | Pixels | Scale | Points | Notes |
|---|---|---|---|---|---|
| Outer (folded) | `primary` (screenID 1, "LCD") | 1398 × 2034 | @3 | **466 × 678 pt** portrait | active after boot (device boots folded) |
| Inner (unfolded) | `primary-1` (screenID 3, "LCD-1") | 2007 × 2853 | @3 | 669 × 951 native; `currentOrientation: rot90` → **~951 × 669 pt landscape** when unfolded (orientation inferred, not seen live) |
| Resizable scene | `resizable` (screenID 5) | 7680 × 4320 | @3 | used by `devicectl … appResize` | |

- With two integrated displays, `simctl io <udid> screenshot` **requires** `--display=primary` or `--display=primary-1`.
- **Fold / unfold**: there is **no CLI**. Xcode 27's Simulator is now **DeviceHub.app** (`/Applications/Xcode.app/Contents/Applications/DeviceHub.app`, bundle `com.apple.dt.Devices`); its device chrome has a **hinge slider** in the action bar (strings `deviceChrome.poseHingeSlider`, `HingeSliderActionBarContent`). Use that by hand (or via the `agent-desktop`/`computer-use` skill). Unverified beyond the strings.
  - `simctl io <udid> screenConfig --display=primary power off` does **not** unfold; it crashed SpringBoard (needed a reboot). Don't do it.
- **Window widths without folding** (works, verified): `devicectl` resizable app sessions move the frontmost app to a resizable scene:
  ```sh
  xcrun simctl launch <udid> com.xchrisbailey.MacroMajor
  xcrun devicectl device appResize start -d <udid> --preferred-size 466x678 &   # runs until Ctrl+C / kill -INT
  xcrun devicectl device appResize set   -d <udid> --preferred-size 475x669     # ~Split View half of the inner display
  xcrun devicectl device appResize set   -d <udid> --preferred-size 951x669     # full inner display
  xcrun simctl io <udid> screenshot --display=resizable shot.png
  pkill -INT -f "devicectl device appResize start"
  ```
  Min 375×375, max 1280×1280 pt. Caveat: screenshot pixel sizes of the resizable display didn't always match the requested size (e.g. 1503×2007 after asking for 951×669); confirm the width the app sees by logging it (e.g. `onGeometryChange`) or just eyeball the layout. Also works on a regular `iPhone 17` sim (verified, 400×500 session started). While a session is active the app lives on the resizable display, so `simctl io … screenshot` without `--display=resizable` shows the home screen.
- **Split View on the Duo**: `DeviceSupportsEnhancedMultitasking = false` in the profile; how the real Duo does Split View in the inner display isn't discoverable from the CLI. Use `appResize` at ~half the inner width (≈470–475 pt) as the stand-in. **Layout threshold suggestion**: one-column below ~600 pt, dashboard at ≥ 600 pt (outer 466, half-inner ~475, regular iPhones ≤ 440 portrait all get one column; full inner 951 gets the dashboard). Note landscape iPhone 17 Pro Max is ~956 pt wide → would get the dashboard; decide if that's wanted (spec says width only, so yes).
- Other handy commands: `xcrun simctl ui <udid> appearance dark|light`, `xcrun simctl ui <udid> content_size accessibility-extra-large`, `xcrun simctl ui <udid> increase_contrast enabled`, `xcrun devicectl device orientation set …`.

## USDA FoodData Central CSVs

Index page: https://fdc.nal.usda.gov/download-datasets/ (all files under `https://fdc.nal.usda.gov/fdc-datasets/`). Verified by downloading.

| Dataset | URL | Size | Notes |
|---|---|---|---|
| Foundation Foods **2026-04-30** (use this) | https://fdc.nal.usda.gov/fdc-datasets/FoodData_Central_foundation_food_csv_2026-04-30.zip | 3.8 MB | complete |
| Foundation Foods 2026-10-29 (latest) | https://fdc.nal.usda.gov/fdc-datasets/FoodData_Central_foundation_food_csv_2026-10-29.zip | 4.2 MB | **BROKEN: missing `food.csv`, `food_nutrient.csv`, `food_portion.csv`** (only 15 files). Builder must fail loudly on missing files. Recheck later. |
| SR Legacy (final, 2018-04) | https://fdc.nal.usda.gov/fdc-datasets/FoodData_Central_sr_legacy_food_csv_2018-04.zip | 6.1 MB | |
| Branded Foods 2026-10-29 (latest, not downloaded) | https://fdc.nal.usda.gov/fdc-datasets/FoodData_Central_branded_food_csv_2026-10-29.zip | **452 MB** zipped (Last-Modified 2026-10-28) | previous: `…_2026-04-30.zip` |

Downloaded + unzipped (untrusted data):
- `<data cache>/usda/FoodData_Central_foundation_food_csv_2026-04-30/FoodData_Central_foundation_food_csv_2026-04-30/`
- `<data cache>/usda/FoodData_Central_sr_legacy_food_csv_2018-04/FoodData_Central_sr_legacy_food_csv_2018-04/`
- (the broken 2026-10-29 Foundation zip is also there; ignore it)
- Field descriptions for every table incl. branded: `Download API Field Descriptions.xlsx` inside the Foundation folder.

CSV format: header row, **every field double-quoted**, comma-separated, UTF-8. Use a real CSV parser (descriptions contain commas and quotes).

### Files and columns needed
- `food.csv`: `fdc_id, data_type, description, food_category_id, publication_date`.
  - **Foundation zip contains 88k rows of other types** (`sub_sample_food`, `market_acquisition`, `sample_food`, `agricultural_acquisition`); keep only `data_type == "foundation_food"` → **469 foods**. SR Legacy: all `sr_legacy_food` → **7,793 foods**.
- `food_nutrient.csv`: `id, fdc_id, nutrient_id, amount, data_points, derivation_id, min, max, median, footnote, min_year_acquired`. `amount` is **per 100 g** (branded: per 100 g or 100 ml).
- `food_portion.csv` (Foundation/SR only): `id, fdc_id, seq_num, amount, measure_unit_id, portion_description, modifier, gram_weight, …`.
  - SR Legacy: `measure_unit_id` is always `9999` ("undetermined"); the unit text is in **`modifier`** (e.g. `amount=1, modifier="cup, chopped"`, `"serving 1 roll with icing"`, `"waffle, round"`). 14,449 portions over 7,533 foods.
  - Foundation: unit in `measure_unit_id` (→ `measure_unit.csv`: 1000 cup, 1001 tablespoon, 1002 teaspoon, 1038 oz, 1043 piece, 1049 serving, 1050 slice, 1071 each, 1121 RACC, 9999 undetermined, …), with `portion_description`/`modifier` often empty. Only 187 portions over 116 of 469 foods.
  - Measure label = `"\(amount) \(unit name or modifier)"` + `portion_description` when present, weight = `gram_weight` for that whole amount (e.g. "2 tablespoon" = 33.9 g). Whether to normalise to 1 unit (16.95 g per tbsp) is a builder-ticket decision.
- `measure_unit.csv`: `id, name`.
- `nutrient.csv`: `id, name, unit_name, nutrient_nbr, rank`.
- Branded only (`branded_food.csv`, from the field-description xlsx; header not seen directly): `fdc_id, brand_owner, brand_name, subbrand_name, gtin_upc, ingredients, not_a_significant_source_of, serving_size, serving_size_unit, household_serving_fulltext, branded_food_category, data_source, package_weight, modified_date, available_date, discontinued_date, market_country, preparation_state_code, trade_channel, short_description`. Join `food.csv` (`data_type = branded_food`, `publication_date`) for the description and dedupe ("Duplicate codes signify an update to the product, use the publication_date … latest is most recent").
  - `serving_size_unit` is `g`/`ml` (sometimes `GRM`/`MLT` in older releases — normalise; unverified for 2026-10).
  - `gtin_upc` lengths vary (UPC-A 12, EAN-13, GTIN-14 with leading zeros, some 8). Normalise for lookup (e.g. strip to digits, left-pad to 14 / compare GTIN-14), and do the same for scanned codes. Unverified against the real file.

### Nutrient ids (per 100 g; verified in `nutrient.csv`)
| Need | id | Name / unit | Coverage |
|---|---|---|---|
| Energy kcal | **1008** | Energy, KCAL | SR 7,793/7,793; Foundation 135/469 |
| Energy kcal (Foundation) | **2047** | Energy (Atwater General Factors), KCAL | Foundation 347 |
| Energy kcal (Foundation) | **2048** | Energy (Atwater Specific Factors), KCAL | Foundation 312 |
| (ignore) | 1062 | Energy, kJ | |
| Protein | 1003 | G | |
| Fat | 1004 | Total lipid (fat), G | |
| Carbs | **1005** | Carbohydrate, by difference, G | Foundation 377; fallback **1050** (by summation) |
| Fiber | **1079** | Fiber, total dietary, G | Foundation fallback **2033** (AOAC 2011.25) |
| Sugar | **2000** | Total Sugars, G (SR, Branded) | Foundation mostly uses **1063** "Sugars, Total" |
| Sodium | 1093 | Sodium, Na, **MG** | |
| Saturated fat | 1258 | Fatty acids, total saturated, G | |

- Energy preference: `1008`, else `2048` (specific factors, matches 1008 in samples: hummus 229/243/229), else `2047`. 91 Foundation foods have no kcal at all (salt, "Beans, Dry … (0% moisture)" etc.; none have carbs) → drop them rather than invent energy.
- Foundation publication years 2019–2026; SR Legacy is frozen at 2018 (publication_date 2019-04-01).

## GRDB

Source: https://github.com/groue/GRDB.swift — latest **v7.12.1** (2026-11-30). Verified from the tagged source.

- SPM: `.package(url: "https://github.com/groue/GRDB.swift.git", from: "7.12.1")`, product **`GRDB`** (`.product(name: "GRDB", package: "GRDB.swift")`). swift-tools 6.1; platforms iOS 13 / macOS 10.15, so MacroMajorKit can declare `.iOS(.v26), .macOS(.v15)` (or whatever) and `swift test` on the Mac works.
- Uses the **system SQLite** (`GRDBSQLite` system library target). Package defines `SQLITE_ENABLE_FTS5` + `SQLITE_ENABLE_SNAPSHOT`; README: "FTS5 is enabled by default since GRDB 6.7.0". iOS 27.2 SDK `sqlite3.h` = SQLite **3.54.0**; macOS host sqlite 3.54.0 has `ENABLE_FTS5` and prefix indexes work (tested `prefix='1 2 3'`, `tokenize='unicode61 remove_diacritics 2'`, `MATCH 'ban*'`, diacritic folding "creme" → "Crème fraîche"). FTS5 + `prefixes` + `FTS5Pattern(matchingAllPrefixesIn:)` also verified **on the iOS 27.2 Simulator** and in `swift test` on the Mac (skeleton, the relevant section). Not tested on a physical device.
- FTS5 table via GRDB:
  ```swift
  try db.create(virtualTable: "food_fts", using: FTS5()) { t in
      t.tokenizer = .unicode61()          // or .unicode61(diacritics: .remove)
      t.column("name")
      t.column("brand")
      t.content = "food"                  // external content: no duplicate text
      t.contentRowID = "rowid"
      t.prefixes = [1, 2, 3]              // prefix indexes speed up "ban*"
      // t.detail = "none" / "column" shrinks the index a lot; prefix queries still work, phrase queries need full detail
  }
  // fill once at build time: INSERT INTO food_fts(rowid, name, brand) SELECT rowid, name, brand FROM food
  // then INSERT INTO food_fts(food_fts) VALUES('optimize'); VACUUM;
  ```
  Query: `FTS5Pattern(matchingAllPrefixesIn: userText)` (nil for empty/"*" input; safe for user text), then `SELECT food.* FROM food JOIN food_fts ON food_fts.rowid = food.rowid WHERE food_fts MATCH ? ORDER BY …`. Also `FTS5Pattern(matchingPrefixPhrase:)`, `matchingAllTokensIn:`, `matchingPhrase:`; `Column.rank` / bm25 for FTS ordering. Spec ranking (exact, prefix, other, shorter first) is easiest as an explicit `ORDER BY CASE … END, length(name)` over the FTS candidate set.
  Docs: `Documentation/FullTextSearch.md` (https://github.com/groue/GRDB.swift/blob/master/Documentation/FullTextSearch.md).
- **Read-only database from the bundle or any file URL** (README "How do I open a database stored as a resource"):
  ```swift
  var config = Configuration()
  config.readonly = true                         // SQLITE_OPEN_READONLY
  let generic = try DatabaseQueue(path: url.path, configuration: config)
  ```
  The builder must write the file in **`journal_mode=DELETE`** (not WAL) and `VACUUM` it, because WAL needs a writable `-shm` next to the file and the bundle / asset-pack directory is read-only. `DatabasePool` requires WAL, so use `DatabaseQueue` for the read-only food DBs.
- **In-memory for tests**: `try DatabaseQueue()` (independent) or `DatabaseQueue(named: "x")` (shared between connections). `config.readonly` has no effect on in-memory DBs. For fixture food DBs in tests: build into an in-memory queue with the same builder code, or write to a temp file and reopen read-only (exercises the real path).
- **ATTACH vs separate queues** — recommendation: **separate `DatabaseQueue`s** (user DB = `DatabasePool` or `DatabaseQueue` in Application Support; generic DB; branded DB), merged in Swift. Reasons: search already merges three ranked groups, the branded pack can appear/disappear/swap at runtime (asset-pack updates) without touching the user connection, and `config.readonly` applies per connection. ATTACH works if a cross-DB SQL join is ever needed: `config.prepareDatabase { db in try db.execute(sql: "ATTACH DATABASE ? AS generic", arguments: [path]) }` — an ATTACHed file inherits the main connection's open flags (read-write), and SQLite's unix VFS falls back to read-only when the file isn't writable (from memory, unverified). GRDB doesn't pass `SQLITE_OPEN_URI`, so `file:…?mode=ro` URIs in ATTACH are not reliable. GRDB has no special ATTACH API.
- User DB: use `DatabaseMigrator`; UUID primary keys as `TEXT` (or `BLOB`); `Codable` records with `FetchableRecord & PersistableRecord`. Put the file in Application Support (backed up by default → covers "device backup" story 77).

## Open Food Facts API

Docs: https://openfoodfacts.github.io/openfoodfacts-server/api/ (read 2026-12-01). Responses below are real (captured with a generic User-Agent; saved in `.../scratchpad/data/off/`).

**Heads-up for the spec:** OFF now marks **API v2 as deprecated** and **v3 (v3.6) as current**. v2 still works. Full-text name search is **not** in v2/v3 product APIs: options are legacy `/cgi/search.pl` or **Search-a-licious** (`search.openfoodfacts.org`). Recommend v3 for barcode lookups and Search-a-licious for "Search more" (or `cgi/search.pl` if SAL misbehaves).

- **User-Agent** (required for reads, no other auth): `AppName/Version (ContactEmail)`, e.g. `MacroMajor/1.0 (support@example.com)` — matches the spec. Also fill the API usage form before launch: https://docs.google.com/forms/d/e/1FAIpQLSdIE3D8qvjC_zRJw1W8OmuHhsWJ_NSckiiniAHlfaVwUZCziQ/viewform
- **Rate limits** (per IP = per user for a mobile app): **15 req/min** for product reads (`/api/v*/product`), **10 req/min** for searches (`/api/v*/search`, `/cgi/search.pl`; "don't use it for search-as-you-type"). Over the limit → possible IP ban; global overload → **HTTP 503**. Docs recommend exponential backoff with jitter on 429/5xx, limited retries, no retry on other 4xx. Search-a-licious limits: not documented on that page (unverified).
- Staging for dev/tests: `https://world.openfoodfacts.net` with HTTP basic auth `off:off`. Tests should use canned responses anyway (spec).

### Barcode lookup
- v3: `GET https://world.openfoodfacts.org/api/v3/product/{barcode}?fields=code,product_name,product_name_en,brands,serving_size,serving_quantity,serving_quantity_unit,nutriments,nutrition_data_per,quantity,product_quantity,last_modified_t`
  - Found → **200**, `{"code":"3017624010701","errors":[],"product":{…},"result":{"id":"product_found",…},"status":"success","warnings":[]}`
  - Not found → **404**, `{"status":"failure","result":{"id":"product_not_found"},"errors":[…],"code":"…"}`. Invalid code also → 404 with an `invalid_code` error. OFF normalises codes (warning `different_normalized_product_code`; `0000000000017` → `00000017`).
- v2 (deprecated): `GET /api/v2/product/{barcode}?fields=…` → found: 200 `{"code","product":{…},"status":1,"status_verbose":"product found"}`; not found: **404** `{"status":0,"status_verbose":"product not found"}`; invalid code: **200** with `status:0, "no code or invalid code"`. So check `status`, not just HTTP code.
- `product.nutriments` keys (per 100 g unless `_serving`): `energy-kcal_100g`, `proteins_100g`, `carbohydrates_100g`, `fat_100g`, `fiber_100g`, `sugars_100g`, `saturated-fat_100g`, `sodium_100g` (**grams**, not mg — ×1000 for mg), `salt_100g`. Also `*_serving` when per-serving data exists, `*_unit`, `*_value`. Any key can be missing; `energy-kcal_100g` sometimes missing while `energy_100g` (kJ) exists → kcal = kJ / 4.184.
- `nutrition_data_per`: `"100g"` or `"serving"`. `serving_size` free text (`"1 container (150 g)"`), `serving_quantity` number (grams or ml), `serving_quantity_unit` sometimes. `product_quantity` + `product_quantity_unit` = package size. Missing fields are simply absent (Nutella sample had no serving fields).

### Name search ("Search more")
- Search-a-licious: `GET https://search.openfoodfacts.org/search?q=greek%20yogurt&page_size=20&langs=en&fields=code,product_name,brands,nutriments,serving_size,serving_quantity` → 200 `{"hits":[{"code","product_name","brands":["chobani"],"nutriments":{"energy-kcal_100g","fat_100g","saturated-fat_100g","carbohydrates_100g","sugars_100g","proteins_100g","fiber_100g"?},"serving_size","serving_quantity","_score"}],"count","page","page_size","page_count","is_count_exact","took","timed_out","warnings"}`. Without `langs=en` brands came back as `"xx:Chobani"`. Nutriments in hits are a **subset** (no sodium seen) → on pick, fetch the full product by barcode before caching.
- Legacy: `GET https://world.openfoodfacts.org/cgi/search.pl?search_terms=greek%20yogurt&search_simple=1&action=process&json=1&page_size=20&fields=…` → 200 `{"count","page","page_count","page_size","products":[{…full nutriments…}]}`. Slower, 10/min.
- Licence: data ODbL, contents DbCL, images CC BY-SA. Credit "Open Food Facts" on attribution screen and in CSV.

## VisionKit DataScannerViewController (barcodes)

Verified against `VisionKit.swiftinterface` (iOS 27.2 sim SDK). UIKit only — **no SwiftUI DataScanner** in the SDK; wrap it in `UIViewControllerRepresentable`. Unchanged since iOS 16.

```swift
import VisionKit
// @MainActor class vars
DataScannerViewController.isSupported   // hardware/OS can scan (false on Simulator, false without A12+ / Neural Engine)
DataScannerViewController.isAvailable   // isSupported && camera access granted && not restricted
let scanner = DataScannerViewController(
    recognizedDataTypes: [.barcode(symbologies: [.ean13, .ean8, .upce, .code128, .itf14])],  // [] = all symbologies
    qualityLevel: .balanced,            // .fast / .accurate
    recognizesMultipleItems: false,
    isHighFrameRateTrackingEnabled: true,
    isPinchToZoomEnabled: true,
    isGuidanceEnabled: true,
    isHighlightingEnabled: true)
scanner.delegate = coordinator
try scanner.startScanning()           // throws DataScannerViewController.ScanningUnavailable (.unsupported / .cameraRestricted)
scanner.stopScanning()
scanner.regionOfInterest = CGRect(…)  // optional
for await items in scanner.recognizedItems { … }   // AsyncStream<[RecognizedItem]>
```
- `RecognizedItem` is an enum: `.text(RecognizedItem.Text)` / `.barcode(RecognizedItem.Barcode)`; `Barcode.payloadStringValue: String?`, `.observation: VNBarcodeObservation` (`.symbology`), `.bounds`.
- Delegate (`@MainActor DataScannerViewControllerDelegate`): `dataScanner(_:didAdd:allItems:)`, `didUpdate`, `didRemove`, `didTapOn:`, `dataScanner(_:becameUnavailableWithError:)`.
- UPC-A is reported as **EAN-13 with a leading 0** by Vision (VNBarcodeSymbology has no separate UPC-A; from memory) → normalise barcodes (digits only, compare as GTIN-14 / strip leading zeros) both from the scanner and from USDA `gtin_upc` / OFF `code`.
- Info.plist: `NSCameraUsageDescription` (generated key `INFOPLIST_KEY_NSCameraUsageDescription`). Check `AVCaptureDevice.authorizationStatus(for: .video)` to distinguish denied (show Settings link) vs unsupported.
- **Simulator**: no camera → `isSupported == false`; the fallback/manual-entry path is what you'll see there. Real scanning only on device. Tests should inject barcodes at the MacroMajorKit seam, not via VisionKit.

## Foundation Models (iOS 26+, iOS 27 SDK)

Verified against `FoundationModels.swiftinterface` (iOS 27.2 sim SDK). `import FoundationModels`; `SystemLanguageModel` is `@available(iOS 26.0, …)`.

- **Availability** (drive "hide Text log" off this; `SystemLanguageModel` is `Observable`, so SwiftUI updates when it changes):
  ```swift
  let model = SystemLanguageModel.default
  switch model.availability {
  case .available: …
  case .unavailable(.deviceNotEligible), .unavailable(.appleIntelligenceNotEnabled), .unavailable(.modelNotReady): hide
  @unknown default: hide        // UnavailableReason isn't @frozen
  }
  model.isAvailable                 // Bool shortcut
  model.supportsLocale(Locale.current)   // sync on SystemLanguageModel; English-only v1 → also check this
  ```
  Also `SystemLanguageModel(useCase: .general | .contentTagging, guardrails: .default)`.
- **Guided generation**:
  ```swift
  @Generable(description: "A food item the user ate")
  struct ParsedItem {
      @Guide(description: "Food name only, no quantity, e.g. 'sourdough bread'") var name: String
      @Guide(description: "Numeric quantity; 1 if not stated", .range(0...1000)) var quantity: Double
      @Guide(description: "Unit as written: g, oz, cup, slice, piece, or empty") var unit: String
      @Guide(description: "Preparation, e.g. fried, boiled, or empty") var preparation: String
  }
  @Generable struct ParsedMeal { @Guide(.maximumCount(20)) var items: [ParsedItem] }

  let session = LanguageModelSession(instructions: "Split the user's sentence into foods. Never output nutrition.")
  let response = try await session.respond(to: text, generating: ParsedMeal.self,
                                           options: GenerationOptions(samplingMode: .greedy))
  let meal = response.content          // Response<Content>.content; also .rawContent, .transcriptEntries (+ .usage on iOS 27)
  ```
  Guides available: String `.constant`, `.anyOf([...])`, `.pattern(Regex)`; Int/Float/Double/Decimal `.minimum/.maximum/.range`; arrays `.count(n)`, `.count(range)`, `.minimumCount`, `.maximumCount`, `.element(guide)`. Optionals are allowed in `@Generable` structs.
- `GenerationOptions(samplingMode:temperature:maximumResponseTokens:)` (iOS 27 renames `sampling:` → `samplingMode:`; old init deprecated). `.greedy` gives deterministic output.
- iOS 27-only extras (don't rely on them with an iOS 26 minimum without `if #available`): `respond(…, contextOptions:, metadata:)` overloads, `Response.usage`, `LanguageModel` protocol, `PrivateCloudComputeLanguageModel`. `SystemLanguageModel(adapter:)` is **obsoleted in iOS 27**.
- Errors: `LanguageModelSession.GenerationError` (`.exceededContextWindowSize`, `.assetsUnavailable`, `.guardrailViolation`, `.unsupportedLanguageOrLocale`, `.rateLimited`, `.concurrentRequests`, `.refusal`, `.decodingFailure`, …) — treat any error as "couldn't parse, try again / log manually".
- `session.prewarm()` when the Text log sheet opens. One request per session at a time (`isResponding`).
- **Simulator**: the model runs in the Simulator only if the host Mac has Apple Intelligence enabled (from memory, unverified here). Spec's test seam is a fake parser, so this only matters for manual checks.

## HealthKit

Verified against the iOS 27.2 sim SDK headers (`HealthKit.framework/Headers`).

- Types: `HKCorrelationType(.food)`; quantities `.dietaryEnergyConsumed` (kcal), `.dietaryProtein`, `.dietaryCarbohydrates`, `.dietaryFatTotal`, `.dietaryFiber`, `.dietarySugar` (g), `.dietarySodium` (**g** in HealthKit's canonical unit — use `HKUnit.gramUnit(with: .milli)` to write mg), `.dietaryFatSaturated` (spec writes energy/protein/carbs/fat + fiber/sugar/sodium; sat fat optional), `.bodyMass` (kg).
- Correlation: `HKCorrelation(type: HKCorrelationType(.food), start:, end:, objects: Set<HKSample>, metadata:)`. Request **share** authorization for the quantity types, not the correlation type (HealthKit rejects requesting authorization for correlation types — from memory; Apple docs say "you need permission for the contained samples").
- **Sync identifier semantics** (`HKMetadata.h`): "Saving a HKObject with a `HKMetadataKeySyncIdentifier` will **replace** an existing HKObject with the same `HKMetadataKeySyncIdentifier` value **if the new HKObject has a greater `HKMetadataKeySyncVersion`**. The new sample will be added to all HKWorkouts or HKCorrelations containing the replaced sample. `HKMetadataKeySyncVersion` **must** be provided if `HKMetadataKeySyncIdentifier` is provided." SyncIdentifier = NSString, SyncVersion = NSNumber. Scope is per source (this app).
  - Suggested scheme: correlation syncID = LogEntry UUID string; each nutrient sample syncID = `"<uuid>.<nutrient>"` (e.g. `….protein`); version = LogEntry's edit counter (Int, starts 1, +1 on every edit). Re-save the whole correlation on edit. If an edit removes a nutrient (e.g. sodium becomes unknown), delete that sample explicitly. Unverified whether replacing the correlation alone also replaces/removes its old child samples — giving children their own syncIDs avoids depending on it.
  - Also set `HKMetadataKeyFoodType` (Food name, NSString) on the correlation, and optionally `HKMetadataKeyExternalUUID`.
- **Delete**: `try await store.deleteObjects(of: type, predicate: HKQuery.predicateForObjects(withMetadataKey: HKMetadataKeySyncIdentifier, allowedValues: [ids]))` per quantity type + the correlation type (a predicate delete only touches this app's own objects). Deleting a correlation does not reliably delete its contained samples (from memory) → delete both. `deleteObject(_:)` / `deleteObjects(_:)` need the fetched objects.
- **Read body mass excluding own samples**:
  ```swift
  let notMine = NSCompoundPredicate(notPredicateWithSubpredicate: HKQuery.predicateForObjects(from: HKSource.default()))
  let descriptor = HKSampleQueryDescriptor(predicates: [.quantitySample(type: HKQuantityType(.bodyMass), predicate: notMine)],
                                           sortDescriptors: [SortDescriptor(\.startDate, order: .reverse)], limit: …)
  let samples = try await descriptor.result(for: store)
  ```
  Or `HKAnchoredObjectQueryDescriptor` for incremental sync (also returns deletions). Weigh-ins written by the app: `.bodyMass` sample with its own syncID = Weigh-in UUID.
- Setup: HealthKit capability → entitlement `com.apple.developer.healthkit` (a `.entitlements` file with `<key>com.apple.developer.healthkit</key><true/>`, `CODE_SIGN_ENTITLEMENTS`); Info.plist `NSHealthShareUsageDescription` + `NSHealthUpdateUsageDescription` (generated keys `INFOPLIST_KEY_NSHealthShareUsageDescription`, `INFOPLIST_KEY_NSHealthUpdateUsageDescription`). Check `HKHealthStore.isHealthDataAvailable()`. Request auth only when the user turns Health sync on: `try await store.requestAuthorization(toShare:read:)`. Read authorization status is never revealed (reads just return nothing).
- Simulator: HealthKit works on iOS Simulator (Health app present) for writes/reads; no entitlement signing issues with ad-hoc simulator builds (from experience, unverified on 27.2).

## Apple-hosted asset packs (Managed Background Assets)

Sources: SDK `BackgroundAssets.swiftinterface` + headers (iOS 27.2), Apple docs [Downloading Apple-hosted asset packs](https://developer.apple.com/documentation/backgroundassets/downloading-apple-hosted-asset-packs), [Testing asset packs locally](https://developer.apple.com/documentation/backgroundassets/testing-asset-packs-locally), `xcrun ba-package` / `ba-serve` / `backgroundassets-debug` help.

- **Project setup** (docs): add a **Background Download** app-extension target (template option "Apple-Hosted, Managed"); put **both** app and extension in one **App Group**; app Info.plist keys: `BAAppGroupID` (String, the group id), `BAHasManagedAssetPacks` = YES, `BAUsesAppleHosting` = YES, and **no other BA keys**.
- Extension code (Swift): a struct conforming to **`StoreDownloaderExtension`** (declared in **StoreKit**, `@available(iOS 26)`, refines `BackgroundAssets.ManagedDownloaderExtension`). Optional `shouldDownload(_ assetPack: AssetPack) -> Bool`. ⚠️ This imports StoreKit; it's not purchase code but AGENTS.md says "No StoreKit … code" — mention to Chris. Hand-writing an ExtensionKit (`EXAppExtensionAttributes`) target in a pbxproj is fiddly; consider deferring the extension to its own ticket.
- **App API** (`AssetPackManager` actor, iOS 26+):
  ```swift
  let manager = AssetPackManager.shared
  let pack = try await manager.assetPack(withID: "BrandedFoods")          // deprecated in iOS 27 → manager.manifest.assetPack(withID:) (27+)
  try await manager.ensureLocalAvailability(of: pack)                     // downloads if needed (26.4+ adds requireLatestVersion:)
  manager.assetPackIsAvailableLocally(withID: "BrandedFoods")             // nonisolated, iOS 26.4+
  for await update in manager.statusUpdates(forAssetPackWithID: "BrandedFoods") {
      switch update { case .began, .paused, .downloading(_, let progress), .finished, .failed(_, let error): … }
  }
  let url = try manager.url(for: "branded.sqlite")                        // nonisolated; path relative to the packaging source root
  // also: contents(at:searchingInAssetPackWithID:options:) -> Data (mmap), descriptor(for:) -> FileDescriptor
  let (updating, removed) = try await manager.checkForUpdates()
  try await manager.remove(assetPackWithID:)
  ```
  `AssetPack` has `id`, `version: Int`, `downloadSize`; `AssetPack.Status` option set (`.downloadAvailable`, `.updateAvailable`, `.upToDate`, `.outOfDate`, `.obsolete`, `.downloading`, `.downloaded`). iOS 26.4+: `status(relativeTo:)`, `localStatus(ofAssetPackWithID:)`; iOS 27.2+: `localVersion(ofAssetPackWithID:)`. Gate anything past 26.0 with `if #available`.
  - **Reading the SQLite file**: open `try manager.url(for: "branded.sqlite").path` with GRDB `Configuration.readonly = true` (`journal_mode=DELETE` in the built file). The system updates packs in the background, so close/reopen the `DatabaseQueue` on `.finished` updates. Packs from all IDs share one merged namespace — keep file names unique.
- **Manifest + packaging**: `xcrun ba-package template -o manifest.json`, edit, then `xcrun ba-package package manifest.json -o BrandedFoods.aar`. Manifest fields: `assetPackID`, `downloadPolicy` (`essential` | `prefetch` with `installationEventTypes: ["firstInstallation","subsequentUpdate"]` | `onDemand: {}`), `fileSelectors` (`file`, `directory`, `filePattern`, `fileSource`/`fileDestination`, …), `platforms: ["iOS"]`, optional `sourceRoot`; **no `userInfo` for Apple-hosted**. Suggested: `prefetch` on first install + updates (spec: search works while it downloads). Upload `.aar` to App Store Connect (TestFlight/App Store only; up to 200 GB hosted).
- **Local testing**: `xcrun ba-serve --host <ip-or-host> BrandedFoods.aar` (needs an HTTPS identity: self-signed root CA + leaf cert in Keychain, trusted on the device; `--choose-identity-automatically` avoids the picker). On the device: Settings > Developer > Background Assets Testing > Development Overrides > URL Override (`https://host:port`). `xcrun backgroundassets-debug --simulate --app-install -b <bundle id> -d <device id>` fires extension events. Simulator support for this flow: **unverified**.
- Practical suggestion for v1 dev: abstract "branded index location" behind a protocol in MacroMajorKit; in DEBUG also look for `branded.sqlite` in the app's Documents/Application Support (copy in with `xcrun simctl get_app_container <udid> com.xchrisbailey.MacroMajor data`), so search can be tested on the Simulator without the asset-pack pipeline.

## Hand-written Xcode project (objectVersion 77) — known-good skeleton

**Verified**: built with `xcodebuild` (no Xcode GUI), installed and launched on an iPhone 17 / iOS 27.2 sim, and `swift test` passed in the package.

Skeleton (copy it; don't edit in place): `<throwaway skeleton, not kept>/`
```
.gitignore                              # .build/ DerivedData/ xcuserdata/ *.xcuserstate .swiftpm/
MacroMajor.xcodeproj/project.pbxproj    # hand-written, objectVersion 77
MacroMajor.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved   # created by xcodebuild; commit it
MacroMajor/                             # PBXFileSystemSynchronizedRootGroup: every file here is in the app target
  MacroMajorApp.swift                   # @main, .bedrockFontSet(.katagami), .tint(Colors.primary)
  Info.plist                            # only UIAppFonts; excluded from membership via exception set
  Resources/Fonts/Katagami{Sans,Mono,Serif}.ttf
MacroMajorKit/                          # local package (XCLocalSwiftPackageReference relativePath = MacroMajorKit)
  Package.swift                         # tools 6.2, platforms .iOS(.v26) .macOS(.v26), depends on GRDB from 7.12.1
  Package.resolved                      # commit it
  Sources/MacroMajorKit/Hello.swift     # FTS5 smoke test
  Tests/MacroMajorKitTests/HelloTests.swift   # Swift Testing
```

pbxproj essentials (full file in the skeleton; IDs are any unique 24-hex strings, e.g. `AA0000000000000000000701`):
- `PBXFileSystemSynchronizedRootGroup { path = MacroMajor; sourceTree = "<group>"; exceptions = (<exceptionSet>); }` listed in the main group and in the target's `fileSystemSynchronizedGroups`. Sources/Resources build phases stay **empty**; Xcode fills them from the folder.
- `PBXFileSystemSynchronizedBuildFileExceptionSet { membershipExceptions = (Info.plist); target = <app target>; }` — without it Info.plist is copied as a resource ("multiple commands produce").
- `PBXProject.packageReferences = (XCLocalSwiftPackageReference { relativePath = MacroMajorKit; }, XCRemoteSwiftPackageReference { repositoryURL = "https://github.com/xchrisbailey/bedrock"; requirement = { kind = branch; branch = main; }; })`.
- Target `packageProductDependencies = (XCSwiftPackageProductDependency { productName = MacroMajorKit; } /* no package key for local */, XCSwiftPackageProductDependency { package = <remote ref>; productName = Bedrock; })`, and each also as a `PBXBuildFile { productRef = … }` in the Frameworks phase.
- GRDB comes in transitively through MacroMajorKit; the app target doesn't need its own GRDB reference.
- Target build settings used: `GENERATE_INFOPLIST_FILE = YES`, `INFOPLIST_FILE = MacroMajor/Info.plist`, `INFOPLIST_KEY_UIApplicationSceneManifest_Generation = YES`, `INFOPLIST_KEY_UILaunchScreen_Generation = YES`, `INFOPLIST_KEY_UIApplicationSupportsIndirectInputEvents = YES`, `INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone = "Portrait LandscapeLeft LandscapeRight"` (full constant names), `INFOPLIST_KEY_CFBundleDisplayName = "Macro Major"`, `PRODUCT_BUNDLE_IDENTIFIER = com.xchrisbailey.MacroMajor`, `TARGETED_DEVICE_FAMILY = 1`, `SWIFT_VERSION = 6.0`, `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`, `SWIFT_APPROACHABLE_CONCURRENCY = YES`, `SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY = YES`, `STRING_CATALOG_GENERATE_SYMBOLS = YES`, `CODE_SIGN_STYLE = Automatic`, `ENABLE_PREVIEWS = YES`, `MARKETING_VERSION = 0.1`, `CURRENT_PROJECT_VERSION = 1`. Project level: `IPHONEOS_DEPLOYMENT_TARGET = 26.0`, `SDKROOT = iphoneos`, `LOCALIZATION_PREFERS_STRING_CATALOGS = YES`, `ENABLE_USER_SCRIPT_SANDBOXING = YES`.
- No team/signing needed for Simulator builds. Schemes `MacroMajor` and `MacroMajorKit` are auto-generated (no `xcshareddata/xcschemes` needed); commit a shared scheme later if you need test plans.
- Add later as needed: `INFOPLIST_KEY_NSCameraUsageDescription`, `INFOPLIST_KEY_NSHealthShareUsageDescription`, `INFOPLIST_KEY_NSHealthUpdateUsageDescription`, `CODE_SIGN_ENTITLEMENTS = MacroMajor/MacroMajor.entitlements` (HealthKit; App Groups for asset packs) — exclude the `.entitlements` file from target membership like Info.plist. Assets.xcassets (AppIcon/AccentColor) can just be dropped into the synchronized folder; set `ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon` if you add one. Don't use an `AccentColor` asset; the app tints with `Colors.primary`.

Commands that worked:
```sh
xcodebuild -list -project MacroMajor.xcodeproj
xcodebuild build -project MacroMajor.xcodeproj -scheme MacroMajor \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath .build/DerivedData
# → .build/DerivedData/Build/Products/Debug-iphonesimulator/MacroMajor.app (fonts + GRDB_GRDB.bundle at the root)
xcrun simctl install <udid> .build/DerivedData/Build/Products/Debug-iphonesimulator/MacroMajor.app
xcrun simctl launch --terminate-running-process <udid> com.xchrisbailey.MacroMajor
(cd MacroMajorKit && swift test)        # runs on macOS host, Swift Testing
```

---

## Summary: not confirmed / open issues

- **Fold/unfold on the Duo simulator has no CLI.** Only DeviceHub.app's hinge slider (seen in binary strings, not exercised). Width checks work via `devicectl device appResize` (375–1280 pt); resizable-display screenshots sometimes had unexpected pixel sizes. Split View behaviour on the Duo isn't discoverable from the CLI.
- Duo inner display point size when unfolded is **inferred** (2007×2853 px @3 with rot90 → ~951×669 pt landscape); not seen live.
- **USDA Foundation 2026-10-29 zip is broken** (no food/food_nutrient/food_portion). Use 2026-04-30. Branded CSV header (`branded_food.csv`) taken from USDA's field-description xlsx, not from the file; `gtin_upc` formats and `serving_size_unit` spellings unverified.
- **OFF v2 is deprecated** (v3.6 current) and name search lives in Search-a-licious or legacy `cgi/search.pl`; the spec says "v2". Search-a-licious rate limits undocumented.
- **Apple-hosted asset packs need a StoreKit `StoreDownloaderExtension`** in an app extension target + App Group — conflicts with the letter of AGENTS.md "No StoreKit code"; flag to Chris. Local testing needs a TLS cert + device Developer settings; Simulator support unverified.
- HealthKit: whether re-saving a correlation with a higher sync version also replaces its child samples, and whether deleting a correlation deletes children — unverified; the notes suggest syncIDs on every child to avoid relying on it. Requesting auth for the correlation type is rejected (from memory).
- Foundation Models on the Simulator depends on the host Mac's Apple Intelligence (unverified).
- VisionKit UPC-A → EAN-13 leading-zero behaviour is from memory.
- GRDB ATTACH fallback to read-only for unwritable files is from memory; recommendation is separate queues anyway.

## Notes from ticket #2 (walking skeleton)

- **Gate commands** are in `AGENTS.md` → `## Project` → `### Commands`. `xcodebuild … -scmProvider system` is needed for the private Bedrock repo (uses the gh git credential helper).
- **Don't add a PBXFileReference for `MacroMajorKit`** in the pbxproj (a folder in the navigator): with it, Xcode writes the workspace's `Package.resolved` (incl. Bedrock) into `MacroMajorKit/Package.resolved`, and `swift test` then strips it again. Without it, Xcode writes `MacroMajor.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved`. The local package still shows under Package Dependencies.
- **Adding files to the app**: just drop them in `MacroMajor/` (file-system-synchronized root group). `Info.plist` is excluded from the target via a `PBXFileSystemSynchronizedBuildFileExceptionSet`; add new Info.plist keys there or as `INFOPLIST_KEY_*` build settings. App target uses `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`, Swift 6, approachable concurrency.
- **MacroMajorKit interface**: `Logbook(database:calendar:now:)` is the façade (inject calendar + `now` closure in tests; see `Tests/MacroMajorKitTests/Fixtures.swift` for `Logbook.fixture(now:)` and the `TestClock`). `UserDatabase.inMemory()` / `.open(at:)` / `.openDefault()` (Application Support/UserDatabase/user.sqlite). Storage rows (`LogEntryRow`, `TargetsRow`) are internal; UUIDs stored as lowercase text. `DEBUG` builds set `eraseDatabaseOnSchemaChange`, so edit the `v1` migration freely until release, then add new migrations.
- `Logbook.summaryUpdates(for:)` is a GRDB `ValueObservation` exposed as `some AsyncSequence<DaySummary, any Error>`; the Today view iterates it in `.task(id: day)`, so any writer (Health sync, Text log) updates the UI without extra wiring.
- **Simulator checks without taps**: DeviceHub couldn't be driven headless. Seeding the app's DB works: terminate the app, `sqlite3 "$(xcrun simctl get_app_container <udid> com.xchrisbailey.MacroMajor data)/Library/Application Support/UserDatabase/user.sqlite"`, insert rows (ids must be valid lowercase UUID strings, `day` as `YYYY-MM-DD`, `loggedAt` as `YYYY-MM-DD HH:MM:SS.SSS` UTC), relaunch, screenshot. `simctl io screenshot` sometimes silently writes nothing when stderr is discarded; check the file exists.
- Katagami renders correctly on the iOS 27.2 simulator via `.bedrockType` (sans and mono weights both resolve from the variable TTFs). The navigation bar's large title stays in the system font; that's expected with native bars.

## Notes from ticket #13 (Weigh-ins and Trend weight)

- **Kit API**: `logbook.logWeighIn(_ weight: Measurement<UnitMass>, at: Date)`, `updateWeighIn(_:)` (re-derives the Day from `weighedAt`; throws `WeighInError.notFound` / `.invalidWeight`), `deleteWeighIn(id:)`, `weightHistory()` / `weightHistoryUpdates(through: Day)`. `WeightHistory` has `weighIns`, `dailyWeights` (mean per Day), `trend` (one `DayWeight` per Day from the first Weigh-in through today) and `trendWeight(on: Day)` (carried forward; `nil` before the first Weigh-in). Check-in / Macro split tickets should read Trend weight through `trendWeight(on:)`. `WeightHistory.smoothingFactor = 0.1`.
- **Units**: `UnitSystem` (`.metric`/`.imperial`, `bodyWeightUnit`, `init(locale:)` as a pre-choice default) stored in a key-value `setting` table: `logbook.unitSystem()` (nil until chosen), `setUnitSystem(_:)`, `unitSystemUpdates()`. #14's setup should call `setUnitSystem`; the Weight screen has a Units menu that writes the same setting. Height units are not done.
- **Schema**: Weigh-ins and settings are separate registered migrations (`weighIns`, `settings`) after `v1`, each registered from its row type (`WeighInRow.registerMigration(in:)`), so other tickets can add tables without touching `v1`.
- **App**: `MacroMajor/Weight/` (WeightView pushed from Today's toolbar "Weight" button). Chart helpers in `UnitSystem+BodyWeight.swift` (`.bodyWeight` format style, 1 decimal, `.asProvided`). The dashboard (#15) can reuse `TrendSummary` and `WeightChart`.
- **Simulator checks without taps**: DEBUG builds read launch arguments: `xcrun simctl launch <udid> com.xchrisbailey.MacroMajor -openWeight YES` opens Weight, add `-logWeighIn YES` to open the Log Weigh-in sheet. Seed rows with `INSERT INTO weighIn(id, day, weighedAt, kilograms) …`.
- Swift Charts: a trailing y-axis label collides with the last x-axis date at narrow widths; `AxisValueLabel(anchor: .bottomLeading)` puts y labels above their grid lines and fixes it.

## Notes from ticket #3 (Generic foods)

- **Package layout**: `MacroMajorKit` (library, the app links only this), `FoodDatabaseBuilder` (library, CSV → SQLite; never linked into the app), `BuildFoodDatabases` (executable product `build-food-databases`). Tests depend on both libraries. The reader and builder share the schema through `package`-access types in MacroMajorKit (`GenericFoodsSchema`, `GenericFoodRow`, `SearchText`); a branded builder can follow the same pattern.
- **Generic foods database**: `MacroMajor/Resources/FoodData/GenericFoods.sqlite`, committed (2.0 MB raw, ~640 KB gzip). Rebuild with `scripts/build-generic-foods.sh` (downloads the USDA zips into `.build/usda`, or set `USDA_CACHE` to a folder with them). Output is byte-identical for the same inputs. Opened read-only with `GenericFoodsDatabase.open(at:)`; the file carries `metadata.schemaVersion` and the app refuses other versions.
- **Search**: `FoodSearch(logbook:genericFoods:).results(for:)` → `FoodSearchResults { history, genericFoods }`. Ranking tiers use `SearchText` (lowercased, diacritics folded, split on non-alphanumerics, mirroring FTS5 `unicode61 remove_diacritics 2`): exact, then name starts with query, then every query word prefixes some name word; shorter names next; history also ranks by use count within a tier. Generic ranking is SQL (`searchName` column + `LIKE`), history is Swift over a grouped `logEntry` query. Branded should add a third group after generic and reuse `SearchText`/`MatchTier`. Known weakness: "salmon" ranks "Salmonberries, raw" first (prefix tier, shorter); a whole-word boost would help.
- **Log entries** now store `portionKind` + `portionAmount` (migration `logEntryPortion`); `Portion` only has `.grams` so far. Add new kinds in `PortionColumns` (stored strings, never rename).
- **Simulator checks without taps**: Debug builds read launch arguments in `MacroMajor/App/DebugLaunchOptions.swift`: `-debugAddFoodMeal lunch -debugFoodQuery banana -debugOpenFirstFood YES` opens the Add food sheet, types the query and pushes the first result. Suppress the keyboard's swipe-typing intro with `xcrun simctl spawn <udid> defaults write com.apple.Preferences DidShowContinuousPathIntroduction -bool true`. `simctl io … screenshot --display=5` (the Resizable screen id on the Duo) worked when `--display=resizable` silently wrote nothing; the resizable session must be started *after* the app is frontmost, with `nohup … &`.
- iOS 26+ `.searchable` in a sheet with default placement puts the field at the bottom; `navigationBarDrawer` gave the Duo two close buttons (search's and the toolbar's).

## Notes from ticket #14 (Setup calculator, Goal, Macro split)

- **Kit API** (`Logbook+Setup.swift`): `completeSetup(_ SetupAnswers) -> Targets`, `skipSetup()`, `isSetupPending()` (no setup, no skip, no Targets rows), `setupDay() -> Day?` (**#16: the 14-day wait counts from this**), `lastSetupAnswers()`, `expenditure() -> Double?` (whole kcal/day), `goal()`, `setGoal(_:) -> Targets`, `macroSplit()` (`.default` until edited), `setMacroSplit(_:) -> Targets?`.
- Pure maths: `SetupAnswers.restingEnergy` / `.startingExpenditure` / `.startingTargets(macroSplit:)`, `Goal.dailyEnergyChange` (rate kg × `Goal.kilocaloriesPerKilogram` 7700 ÷ 7), `MacroSplit.targets(calories:bodyWeight:)` (rounds kcal and grams; carbs from the rounded protein/fat, floored at 0).
- Internal helpers #16 can reuse inside one write: `Logbook.targetsFollowingGoal(from:in:calendar:)` (Expenditure + Goal, split by the current Macro split at the Trend weight, writes Targets from that Day) and `Logbook.bodyWeight(on:in:calendar:)` (Trend weight, else setup weight, else `LogbookError.bodyWeightUnknown`). #16 should store the re-estimated Expenditure with `SettingRow.save(value, forKey: SettingRow.expenditureKey, in: db)` and then apply its 200 kcal cap itself rather than calling `targetsFollowingGoal` (which has no cap).
- **Storage**: no new tables. Setup answers, Goal, Macro split and Expenditure are JSON values in the `setting` table (`SettingRow.save/load`), stored metric (`StoredSetup`, `StoredGoal`). Setup also writes the units setting and, only when there are no Weigh-ins yet, a first Weigh-in from the typed weight.
- `UnitSystem.heightUnit` (cm / inches); app helpers `FeetAndInches`, `Measurement<UnitLength>.formattedHeight(in:)`, `WeeklyRate.options(for:including:)` (presets 0.25–1 kg or 0.5–2 lb; a stored rate is offered exactly as stored so the picker matches it).
- **App**: `MacroMajor/Setup/` (SetupView as a full-screen cover on first launch from TodayView; Skip → skipSetup → TargetsForm), `MacroMajor/Settings/` (gear in Today's toolbar: Goal applies immediately, Macro split form, units, Run Setup Again). Debug launch args in `DebugLaunchOptions`: `-openSettings YES`, `-runSetup YES` (setup prefilled from the last run). First-launch setup is suppressed in DEBUG when `-openWeight`, `-openSettings` or `-debugAddFoodMeal` is passed, so those checks still work on a fresh install.
- Seeding a set-up user for sim checks: `INSERT OR REPLACE INTO setting(key,value) VALUES ('setup','{"day":"2026-11-24","sex":"male","age":34,"heightCentimeters":180.34,"weightKilograms":83.9,"activityLevel":"moderatelyActive"}'), ('goal','{"direction":"lose","weeklyRateKilograms":0.45359237}'), ('expenditure','2810'), ('unitSystem','imperial');`

## Notes from ticket #4 (Portions and Measures)

- **Kit API**: `Portion` is `.grams(Double)`, `.ounces(Double)` or `.measure(Measure, count: Double)`; `.grams` gives the weight, `.unit` (`PortionUnit`: `.grams`, `.ounces`, `.measure(Measure)`) and `.amount` split it, and `PortionUnit.portion(_ amount:)` rebuilds it. `Portion.gramsPerOunce = 28.349523125`. `Food.portionUnits` = grams, ounces, then the Food's Measures, without USDA's "oz" Measure (3,024 Generic foods have one). Branded/OFF foods should add their package serving as a `Measure` (glossary: "the package's serving") and get serving logging for free.
- **Storage**: migration `logEntryPortionMeasure` adds `portionMeasureName` + `portionMeasureGrams` to `logEntry`; `portionKind` is now `grams` / `ounces` / `measure` (amount = count for a Measure). A Measure has no id in the food DBs, so the Log entry keeps its name and weight-of-one. #5 (editing) can rebuild the Portion from the stored entry (`entry.portion`) without the food DB. History search (`FoodSearch` fallback food) keeps the Measure it was logged in.
- **App**: `PortionFields` (amount, unit picker, read-only weight row when not grams), `PortionUnit+Title` (picker titles, starting amount: 100 g, 1 oz, 1 Measure; switching units only replaces an untouched starting amount), `Shared/PortionFormat.swift` (`Text(portion, format: .portion)` → "150 g", "2 oz", "1.5 cup, chopped"), used by Today's `LogEntryRow`.
- **Debug launch options**: `-debugPortionUnitIndex N` (0 grams, 1 ounces, 2+ Measures in `portionUnits` order) and `-debugPortionAmount X` on top of #3's `-debugAddFoodMeal/-debugFoodQuery/-debugOpenFirstFood`.
- `pkill -f "devicectl device appResize start"` matches the calling shell too and SIGINTs it; use `pkill -INT -f "[d]evicectl device appResize"`.

## Notes from ticket #5 (Managing the log)

- **Kit API** (`Logbook+ManagingTheLog.swift`): `updateLogEntry(_ id, portion:, meal:, day:)` (nil = unchanged; throws `.logEntryNotFound`, `.invalidPortion`, `.quickAddHasNoPortion`), `deleteLogEntry(id:)`, `copyMeal(_:from:to:meal:)`, `copyDay(_:to:)`, `logAgain(_ entry, as currentFood:, to:, on:)`, `FoodSearch.currentFood(for: LogEntry)` (generic only; branded/OFF/custom/recipe return nil until their tickets add resolution there). `DaySummary.entryCount` / `isEmpty`.
- **Editing a Portion rescales the entry's kept nutrition** by `newPortion.grams / oldPortion.grams` (`LogEntry.nutrition(for:)`), never re-reads the Food. Works for any Portion kind that reports `grams`, so #4's Measures need no Kit change for edits. **Log again** uses the Food as it is now when `currentFood` resolves (matching #3's history behaviour), else copies the kept nutrition. **Copies** duplicate kept nutrition exactly.
- **App**: `MacroMajor/ManageLog/` — `EditLogEntryForm` (uses #4's `PortionFields`; units are grams, ounces, the entry's own Measure, plus the Food's current Measures once `currentFood` resolves; switching unit converts the amount to the same weight), `CopyToDayForm`, `DayDatePicker`, `DayNavigationToolbar` (bottom bar: previous / date picker / next, plus "Today"). Rows in `MealSection` are buttons (tap = edit), leading swipe = Log again (to today), trailing swipe = Delete, context menu has all three. "Copy Day to another Day" is a `.secondaryAction` (the "…" menu).
- **Debug launch args** (added to `DebugLaunchOptions`): `-debugDaysAgo N` (negative values get parsed as argument names, hence "ago"), `-debugEditFirstEntry YES`, `-debugCopyMeal <meal>`.
- On the folded Duo the system splits the bottom bar: chevrons go to the vertical bar, the date picker and "Today" stay at the bottom (custom-view items don't join vertical bars).
- **Calorie floor** (added to #14 by the orchestrator): `CalorieTarget(proposed:restingEnergy:)` → `.calories = max(proposed, floor)`, `floor = max(1200, resting energy rounded up)`, `.isRaisedToFloor`. Setup (`SetupAnswers.startingCalorieTarget`) and Goal changes (`targetsFollowingGoal`) apply it; resting energy comes from the stored setup profile at the current body weight (`Logbook.restingEnergy(on:in:calendar:)`, nil → 1,200 only). `logbook.calorieTarget(for: goal)` lets the UI show `CalorieFloorNote`. **#16:** apply the 200 kcal cap to get `proposed`, then wrap it in `CalorieTarget` so the floor wins over the cap. Manually typed Targets are not floored.

## Notes from ticket #6 (Custom foods)

- **Kit API** (`Logbook+CustomFoods.swift`): `createCustomFood(_:) -> CustomFood`, `updateCustomFood(_:)`, `deleteCustomFood(id:)` (soft delete), `customFood(id:)` / `customFood(for: FoodReference)` (both `nil` once deleted). `CustomFood` keeps what the user typed: `basis` (`.per100Grams` or `.serving(Measure)`), `nutrition` for that basis, extra `measures`, optional `barcode`; `.food` gives the searchable/loggable `Food` (serving first in `measures`). Errors: `CustomFoodError.blankName/.invalidNutrition/.invalidMeasure/.notFound`. Zero-calorie foods are allowed.
- **Storage** (migration `storedFoods`): table `storedFood` (id lowercase-text UUID, `source`, `name`, `searchName`, `barcode` indexed, `servingName`/`servingGrams` (NULL = values per 100 g), nutrient columns as entered, `createdAt`/`updatedAt`/`deletedAt`) + `storedFoodMeasure(storedFoodId, position, name, grams)`. Only `source = 'custom'` rows exist so far. **#7**: cache Open Food Facts products in the same table with `source = 'openFoodFacts'` (FoodReference identifier = barcode, per-100 g values, package serving as a measure or via servingName/Grams), look barcodes up with one query over `storedFood.barcode` (normalise first; nothing normalises yet), and set `CustomFood.barcode` when manual entry follows a not-found scan. `Logbook.liveCustomFoods` filters out deleted rows. **#12**: reference ingredients by `FoodReference`; soft delete means a deleted Custom food's row (and Measures) still exists if a Recipe needs it (add an internal lookup that ignores `deletedAt`).
- **Search**: Custom foods are in the history group, logged or not; logged ones rank by use count like other history, unlogged count 0 uses. A logged Custom food is matched and shown by its *current* name/values; a deleted one leaves search though its Log entries still show (ADR 0003).
- **GRDB UUID gotcha (affects every table)**: `static let databaseUUIDEncodingStrategy = .lowercaseString` on a record does nothing — GRDB 7's hook is `static func databaseUUIDEncodingStrategy(for column: String) -> DatabaseUUIDEncodingStrategy`. So `logEntry`, `targets`, `weighIn` ids are actually stored as **16-byte blobs**, not text (the the relevant section/the relevant section notes are wrong). `storedFood` uses the real hook (text). Filtering by a UUID needs the same encoding as the stored value (`Column("id") == uuid.uuidString.lowercased()` for text; `deleteOne(db, id:)` matches blobs). Seeding rows with text UUIDs reads fine but blob-matching deletes/updates won't find them.
- **App**: `MacroMajor/CustomFoods/` (CustomFoodForm + section views, CustomFoodDraft, MeasureDraft). Entry points: "+" in the Add food sheet's toolbar (hidden while search is active), a "New Custom food" row under results, and the No results state; creating pushes the Portion screen for the new food. The Portion screen of a Custom food has an Edit (pencil) button; delete is at the bottom of the edit form. Custom foods start the Portion screen in their first Measure (the serving). Debug launch args: `-debugNewCustomFood YES` (opens the form 1 s after the Add food sheet appears; immediate presentation is dropped), `-debugEditCustomFood YES` (with `-debugOpenFirstFood YES`). `NutrientField` gained an optional `prompt:`.
- Simulator: a script that runs `pkill -f "[d]evicectl device appResize"` still kills itself if the pattern appears on the shell's own command line; put the resize steps in a script file and stop the session with `kill -INT %1`.

## Notes from ticket #21 (UUIDs as lowercase text)

- The the relevant section GRDB UUID gotcha is fixed: `LogEntryRow`, `TargetsRow`, `WeighInRow` now use `static func databaseUUIDEncodingStrategy(for:) -> .lowercaseString`, so **every user table stores ids as lowercase text**. New record types with UUID columns must use the same func (a `static let` is silently ignored).
- `fetchOne(db, id:)`, `deleteOne(db, id:)` and `filter(id:)` honour the hook (GRDB encodes the key with the record's strategy). Hand-written filters on a UUID column still need `Column(...) == uuid.uuidString.lowercased()`, since a bare `UUID` in an expression encodes as a blob.
- `PersistenceTests.everyUserTableStoresIdsAsLowercaseText` reads ids with the system `SQLite3` module (`typeof(id)`); extend it when adding a user table.

## Notes from ticket #11 (Saved meals)

- **Kit API** (`SavedMeal.swift`, `Logbook+SavedMeals.swift`): `SavedMeal { id, name, items: [Item], totals }`; `SavedMeal.Item(food:portion:)`, `Item(_ entry: LogEntry)` (keeps the entry's Food, Portion and kept nutrition; Quick adds come along as Quick add items), `Item(quickAdd:name:)`, `item.adjusted(to: Portion) -> Item?` (rescales kept nutrition; nil for Quick add/invalid). `logbook.createSavedMeal(named:items:)`, `updateSavedMeal(_:)`, `deleteSavedMeal(id:)`, `savedMeals()` (name order, `localizedStandardCompare`), `savedMealsUpdates()`, `log(_ savedMeal:, to: Meal, on: Day) -> [LogEntry]` (pass a copy with items adjusted/removed to log a variation; stored Saved meal unchanged). Errors `LogbookError.invalidSavedMeal` / `.savedMealNotFound`.
- Items keep a nutrition snapshot like Log entries (ADR 0003) and logging copies it; they don't re-read the Food. If Custom food edits (#6) or Recipes (#12) should flow into Saved meals, resolve current Foods at log time (needs a `FoodSearch.currentFood(for: FoodReference)` variant).
- **Storage** (migration `savedMeals`): `savedMeal(id, name, createdAt)` + `savedMealItem(savedMealId FK cascade, id, position, …same food/portion/nutrition columns as logEntry)`, primary key `(savedMealId, id)` so the same item value can sit in two Saved meals.
- **Search**: `FoodSearchResults.savedMeals` (first group, same MatchTier ranking, no use-count boost). The Add food sheet lists every Saved meal before anything is typed and hides the blank empty state then. `FoodPickerSheet` (Saved meal editor's "Add food") renders history + generic only — **new result groups (branded, OFF) must be added there too**.
- **App**: `MacroMajor/SavedMeals/` (SavedMealsView from Today's "…" menu, SavedMealEditor, LogSavedMealForm, SavedMealPortionForm, FoodPickerSheet). Meal sections have "Save as Saved meal" (opens the editor prefilled from the Meal's entries). Search rows: tap → review/adjust → Log; leading swipe / context menu "Log to <Meal>" logs as is in one tap. FoodSearchSheet's path is now a `NavigationPath` (Food and SavedMeal destinations).
- **Debug launch args**: `-openSavedMeals YES`, `-debugEditFirstSavedMeal YES`, `-debugSaveMeal <meal>`, `-debugOpenFirstSavedMeal YES` (with `-debugAddFoodMeal`; respects `-debugFoodQuery`), `-debugDropLastSavedMealItem YES`, `-debugAdjustFirstSavedMealItem YES`. Seed: `INSERT INTO savedMeal(id,name,createdAt) …; INSERT INTO savedMealItem(savedMealId,id,position,foodSource,foodIdentifier,name,portionKind,portionAmount,portionMeasureName,portionMeasureGrams,calories,protein,carbs,fat,…) …`.
- `devicectl device appResize start` run as `nohup … &` ended its session immediately here ("Session ended."); keeping stdin open works: `(sleep 45 | xcrun devicectl device appResize start -d <udid> --preferred-size 475x669 > log 2>&1) &`. Any merge that adds a migration wipes a DEBUG sim's DB on next launch (`eraseDatabaseOnSchemaChange`), so reseed after installing a merged build.

## Notes from ticket #19 (Text log)

- **Kit API** (`TextLog.swift`): `TextLogParser` protocol (`items(in:) async throws -> [TextLogItem]`), `TextLogItem` (name, quantity, unit, preparation, optional `meal`), `TextLog(parser:search:).proposal(for:meal:) -> [ProposedLogEntry]`, `ProposedLogEntry` (`food: Food?` nil = unmatched, `portion: Portion?` nil = unit the Food has no Measure for, `meal`, `nutrition`, `isReady`, `choose(_ food:)` re-resolves the Portion), `Logbook.log(_ proposal:on:)` (all-or-nothing; throws `TextLogError.entryNotReady`). `Logbook.now` is now internal (was private) so extensions can stamp `loggedAt`.
- **Matching**: searches name+preparation, then name; each level runs the query as written and with plural "s" stripped, merges history + generic, ranks by (all words whole, `MatchTier`, fewest extra name words, can the Food's Measures count the item, history first, search order). Weights (g, kg, oz, lb) never need a Measure; a bare count picks a size Measure preferring "medium"; leading counts in USDA Measure names ("1 medium (7" long)") are skipped.
- **Foundation foods often have no Measures** (e.g. "Blueberries, raw" 2346411, which replaced SR Legacy's with cup/berries Measures). Text log then flags "Choose a portion". A builder fix could borrow SR Legacy Measures for a Foundation food with the same name (#3 follow-up).
- **Foundation Models on the iOS 27.2 Simulator works** once the model finishes preparing: a fresh sim reported `unavailable(modelNotReady)` for a few minutes, then `available`. Real parses took well under 30 s. The model tends to say unit "count" for plain counts and to repeat the name as preparation; `OnDeviceTextLogParser` cleans both.
- **App**: `MacroMajor/TextLog/`. The Text Log button sits in Today's bottom bar after Day navigation (system overflow folds it into "…" on narrow widths when "Today" is also shown). `TextLogAvailability.isAvailable` gates it.
- **Debug launch options**: `-debugCannedTextLog YES` (fixed items, shows the button even when the model isn't available), `-debugTextLog "<sentence>"` (opens the sheet and finds foods; also suppresses first-launch setup), `-debugTextLogEntry N`, `-debugTextLogChooseFood YES`, `-debugTextLogDelay <s>`. `devicectl device appResize start` fails with "Resizing is not available on this device right now" while a sheet is up, so start the session first and let `-debugTextLogDelay` open the sheet after. Model availability is logged: `xcrun simctl spawn <udid> log show --last 1m --info --predicate 'category == "TextLog"'`.

## Notes from ticket #22 (SR Legacy Measures for Foundation foods)

- The builder now gives a kept Foundation food with no Measures the Measures of the SR Legacy food with the same `SearchText`-normalised name (`GenericFoodsBuildReport.foodsWithBorrowedMeasures`). Only exact name matches count: 32 foods gained Measures (e.g. "Blueberries, raw" 2346411: cup 148 g, berries 1.36 g), but **194 of 226 kept Foundation foods still have none** because their names differ from SR Legacy's ("Apples, fuji, with skin, raw", "Spinach, baby", "Mushrooms, white button"). Fuzzy or curated matching would be a separate ticket.
- The builder fixtures now include "Raspberries, raw" (Foundation 2000007 without portions, SR Legacy 100008 with cup/berries) and an SR "cup, sliced" portion on "Bananas, raw" 100001. Don't use "Blueberries, raw" in builder fixtures: TextLogTests relies on it having no Measure.

## Notes from ticket #15 (Wide-window dashboard)

- **Layout switch**: `DashboardWidth.minimum = 600` pt (`MacroMajor/Dashboard/DashboardWidth.swift`). TodayView measures its own width with `.onDashboardWidthChange { isWide = $0 }` (an `onGeometryChange` → Bool, so it only fires on crossing) and adds the panel with `.dashboard(isWide:) { DashboardPanel(…) }` on the List. The modifier is always applied (`HStack { content; if isWide { panel } }`), so the List keeps its identity: Day, scroll position and open sheets survive a switch (checked: Add food sheet opened narrow stays open after widening; `-debugDaysAgo 2` Day kept folded → 475 → 951).
- **#16**: add the week's Check-in as another `DashboardCard(title:) { … }` in `DashboardPanel`'s VStack. Cards are `bgSurface` + `border` hairline + `Radius.md`. The panel reads the selected `day` and `summary` from TodayView; `TrendWeight` observes Weigh-ins/units itself.
- **Widths the app actually sees** (logged from the app; geometry excludes safe areas and vertical bars): folded Duo outer **382 pt** (466 minus the vertical bar), `appResize` 475 → 475, any request from ~520 to 660 → **501**, then 680, 750, 850, 900, 951, 1280 as asked. So 600 can't be hit exactly on the simulator; nothing between 501 and 680 exists there. iPhone 17 landscape gets the dashboard.
- `appResize start` fails with "Resizing is not available on this device right now" if a sheet is up or the app isn't frontmost/settled; relaunch and retry. Screenshots of `--display=resizable` are sometimes stale/black right after `start`: nudge with `appResize set` to ±1 pt and back, then capture.
- **Don't `pkill -x devicectl`** or pattern-kill devicectl: other agents run their own sessions. Start the session with `&`, keep `$!`, and `kill -INT $pid`. `simctl launch --terminate-running-process` once hung 15 min on the Duo; wrap simctl calls in `timeout` and reboot only your own sim if it wedges.

## Notes from ticket #7 (Barcode scanning, Open Food Facts)

- **Kit API**: `Barcode(_ text)` is the one place barcodes are normalised (8–14 digits → Open Food Facts' form: strip leading zeros, pad to 8 or 13; UPC-A `012345678905` = EAN-13 `0012345678905` = GTIN-14 `00012345678905`). **#11**: normalise USDA `gtin_upc` with it too. `BarcodeLookup(logbook:openFoodFacts:).food(for:) -> BarcodeLookupResult` (`.found(Food, serving: Measure?)` / `.notFound(productName:)`); order is live Custom foods (newest first) → cached products → Open Food Facts. **#11**: insert the branded index lookup in `BarcodeLookup.food(for:)` where the comment says, before going online.
- **`OpenFoodFactsClient`** (actor; app shares `OpenFoodFactsClient.app`, placeholder `support@example.com` TODO in `MacroMajor/App/OpenFoodFactsClient+App.swift`): v3 `GET /api/v3/product/{code}?fields=…` (only the 10 fields listed in `productFields`), `User-Agent: MacroMajor/<CFBundleShortVersionString> (<email>)`, ephemeral session without cookies/cache. 429/503: up to 3 attempts, waits `Retry-After` or 1 s, 2 s (+0–50 % jitter), never waits > 10 s in front of the user; after giving up it throws `.rateLimited/.unavailable(retryAt:)` and refuses requests until then (default hold-off 60 s). Network errors are thrown as `URLError`. Injected `transport`/`sleep`/`now`/`jitter` for tests (`Tests/…/FakeOpenFoodFacts.swift` has canned v3 bodies). **#8 (Search more)**: add a search method to the same actor so the hold-off covers both; the transport seam is reusable.
- **Parsing**: per-100 g nutriments; kcal from `energy-kcal_100g`, else kJ/4.184; `*_serving` used when only that exists; sodium g→mg, else salt/2.5; numbers may arrive as strings. No kcal → `.notFound(productName:)` (prefills the Custom food name). Name is `"<product_name_en ?? product_name> (<first brand>)"` unless the brand is already in the name. ml treated as g (OFF gives drinks per 100 ml).
- **Storage** (no schema change): cached products are `storedFood` rows with `source = 'openFoodFacts'`, values **per 100 g** (`servingName`/`servingGrams` NULL), `barcode` canonical, Measures `serving` and `package` (names are stored constants; package dropped when it equals the serving). Re-fetch replaces the row. FoodReference identifier = canonical barcode. `FoodSearch.currentFood(for:)` resolves `.openFoodFacts`, and logged OFF products show in history with their current cached Measures. Scanned-but-never-logged products don't appear in search. `CustomFood.barcode` is normalised on save (`CustomFoodError.invalidBarcode`); `CustomFood.serving` is public.
- **App**: `MacroMajor/Scan/` (BarcodeScanSheet → ScanStage [DataScannerViewController wrapper | ScanUnavailableView] → ScannedFoodView product sheet → LogFoodForm starting at 1 serving; unknown → CustomFoodForm with `barcode:`). `LogFoodForm` gained `startingUnit:`. Entry points in the Add food sheet: toolbar button, blank-query empty state, a row above Saved meals when the query is blank, and the results footer. `INFOPLIST_KEY_NSCameraUsageDescription` added.
- **Debug launch args**: `-debugAddFoodMeal snacks -debugOpenScanner YES` (opens the scanner; on the Simulator that's the "Can't scan here" fallback), `-debugAddFoodMeal snacks -debugScanBarcode 3017624010701` (looks the code up as if scanned → product sheet; makes a real OFF request the first time). `0000000000017` gives a 404 → Custom food form.

## Notes from ticket #12 (Recipes)

- **Kit API** (`Recipe.swift`, `Logbook+Recipes.swift`): `Recipe(name:ingredients:yield:)`, `RecipeYield.servings(n)` / `.cookedWeight(grams:)`, `RecipeIngredient(food: Food, portion:)`. `logbook.createRecipe/updateRecipe/deleteRecipe(id:)` (soft delete), `recipe(id:)` / `recipe(for: FoodReference)` (nil once deleted). `RecipeError.blankName/.noIngredients/.invalidIngredient/.invalidYield/.notFound`. `recipe.food` is the loggable Food (`FoodReference(source: .recipe, identifier: lowercase uuid)`).
- **Ingredients keep their nutrition** (like Log entries, ADR 0003): each stores FoodReference, name, Portion and the Portion's nutrition. So a Recipe never needs the food DBs, survives a deleted Custom food or a missing branded pack, and editing a Custom food does **not** change Recipes that use it. `RecipeIngredient.keptFood` rebuilds the ingredient as a Food (its own Measure only) for changing its Portion. Recipes can be ingredients of other Recipes (no cycles possible since values are copied).
- **Yield maths**: total = sum of ingredients (extra nutrients sum the known values; nil only when no ingredient knows them). Servings: one Measure named `Recipe.servingName` ("serving", stored English, like USDA Measure names) weighing ingredient grams ÷ servings; grams logging counts the **raw** ingredient weight. Cooked weight: per 100 g = total ÷ cooked grams, no Measure (grams/ounces only).
- **Storage**: migration `recipes` → `recipe` (id text, name, searchName, yieldKind `servings`|`cookedWeight`, yieldAmount, created/updated/deletedAt) + `recipeIngredient` (recipeId, position, foodSource/foodIdentifier, name, Log-entry-style portion columns, nutrient columns). Both in `PersistenceTests.everyUserTableStoresIdsAsLowercaseText`.
- **Search**: live Recipes join Custom foods in the history group (logged or not, current name, leave search once deleted). `FoodSearch.currentFood(for:)` resolves `.recipe`. Saved meals (#11) can hold Recipes through the same Food path.
- **App**: `MacroMajor/Recipes/` (RecipeForm with its own NavigationStack and `RecipeRoute`: ingredient search → `IngredientPortionForm`; tap an ingredient to change its Portion; swipe to remove; Custom food can be made from ingredient search). `FoodSearchSection` is now generic over the pushed value (`destination:`; default pushes the Food). Add food sheet: "+" is a Menu (New Custom food / New Recipe) plus a "New Recipe" row under results. Portion screen has Edit Recipe (pencil) for Recipes and starts in the serving. `LogFoodForm` now takes `search:`.
- **Debug launch args**: `-debugNewRecipe YES` (with `-debugAddFoodMeal`), `-debugEditRecipe YES` (with `-debugOpenFirstFood YES`), `-debugIngredientQuery <text>` (pushes ingredient search in the Recipe form), `-debugOpenFirstIngredient YES`.
- Seeding Recipes for sim checks: insert into `recipe` and `recipeIngredient` (portionKind `grams`/`measure`, nutrient columns are for the whole ingredient Portion).

## Notes from ticket #18 (Apple Health sync)

- **Kit API**: `HealthSync(logbook:store:)` (actor) with `turnOn()` (asks permission, then on; resets the body-mass anchor), `turnOff()`, `sync()` (write pending + read Weigh-ins), `writePendingChanges()`, `readWeighIns()`, `writeChangesAsTheyHappen()` (observer the app runs for the process lifetime). `logbook.isHealthSyncOn()` / `healthSyncOnUpdates()`. Edge protocol `HealthStore` (no HealthKit types); the HealthKit adapter is `MacroMajor/Health/HealthKitStore.swift`. Tests use `Tests/MacroMajorKitTests/FakeHealthStore.swift` (replace-by-higher-version semantics, anchored body-mass events).
- **Outbox by SQLite triggers** (`HealthSyncRow`, migration `healthSync`): every INSERT/UPDATE/DELETE on `logEntry` and `weighIn` bumps a `healthSync` row's version, so **new writers need no Health code**: Saved meals, Text log, copies, Custom foods logging all sync automatically. Changes made while sync is off are written when it's turned on (including everything logged before). Imported Weigh-ins are recorded in `healthWeighInImport` and skipped by the weigh-in triggers, so they're never written back. If a ticket rebuilds `logEntry`/`weighIn` (e.g. table recreate in a migration), re-create the triggers.
- **UUID storage**: GRDB 7 ignores `static let databaseUUIDEncodingStrategy` (the API is `static func databaseUUIDEncodingStrategy(for column:)`), so ids in `logEntry`, `weighIn`, `targets` etc. are stored as **16-byte blobs**, not lowercase text as ADR 0002/notes say. Seeding with text ids still works (GRDB decodes both). Health sync copies ids raw in SQL and never depends on the encoding.
- **Health store layout**: each Log entry = one `HKCorrelation(.food)` with sync id `<entry uuid>` and version, plus one sample per nutrient with sync id `<entry uuid>.<energy|protein|carbs|fat|fiber|sugar|sodium>` (same version). Date = `loggedAt` when it falls on the entry's Day, else the Meal's usual time on that Day (8:00, 12:30, 15:30, 18:30). Name (`HKMetadataKeyFoodType`) = entry name or "Quick add". Weigh-ins = `.bodyMass` sample with sync id = Weigh-in uuid. Verified on the iOS 27.2 sim: re-saving with a higher version replaced the correlation **and** its children; predicate deletes removed both.
- `HKHealthStore.authorizationStatus(for:)` is a **synchronous XPC call**; calling it on the main actor hung the UI while healthd was busy. Keep it off-main (`@concurrent`).
- **Simulator checks**: `simctl privacy` has no Health service and DeviceHub can't be driven headless; editing `healthdb.sqlite`'s `authorization` table doesn't stick (healthd re-requests). What works: a throwaway XCUITest runner (xcodegen project, `XCUIApplication(bundleIdentifier:)`) that taps the sheet in **`com.apple.HealthPrivacyService`**: cell `UIA.Health.AuthSheet.AllCategoryButton`, button `UIA.Health.Allow.Button` (labelled "Continue", may need a swipe up), then iOS 27's second step "All Recorded Data and Future Data" + "Allow". Health app deep links: `x-apple-health://CategoryType/HKDisplayCategoryIdentifierNutrition` (and `…BodyMeasurements`); first launch shows onboarding (Continue/Next/OK). Read what Health stored from `data/Library/Health/healthdb_secure.sqlite` (`samples`, `quantity_samples`, `objects.type = 2` = deleted, `external_sync_ids.sid/version` = sync id/version, `associations` = correlation children). Debug launch args: `-debugTurnOnHealthSync YES`; `-debugScaleReadingKilograms 80.9` on a second install built with `PRODUCT_BUNDLE_IDENTIFIER=dev.scratch.ScaleApp` acts as "another app" writing body mass.

## Notes from ticket #20 (CSV export, attribution)

- **Kit API** (`Logbook+Export.swift`): `logbook.logEntriesCSV()` and `weighInsCSV()` return RFC 4180 text (CRLF, quoting only fields with `,` `"` or line breaks). The log file opens with two one-field credit records (USDA FoodData Central CC0 citation; ODbL notice for Open Food Facts with https://openfoodfacts.org, as OFF's re-use terms ask), then the header `Day,Meal,Food name,Food source,Food ID,Portion,Grams,Calories (kcal),…,Logged at`. Rows: oldest Day first, Meal order, then logged order. **Food source comes from `FoodReference.source` via `FoodSource.exportTitle`** (glossary names: Generic food, Branded food, Open Food Facts product, Custom food, Recipe); `food == nil` → "Quick add". A new `FoodSource` case won't compile until it gets an export title. Numbers: up to 2 decimals, POSIX, no grouping; times ISO 8601 with the user's offset. Weigh-ins: `Day,Weighed at,Weight (kg),Weight (lb)`. Export text is English on purpose (data, not UI).
- **App**: `MacroMajor/Export/ExportFile.swift` (Transferable, writes the CSV lazily to `tmp/Export/Macro Major Log <day>.csv` with a UTF-8 BOM for Excel), `Settings/DataSettingsSection.swift` (ShareLink for both files + "Sources and Licenses" link), `MacroMajor/Attribution/` (AttributionView, LicenseTextView, BundledLicense for Katagami OFL + GRDB MIT in `Resources/Licenses/`). `AttributionRoute` + `.attributionDestinations()`: any stack whose `FoodSearchSection` has a `credit:` must register it — the footer pushes `AttributionRoute.sources`. So those stacks need a `NavigationPath` (FoodPickerSheet and RecipeForm were switched from typed arrays). **#8 / #11**: give new Open Food Facts / branded result sections a `credit:` and register the destinations.
- **Debug launch args**: `-openSettings YES -debugOpenAttribution YES` (pushes Sources and Licenses), `-openSettings YES -debugWriteExport YES` (writes both files and logs their paths under category `Export`; the share sheet itself can't be driven headlessly).

## Notes from ticket #10 (Search more on Open Food Facts)

- **Endpoint**: Search-a-licious `GET https://search.openfoodfacts.org/search?q=<words> nutriments.energy-kcal_100g:>0&langs=en&boost_phrase=true&page_size=20&fields=<#7's productFields>`. The `nutriments.energy-kcal_100g:>0` Lucene clause is what makes hits carry nutriments (without it most hits had none); with it, hits include `salt_100g`/`sodium_100g` too, in the same shape as v3 products, so #7's `Product` decoder parses them and a logged hit is cached **without a second request**. Brands come back as lowercase tags (`dannon`, sometimes `xx:Chobani`): the prefix is stripped and all-lowercase brands capitalised. Some hits have 20-digit codes; they're dropped (can't be kept by `Barcode`). Legacy `cgi/search.pl` answered **503 "unusually high demand, or not available to anonymous users"** on 2026-12-01; don't use it. Products with energy only in kJ are excluded by the filter (known trade-off).
- **Kit API**: `OpenFoodFactsClient.products(matching:) async throws -> [Food]` (public; `[]` = nothing found; throws `OpenFoodFactsError.rateLimited/.unavailable` or `URLError`). Typed Lucene syntax is stripped (`OpenFoodFactsClient.searchWords(in:)`), text lowercased; blank → `[]` with no request. 429/503 backoff is the same private `send` as barcode lookups, so a hold-off from either blocks both. On top, searches have a **local allowance of 10 per rolling minute** (retries count); the 11th throws `.rateLimited(retryAt: oldest + 60 s)` without a request and without blocking barcode lookups. `Configuration.searchURL` (default `https://search.openfoodfacts.org`).
- **Caching**: `Logbook.log(_ food:…)` now keeps any `.openFoodFacts` Food in the same write (rewrites the cached row only when it differs), so every logging path caches. `logbook.keepOpenFoodFactsProduct(_ food:)` is public for pickers that don't log (Saved meal editor uses it on add). Products only seen in results are not kept. `OpenFoodFactsProduct(_ food:)` rebuilds a product from a Food via the `serving`/`package` Measure names.
- **App**: `MacroMajor/AddFood/SearchMore*.swift` — `SearchMore` (@Observable, one per sheet, phase per trimmed query; stale answers for other text are ignored), `SearchMoreSection` (button → progress → `FoodSearchSection` "Open Food Facts" / "nothing for" row / failure row + Try Again), `SearchMoreFailure` (rate-limited, busy, offline, other; with retry time). Shown below local results once they answer the typed text; when local results are empty, `FoodSearchEmptyState(onSearchMore:)` offers it instead (prominent), and the overlay hides once Search more has a phase. The keyboard's Search key also runs it (`onSubmit(of: .search)`). Wired into `FoodSearchSheet` and `FoodPickerSheet`; **not** into #12's `IngredientSearchView` (follow-up; Recipe ingredients keep nutrition, so they'd need no caching). OFF results start the Portion screen in grams like history OFF products (scans start at 1 serving); a follow-up could start any OFF Food at its serving.
- **Debug launch args** (`DebugLaunchOptions+SearchMore.swift`): `-debugSearchMore YES` presses Search more once local results for `-debugFoodQuery` arrive; `-debugOpenFoodFactsSearch results|empty|rateLimited|unavailable|offline` answers searches with canned replies (`App/CannedOpenFoodFactsSearch.swift`), barcode lookups still go to the network. Queries: `kefir` has 2 local results (section visible without scrolling), `skyr` has none (empty state).

## Notes from ticket #16 (Weekly Check-in)

- **Day marks** (`DayMark.swift`): `logbook.markDay(_ day, as: DayMark?)` (`.incomplete` / `.complete` / `nil` clears); `DaySummary.mark` and `DaySummary.isLoggedDay` (entries and not incomplete, or empty and complete). Table `dayMark(id text uuid, day unique, mark)`, migration `dayMarks`. The Check-in counts Logged days with `LoggedDayIntake.fetch(from:through:in:)` (SQL over `logEntry` + `dayMark`); keep it in step with `isLoggedDay` if the rule changes.
- **Check-in API** (`CheckIn.swift`, `Logbook+CheckIn.swift`): `checkInStatus()` / `checkInStatusUpdates()` → `CheckInStatus` (`.needsSetup`, `.waiting(until:)`, `.due(CheckIn)`, `.upToDate(last: CheckInRecord, next:)`); `accept(_:) -> Targets`, `decline(_:)` (on a held Check-in it records `.held`); `checkInWeekday()` (Calendar weekday 1 = Sunday; defaults to setup's weekday) / `setCheckInWeekday(_:)`. Constants on `CheckIn`: `firstCheckInWait` 14, `windowLength` 21, `minimumLoggedDays` 5, `minimumWeighInDays` 3, `maximumCalorieChange` 200, **`blendWeight` 0.5** (reasoning in the doc comment).
- **Rules as built**: the due Check-in is the latest chosen weekday ≤ today that's ≥ setup + 14 and ≥ the last answered Check-in + 7 (several missed weeks → one Check-in; moving the weekday never gives two within a week). Data windows end the Day before the Check-in Day; the 21-day window starts no earlier than setup. Minimum data counts **Days with a Weigh-in**, not readings. Trend change runs from the trend on the Day before the window (or the first trend Day inside it) to the window's last Day. Estimate = mean intake on Logged days − ΔTrend × 7,700 ÷ days; Expenditure = previous + 0.5 × (estimate − previous), rounded. Calories = Expenditure + Goal change, clamped to today's target ± 200, then `CalorieTarget` floor (floor wins). Grams from the Macro split at today's body weight. Accept writes Targets **from today** (the Day answered) and saves Expenditure; **decline also saves the new Expenditure** (only Targets are kept); held changes nothing. Re-running setup restarts the 14-day wait (setup day moves).
- **Storage**: table `checkIn` (id text uuid, `day` unique, `decision`, `answeredOn`, recent counts, the proposal's numbers or NULL), migration `checkIns`; setting key `checkInWeekday`.
- **App**: `MacroMajor/CheckIn/` (`CheckInSheet`, sections, `TargetChangeRow`, `CheckInStatusSummary`, `CheckInOverview` = observer + sheet). Due Check-in auto-opens once per launch from TodayView (`offerDueCheckIn`); the dashboard card sits between Macros and Weight; Settings has a Check-in section (weekday picker + the same overview). Day marks: Today's "…" menu (`DayMarkButton`) and a note row under the remaining summary (`DayMarkNote`). Debug: `-debugCheckInDelay <s>` delays the launch sheet so `appResize start` can run first; any other debug screen option suppresses it.
- Seeding a due Check-in on a sim: set up 15 days ago via the `setting` rows from the relevant section with `"day"` = today − 15, a `targets` row from that day, then 14 days of `logEntry` + `weighIn` rows (script used: one `INSERT` per Day). Insert a `checkIn` row to see the answered state.

## Notes from ticket #8 (Branded foods index)

- **Download**: `FoodData_Central_branded_food_csv_2026-10-29.zip` (431 MB) is in `data/usda/`, unzipped beside it (`branded_food.csv` 961 MB, `food_nutrient.csv` 1.5 GB, 2,010,212 records, only `branded_food` rows). Real `serving_size_unit` values: `g`, `ml`, `GRM`, `MLT`, `GM`, plus junk `MG`/`IU`/`MC`/empty. `gtin_upc` is mostly 12 or 14 digits with a few hundred malformed ones. Household servings use GS1 codes such as `1 ONZ` (oz) and `8 OZA` (fl oz). 98 % of records are older versions of another record with the same barcode.
- **Build**: `scripts/build-branded-foods.sh [out]` → `~/Library/Developer/MacroMajor/BrandedFoods.sqlite` by default (not committed). Takes about 8 min and 2.2 GB RSS; the output is **95.4 MB** (food table 72 MB, FTS 14 MB, barcode table 9.5 MB) with 396,466 Foods and 427,057 barcodes. Details are in `docs/branded-foods-index.md`.
- **Kit API**: `BrandedFoodsIndex.open(at:)`, `.food(for: FoodReference)`, `.food(for: Barcode) -> (food, serving)?`, `BrandedFoodsIndex.fileName`, `.minimumQueryLength` (3; Branded search skips shorter queries because ranking took 150–300 ms on a Mac). `FoodSearch(logbook:genericFoods:brandedFoods:)` (defaults to nil), `.brandedFoods` (public), `.isBrandedFoodsAvailable`, `FoodSearchResults.brandedFoods`. `BarcodeLookup(logbook:brandedFoods:openFoodFacts:)` checks the index first. `currentFood(for:)` resolves `.branded`. Logged Branded foods show in history as they are now.
- **Identity**: FoodReference identifier = canonical `Barcode` digits of the product's newest package size (FDC ids change on every USDA update). The `barcode` table maps every package size's code → food id, so any of them resolves.
- **Names** include the brand: "Greek Yogurt, Vanilla (Chobani)", like OFF products. Serving Measure is named `"serving, <household>"` ("serving, 2 Tbsp") or just `"serving"`; the Portion screen starts in it for Branded foods.
- **Ranking (all groups)**: `MatchTier` now has 5 tiers: exact, whole-word prefix, prefix, whole-word other, other. `MatchTier.sql(rankingColumn:query:)` gives the same tiers as SQL; both food DBs use it. A plain plural ("s"/"es") counts as the whole word, so "banana" still ranks "Bananas, raw" first, while "egg" puts "Eggs"/"Egg whites" above "Eggnog".
- **App**: `BrandedFoodsIndex.developmentCopy()` opens `Application Support/FoodData/BrandedFoods.sqlite` from the app container. Use `scripts/install-branded-foods.sh <udid>` for simulators; the doc has the devicectl command for devices. #9 should replace `developmentCopy()` in `MacroMajorApp`. The Add food sheet, Saved meal food picker and Text log food picker all show a "Branded foods" section. **#10**: add new result groups to all three.
- **Debug**: `-debugAddFoodDelay <s>` opens the Add food sheet after a delay, so `appResize start` can begin first. A session piped from `(sleep 90 | devicectl … appResize start …) &` kept running after the pipe closed; stop it with `kill -INT <its pid>`. The final full index is cached at `data/branded/BrandedFoods.sqlite` (95.4 MB, 2026-10-29 release); copy it rather than rebuilding (8 min).

## Notes from ticket #17 (Reminders)

- **Kit API** (`Reminders.swift`, `Reminder.swift`, `NotificationScheduler.swift`, `Logbook+Reminders.swift`): `Reminders(logbook:notifications:)` actor with `turnOn(_ ReminderKind)` (asks permission; throws `ReminderError.notificationsDenied` and stays off if refused **or if scheduling then fails**), `turnOff`, `setTime(_ TimeOfDay, for:)`, `reschedule()` (never asks; passes run one at a time), `keepScheduled()` (ValueObservation over settings + Check-in schedule; app runs it for the process lifetime), `notificationAuthorization()`. `logbook.reminderSettings()` / `reminderSettingsUpdates()`; setting key `reminders` (JSON, both off by default, times kept while off). Edge protocol `NotificationScheduler`; fake in `Tests/…/FakeNotificationScheduler.swift`.
- **Schedule**: weigh-in = one repeating daily calendar trigger. Check-in = one non-repeating request per Check-in Day (`Reminders.checkInRemindersAhead` = 4), from `CheckInSchedule` (extracted from `checkInStatus` in `Logbook+CheckIn.swift`; status and reminders now share the Day rules): waiting/up to date → the next Check-in Day; due → each Check-in weekday from today (unanswered stays due). Days whose time has passed are skipped. Identifiers `reminder.<kind>.<day|daily>.<HH:MM>`, diffed against pending, so unchanged reminders aren't re-added. Topped up on launch/foreground (`RootView`).
- **App**: `MacroMajor/Reminders/` (`UserNotificationScheduler`, notification copy in `ReminderKind+Notification`, `@Entry var reminders`, DEBUG `StubNotificationScheduler`), `Settings/ReminderSettingsSection` + `ReminderRow` + `NotificationsDeniedNote` (Open Settings → `UIApplication.openNotificationSettingsURLString`). Debug: `-debugNotifications denied`; `-openSettings YES -debugSettingsDelay <s>` opens Settings late so `appResize start` can run first.
- **iOS 27**: `UNUserNotificationCenter.add` throws `UNErrorDomain` **2003 "Source is not authorized"** when not allowed (iOS ≤ 26 silently accepted); the adapter maps it (and code 1) to `.notificationsDenied`. Requesting authorization from a launch `.task` before the UI settled never showed the prompt and left that sim's install refusing adds even after a later Allow (fresh install fixed it), so ask only from user actions.
- **Answering the permission prompt headlessly**: `simctl privacy` has no notifications service. A throwaway xcodegen UI-test project works (`scratchpad/uitest-t17/`: `XCUIApplication(bundleIdentifier:)`, tap the switch, then `springboard.alerts.buttons["Allow"]` / `"Don’t Allow"` (curly apostrophe)). xcodebuild passes `TEST_RUNNER_FOO` to the runner as `FOO`. XCUITest taps miss the app while it lives on the `appResize` resizable display, so use launch-arg delays there instead.

## Notes from ticket #9 (Branded foods asset pack)

- **Kit API**: `BrandedFoodsPack` (`@MainActor @Observable`, `init(source:)`, `state: BrandedFoodsState`, `refresh()`, `followUpdates()`, `apply(_:)`), `BrandedFoodsState` (`.available(index)` / `.downloading(fractionCompleted:)` / `.notDownloaded`, `.index`), `BrandedFoodsPackSource` (@MainActor protocol: `localIndexURL()`, `download()`, `downloadUpdate() -> Bool`, `updates()`). `FoodSearch(logbook:genericFoods:brandedFoods: BrandedFoodsState)` + `.brandedFoodsState`; the old `BrandedFoodsIndex?` init still works. `BrandedFoodsIndex` is now `Equatable` by open connection identity.
- **App**: `MacroMajorApp` owns `@State BrandedFoodsPack(source: AssetPackBrandedFoodsSource())`; RootView runs `followUpdates()` and calls `refresh()` on each `.active`. `TodayView(brandedFoods: BrandedFoodsState)`. New search screens should add `BrandedFoodsPendingSection(state: search.brandedFoodsState)` after their Branded foods group (when results aren't empty), pass `brandedFoods: search.brandedFoodsState` to `FoodSearchEmptyState`, and re-search on `.onChange(of: search.brandedFoods)`.
- **Extension target** `AssetPackDownloader` (hand-written in the pbxproj: product type `com.apple.product-type.extensionkit-extension`, `wrapper.extensionkit-extension`, embedded by a Copy Files phase `dstSubfolderSpec = 16`, `dstPath = "$(EXTENSIONS_FOLDER_PATH)"`, plus a target dependency). No `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` there (the protocol's requirements are nonisolated). App Group `group.com.xchrisbailey.MacroMajor` in both entitlements; BA keys in `MacroMajor/Info.plist`.
- **Verified on the iOS 27.2 Simulator**: Managed Background Assets works there with a dev URL override. The override is the defaults key `MBAURLOverride` in domain `com.apple.backgroundassets.managed` (`xcrun simctl spawn <udid> defaults write …`); the CA goes in with `xcrun simctl keychain <udid> add-root-cert`. `ba-serve` takes a keychain identity; a throwaway keychain temporarily added to the user search list works (macOS can't import OpenSSL 3+ default PKCS#12; use `-keypbe PBE-SHA1-3DES -certpbe PBE-SHA1-3DES -macalg sha1`). `ba-serve`'s `--asset-pack-versions` must come **after** the paths. Without an override, a Debug build's download fails with HTTP "Not Found" (→ `.notDownloaded`).
- **Gotchas found**: (1) `AssetPackManager.url(for:)` makes a new staging copy per call and replaces the previous one; SQLite connections on a replaced copy failed FTS5 with "vtable constructor failed" → the app clones each copy into `Caches/BrandedFoodsIndex/` and opens the clone. `url(for:)` can also return a path when the pack isn't downloaded (check the file exists). (2) `checkForUpdates()` schedules the update itself; adding `ensureLocalAvailability(requireLatestVersion: true)` cancels/reschedules it and fails with BAErrorDomain 100 "already scheduled" → wait on `statusUpdates` instead. (3) The status-update sequence can end after a download finishes. (4) Pack data and the cached manifest survive an app uninstall on the Simulator; use `-debugRemoveBrandedFoodsPack YES` to force a new first download.
- Docs: `docs/branded-foods-asset-pack.md` (local testing recipe and Chris's App Store Connect steps). Packaging: `scripts/package-branded-foods.sh` → 35.1 MB `.aar`, cached at `data/branded/BrandedFoods.aar`.

## Notes from the review fixes (branch fix/review)

- **Search screens share one model**: `FoodSearchModel` (@Observable: query, results, resultsQuery, errorMessage, `request` for `.task(id:)`, `searchAgain()`, `run(_ search:)` with the 120 ms debounce, owns `SearchMore`; options `includesSavedMeals`, `excluding:`), `FoodSearchResultsSections` (groups + credits + Branded pending + Search more), `FoodSearchPick` (`.push(destination)` / `.choose(callback)`), `FoodSearchEmptyState(model:search:…)`. Kit: `FoodSearchResults.foodGroups` (ordered, non-empty; `FoodGroup.Kind` is `Int`-raw in display order) and `.firstFood`. A new result group = a `Kind` case + its title/credit in `FoodGroupKind+Title.swift`. Text log's stack now uses `NavigationPath` and registers `attributionDestinations()`.
- Text log matching uses every food group (history 0, generic 1, branded 2 as the tie-break); `Logbook.log(_ proposal:on:)` keeps chosen Open Food Facts products. Kept OFF products are in history even if never logged.
- `Food.servingMeasure`: where the Portion screen starts (Custom/Recipe/Branded first Measure, OFF "serving" only, Generic nil). Saved meal picker now starts there too.
- `updateLogEntry(_:portion:macros:meal:day:)` edits a Quick add's Macros (`LogbookError.notAQuickAdd` for Food entries).
- `RecipeYield` is now a struct (`servings: Double?`, `cookedGrams: Double?`; `.servings(_)` / `.cookedWeight(grams:)` still work). Migration `recipeCookedWeight` adds `recipe.cookedGrams` (used only with yieldKind `servings`).
- Check-ins: start Day = setup's Day, else the first Log entry's (`CheckInStatus.notStarted` replaces `.needsSetup`); no prior Expenditure → first Check-in takes its estimate unblended (`Proposal.previousExpenditure` is optional). Re-running setup after a Check-in recorded an Expenditure keeps it and the schedule (`StoredSetup.checkInStartDay`); `logbook.learnedExpenditure()`.
- Debug key renamed: `-debugOpenSavedMeals YES` (was `-openSavedMeals`). `openSettings`, `openWeight`, `logWeighIn`, `runSetup` still have no `debug` prefix.
- Duo sims: create with runtime `com.apple.CoreSimulator.SimRuntime.iOS-27-2-iPhone19-4` (the plain iOS 27.2 runtime says "Incompatible device"). Folded screenshots need `--display=1`; `appResize set -d <udid> --preferred-size WxH` changes a running session's size.

## Notes from ticket #25 (mono barcode digits)

- `.bedrockType(_:)` returns `some View`, so `Text("… \(Text(x).bedrockType(.body.numeric))")` interpolates a view description. For a styled run inside one Text use `Text(x).font(.bedrock(.body.numeric, fontSet: fontSet, bold: legibilityWeight == .bold))` with `@Environment(\.bedrockFontSet)` and `@Environment(\.legibilityWeight)` (see `LookupProgress`, `WeightChart`). Scales with Dynamic Type via `relativeTo:`; no tracking/line-height (fine for a run).
- The scan lookup pill shows for well under a second; to screenshot it, temporarily add a `Task.sleep` before `lookup.food(for:)` in `BarcodeScanSheet.runLookup()` (don't commit).

## Notes from ticket #24 (Weigh-in reminder skips weighed-in Days)

- The weigh-in reminder is now one `.once(Day, time)` request per Day for `Reminders.weighInDaysAhead` (30) Days from today, skipping Days with any `weighIn` row (Health imports included) and Days whose time has passed. `ScheduledReminder.Trigger.daily` is gone; old installs' `reminder.weighIn.daily.HH:MM` request is removed as stale on the first reschedule. Max pending = 30 + 4 Check-in = 34 (< iOS's 64).
- `scheduledRemindersUpdates()` reads the `weighIn` table only while the weigh-in reminder is on, so logging/editing/deleting a Weigh-in or a Health import reschedules through `keepScheduled()` with no extra wiring; RootView's foreground `reschedule()` tops the window up.
- Test helper: `FakeNotificationScheduler.waitUntil { … }` (pair with `.timeLimit`).

## Notes from ticket #23 (FNDDS, Foundation Measure sources, search aliases)

- **FNDDS**: latest release is `FoodData_Central_survey_food_csv_2024-10-31` (FNDDS 2021–2023; no newer survey release listed on 2026-12-01), complete, cached in `data/usda/`. 5,432 `survey_fndds_food` rows. Differences from Foundation/SR: `food_nutrient.nutrient_id` holds the **legacy nutrient number** (208 energy, 203 protein, 204 fat, 205 carbs, 291 fiber, 269 sugars, 307 sodium, 606 sat fat), not the id; portions have empty `amount`, unit 9999, the text in `portion_description` ("1 cup (8 fl oz)", "1/2 bagel") and a numeric code in `modifier`. The builder skips "Quantity not specified", "Guideline amount …", "… yields" and ranges like "1-3 ring …".
- **Builder**: `GenericFoodsBuilder(foundation:srLegacy:fndds:foundationMeasureSources:searchAliases:)`. Precedence on same normalised name: Foundation > SR Legacy > FNDDS. Reviewed files in `scripts/`: `foundation-measure-sources.csv` (171 rows: Foundation food → SR Legacy/FNDDS food whose Measures it takes; applied before same-name borrowing, so it wins) and `generic-food-aliases.csv` (`flat white` → FNDDS "Coffee, Latte"). Both check id **and** name against the releases and fail the build on a mismatch (`FoodDatabaseBuilderError.invalidMeasureSource/.invalidAlias`), so a new USDA release needs a re-review. Candidate generation for the mapping was a throwaway token-overlap script; only reviewed rows are committed.
- **Schema v2**: `food.aliases` (text, never shown) is indexed by FTS5 alongside `name`; alias-only matches rank in the `other` tier.
- **Numbers** (2026-12-01 build): 13,342 foods, 12,985 with Measures, 30,153 Measures, 3.4 MB (1.0 MB gzip). 32 Foundation foods still have no Measures (no sensible source: odd flours, frozen seafood, steel-cut oats, …; listed by the build). The DB had 203 Foundation foods without Measures before (the #22 note said 194).
- Fixture names to avoid in other tests' queries: FNDDS fixture adds "Coffee, Latte", "Spinach, raw", "Bagel, plain", "Creme fraiche", "Broccoli, raw", "Cream, heavy"; Foundation adds "Spinach, baby", "Apples, fuji, with skin, raw", "Fonio, grain, dry, raw", "Cream, heavy"; SR adds "Apples, raw, with skin", "Cream, fluid, heavy whipping".
## Notes from ticket #68 (Log links)

- **Kit API**: `LogLink(url:calendar:) throws(LogLinkError)` parses `macromajor://log`; `name`, per-serving `Nutrition`, `servings` (default 1), `meal`/`day` (nil = sheet suggests), `source`, `estimated`, plus `givenNutrients` so the sheet can mark Macros the link left out. `defaultEntryName` / `entryName(for:locale:)` build the "Shakshuka (1.5 servings)" name; `Nutrition.scaled(by:)` is now public. Errors: `.notALogLink`, `.invalidNumber(_)`, `.invalidServings`, `.invalidMeal(_)`, `.invalidDay(_)`, `.invalidFlag(_)`, `.noNutrition`.
- **Quick add**: `Logbook.quickAdd(_:name:to:on:fiber:sugar:sodium:saturatedFat:)` keeps extra nutrients; zero Macros are allowed when an extra nutrient is above zero. Health sync and CSV export already read `entry.nutrition`, so they needed no changes.
- **App**: `LogLinkSheet` (source/estimate note, Meal and Day pickers, `ServingsField`, name, editable per-serving Macros/extras with "Missing" prompts, live `LogLinkTotalSection`). `TodayView.openLogLink` presents it via `.onOpenURL`, defers while setup is up (`deferredLogLink`, presented in `setupDismissed`), closes any open sheet first and waits 350 ms so SwiftUI doesn't drop the replacing sheet, and shows invalid links in an alert.
- **Simulator**: `xcrun simctl openurl` now raises the system "Open in Macro Major?" prompt, which can't be tapped headlessly. Use `-debugLogLink "<url>"` instead (with `-debugLogLinkDelay <s>` to let `appResize start` run first). Verified on iPhone 17 (light/dark, partial Macros, invalid link, setup deferral, sheet replacement) and iPhone Duo (folded, `appResize` 475 and 951).

## Notes from ticket #69 (Log link hardening)

- **Lifecycle**: `LogLinkInbox` (MacroMajorKit) decides what happens to an incoming link: `.show` when nothing is in the way, `.hold` while Setup is up, `.afterDismissal` when Today presents something (or the link it replaced is still going away). `TodayView.deliver` closes every Today presentation — the Log link sheet and both alerts included — waits 350 ms, then calls `dismissalFinished()`. The newest link always wins, and `LogLinkInboxTests` covers the transitions.
- **Sheet identity**: `.sheet(item:)` kept the presented view when the item changed, so a second link showed the first sheet's typed values (name, servings, macros). `TodayPresentations` puts `.id(incoming.id)` on `LogLinkSheet` so a replacing link gets fresh `@State`.
- **Missing Macros**: `NutrientField.isMissing` shows a `MissingValueBadge` ("Missing" in `Colors.warningText` on `Colors.warningSubtle`) while the field is empty and the link left it out; typing a number clears it. `estimated` uses the info tokens (`infoText` on `infoSubtle`); `source` stays muted, so an estimate reads as a confidence note rather than a fault.
- **Simulator**: `-debugSkipSetupAfter <s>` skips Setup exactly as its Skip button does, so a link held for Setup can be seen taking the first sheet; `-debugSecondLogLink "<url>"` offers a second link 3 s after `-debugLogLink` to check replacement. Both are Debug only.

## Simulator & headless checks

- **Locked Mac screen (`CGSSessionScreenIsLocked == true`)**: `agent-desktop` UI taps fail when the screen is locked, and macOS host-app test runners hang behind the lock shield (`elementWindow(0) is lower than shield(2001)`). Check screen lock state before relying on GUI automation.
- **`xcrun simctl openurl` on iOS 26/27 Simulator**: raises SpringBoard's `"Open in \"Macro Major\"?"` confirmation modal, which cannot be tapped headlessly when locked. Verify `CFBundleURLTypes` routing with `simctl openurl`, then exercise the destination sheet via `DebugLaunchOptions` (`-debugLogLink` etc.).

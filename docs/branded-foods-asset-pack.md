# Branded foods asset pack

The branded foods index (docs/branded-foods-index.md) ships as an Apple-hosted asset pack, `BrandedFoods`, through Managed Background Assets (ADR 0001). The app stays small, and the index can be refreshed twice a year without an app update.

## How it works

- `AssetPacks/BrandedFoods/manifest.json`: pack ID `BrandedFoods`, one file (`BrandedFoods.sqlite`), iOS only, **prefetch** download policy on first install and on app updates. The system starts the download while the app installs, and the app can open before it finishes.
- `AssetPackDownloader/`: the Background Download extension (`com.xchrisbailey.MacroMajor.AssetPackDownloader`, ExtensionKit, embedded in `MacroMajor.app/Extensions/`). It's an empty `StoreDownloaderExtension`, so the system's default behaviour applies. StoreKit is imported only for this protocol (AGENTS.md allows StoreKit here).
- App Group `group.com.xchrisbailey.MacroMajor` on both targets. The app's Info.plist has `BAAppGroupID`, `BAHasManagedAssetPacks` = YES and `BAUsesAppleHosting` = YES, and no other BA keys.
- `MacroMajorKit/BrandedFoodsPack`: an `@Observable` model the app owns, with a state of `.unknown` until the first `refresh()`, then `.available(index)`, `.downloading(fractionCompleted:)` or `.notDownloaded`. Search skips Branded foods until the index is available. Search results show a "Branded foods" note, and the empty state adds one line. `refresh()` runs on launch and each time the app comes to the front. It downloads the pack if it's missing, or downloads a newer version if `checkForUpdates()` finds one, and then reopens the index. Open search sheets search again when the index changes.
- `MacroMajor/App/AssetPackBrandedFoodsSource.swift`: the Background Assets side.
  - `AssetPackManager.url(for:)` makes a **new staging copy on every call** and replaces the previous one. A database still reading the replaced copy failed its full-text searches with "vtable constructor failed: foodSearch" right after the first download. So the app clones each copy into `Library/Caches/BrandedFoodsIndex/` (APFS clone, no extra space) and opens the clone. Clones from earlier launches are deleted at the first open of a launch, and the folder is made again before each copy, since the system can purge Caches while the app runs.
  - `checkForUpdates()` schedules the update download itself. Calling `ensureLocalAvailability(requireLatestVersion: true)` on top of that cancels and reschedules it, and then it fails with "already scheduled". The app waits for the pack's status updates instead.
  - On iOS 26.0–26.3 a refreshed pack is opened at the next launch. On 26.4 and later, `refresh()` waits for it and opens it at once.
- **Debug builds** still use the development copy (`scripts/install-branded-foods.sh`) when the asset pack isn't on the phone, so Simulator work doesn't need the pack. Release builds don't look for it.

Debug launch arguments (`MacroMajor/App/DebugLaunchOptions+BrandedFoods.swift`):

- `-debugBrandedFoods downloading` or `-debugBrandedFoods notDownloaded` holds the pack in that state, to check the notes.
- `-debugRemoveBrandedFoodsPack YES` deletes the downloaded pack at launch, so the next launch downloads it again.

## Build the pack

```sh
scripts/build-branded-foods.sh                 # the index, ~8 min (docs/branded-foods-index.md)
scripts/package-branded-foods.sh               # → .build/asset-packs/BrandedFoods.aar
scripts/package-branded-foods.sh index.sqlite out.aar
```

From the 2026-10-29 release, the 95.4 MB index packs into a 35.1 MB `.aar`.

## Test it locally (no Apple account needed)

Verified on the iOS 27.2 Simulator on 2026-12-01. These steps covered a first download, the app picking up a refreshed pack (version 0 → 1) while a search sheet was open, and the "still downloading" note. Background Assets only downloads over HTTPS, so `ba-serve` needs a certificate the Simulator trusts. A throwaway CA made with `openssl` works. Keep it out of the login keychain.

```sh
T=$(mktemp -d)   # certificates and a throwaway keychain
cd "$T"
openssl req -x509 -newkey rsa:2048 -nodes -keyout ca.key -out ca.pem -days 30 \
  -subj "/CN=MacroMajor BA Test CA" \
  -addext "basicConstraints=critical,CA:TRUE" -addext "keyUsage=critical,keyCertSign,cRLSign"
openssl req -newkey rsa:2048 -nodes -keyout leaf.key -out leaf.csr -subj "/CN=localhost"
printf "subjectAltName=DNS:localhost\nextendedKeyUsage=serverAuth\nkeyUsage=critical,digitalSignature,keyEncipherment\nbasicConstraints=CA:FALSE\n" > leaf.ext
openssl x509 -req -in leaf.csr -CA ca.pem -CAkey ca.key -CAcreateserial -out leaf.pem -days 30 -extfile leaf.ext
# macOS's importer needs the legacy PKCS#12 algorithms.
openssl pkcs12 -export -keypbe PBE-SHA1-3DES -certpbe PBE-SHA1-3DES -macalg sha1 \
  -inkey leaf.key -in leaf.pem -certfile ca.pem -out leaf.p12 -passout pass:batest -name localhost

# A separate keychain, added to the search list only while ba-serve runs.
security create-keychain -p batest "$T/ba.keychain-db"
security unlock-keychain -p batest "$T/ba.keychain-db"
security import leaf.p12 -k "$T/ba.keychain-db" -P batest -A
security list-keychains -d user        # note the current list to restore it later
security list-keychains -d user -s ~/Library/Keychains/login.keychain-db "$T/ba.keychain-db"

# Serve the pack. Paths come before --asset-pack-versions; bump the version to test a refresh.
xcrun ba-serve /path/to/BrandedFoods.aar --asset-pack-versions 0 \
  --host localhost --port 58443 --choose-identity-automatically &

# Point the Simulator at it. This is the defaults key behind Settings > Developer > Background Assets Testing.
xcrun simctl keychain <udid> add-root-cert "$T/ca.pem"
xcrun simctl spawn <udid> defaults write com.apple.backgroundassets.managed MBAURLOverride https://localhost:58443
```

Then install a Debug build **without** a development copy in its container, and launch it. The system logs "installed for development; checking for a URL override…", downloads the pack, and Branded foods appear in search. To watch it:

```sh
xcrun simctl spawn <udid> log stream --level info \
  --predicate 'process == "MacroMajor" AND (subsystem BEGINSWITH "com.apple.backgroundassets" OR subsystem == "com.xchrisbailey.MacroMajor")'
```

- **Refresh:** restart `ba-serve` with a higher `--asset-pack-versions`, then send the app to the background and bring it back (`xcrun simctl launch <udid> com.apple.Preferences`, then launch the app again). The log shows "will be updated from version 0 to 1", and open searches show the new index.
- **Purging Caches:** with the pack downloaded, delete `Library/Caches/BrandedFoodsIndex/` from the app's data container (`xcrun simctl get_app_container <udid> com.xchrisbailey.MacroMajor data`), then repeat the refresh above. A new `.sqlite` clone appears in the folder and search still finds branded foods, because the folder is made again before the copy.
- **First download again:** launch once with `-debugRemoveBrandedFoodsPack YES`, then launch normally. The manager also caches the server's manifest, so restart `ba-serve` before changing what it serves.
- **Clean up:** stop `ba-serve`, restore the keychain search list (`security list-keychains -d user -s ~/Library/Keychains/login.keychain-db`), run `security delete-keychain "$T/ba.keychain-db"`, clear the override with `xcrun simctl spawn <udid> defaults delete com.apple.backgroundassets.managed MBAURLOverride`, and delete the folder.

**On a device:** trust the CA on the phone (install `ca.pem` in a profile, then Settings > General > About > Certificate Trust Settings). Issue the leaf for the Mac's LAN IP or hostname instead of `localhost`, and serve with `--host <that name>`. Set Settings > Developer > Background Assets Testing > Development Overrides > URL Override to `https://<that name>:58443`. This needs a development-signed build, which needs Chris's team (below). Not yet tried.

## Steps for Chris (Apple Developer account and App Store Connect)

These need the account, so they weren't done or checked here.

1. **Identifiers** (developer.apple.com → Certificates, Identifiers & Profiles):
   - Register the App Group `group.com.xchrisbailey.MacroMajor`.
   - Make sure the App IDs `com.xchrisbailey.MacroMajor` and `com.xchrisbailey.MacroMajor.AssetPackDownloader` both exist with the **App Groups** capability, each assigned that group. The app also keeps HealthKit.
2. **Signing in Xcode:** select your team for both the `MacroMajor` and `AssetPackDownloader` targets (Signing & Capabilities, automatic signing). Check that App Groups shows `group.com.xchrisbailey.MacroMajor` on both. The entitlements files already list it.
3. **Device check with the local server** (optional, before uploading): follow "On a device" above with a development build.
4. **Upload the pack** after the app record exists in App Store Connect. Asset packs upload separately from builds:
   ```sh
   scripts/package-branded-foods.sh
   xcrun altool --upload-asset-pack .build/asset-packs/BrandedFoods.aar --apple-id <the app's Apple ID> --wait \
     <authentication: --api-key/--api-issuer, or --username/--password>
   xcrun altool --list-asset-packs --apple-id <the app's Apple ID> <authentication>
   ```
   Transporter or the App Store Connect web UI work too. See Apple's [Creating managed asset packs](https://developer.apple.com/documentation/backgroundassets/creating-managed-asset-packs) and App Store Connect Help, "Overview of Apple-hosted asset packs".
5. **TestFlight:** upload a build and install it from TestFlight. Apple's docs say the pack must be submitted for review before external TestFlight testing or the App Store; check App Store Connect Help for internal testers. Check that:
   - Search shows "Still downloading" with progress right after install.
   - Branded foods appear once the download finishes, with no relaunch.
   - Barcode scans of a packaged food find it in the index.
6. **Refreshing the index** (twice a year): rebuild with the new USDA release, package, and upload as a new version of `BrandedFoods`. Phones update in the background, and the app opens the new version when it next comes to the front (iOS 26.4+) or at the next launch.

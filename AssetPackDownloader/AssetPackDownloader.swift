import BackgroundAssets
import ExtensionFoundation
import StoreKit

/// Lets the system download and update the app's Apple-hosted asset packs (the branded
/// foods index, ADR 0001) while the app isn't running. The system's default behaviour is
/// all the app needs: the pack's manifest sets when it downloads. StoreKit is imported only
/// for this protocol; nothing here sells anything.
@main
struct AssetPackDownloader: StoreDownloaderExtension {}

import Bedrock
import SwiftUI

/// Credits the food data sources and the open-source work the app ships, with their licences.
struct AttributionView: View {
    var body: some View {
        Form {
            Section {
                Text("Generic and branded foods come from USDA FoodData Central, published by the U.S. Department of Agriculture, Agricultural Research Service. The data is in the public domain under CC0 1.0 Universal.")
                    .bedrockType(.body)
                    .foregroundStyle(Colors.text)
                Text("Generic foods come from its Foundation Foods, SR Legacy and Food and Nutrient Database for Dietary Studies (FNDDS) datasets. Branded foods come from its Global Branded Foods dataset.")
                    .bedrockType(.body)
                    .foregroundStyle(Colors.text)
                Link("fdc.nal.usda.gov", destination: Self.usdaURL)
                Link("CC0 1.0 Universal", destination: Self.cc0URL)
            } header: {
                Text("USDA FoodData Central")
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
            .listRowBackground(Colors.bgSurface)

            Section {
                Text("Products found by barcode or with Search more come from Open Food Facts, a free database of food products that anyone can edit. Its values can be wrong, so check them against the package.")
                    .bedrockType(.body)
                    .foregroundStyle(Colors.text)
                Text("The Open Food Facts database is available under the Open Database License (ODbL) 1.0, and its individual contents under the Database Contents License (DbCL) 1.0. Products you scan or choose stay on your phone, and exports of your log carry this notice.")
                    .bedrockType(.body)
                    .foregroundStyle(Colors.text)
                Link("openfoodfacts.org", destination: Self.openFoodFactsURL)
                Link("Open Database License 1.0", destination: Self.odblURL)
                Link("Database Contents License 1.0", destination: Self.dbclURL)
            } header: {
                Text("Open Food Facts")
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
            .listRowBackground(Colors.bgSurface)

            Section {
                ForEach(BundledLicense.allCases) { license in
                    NavigationLink(value: AttributionRoute.license(license)) {
                        LabeledContent(license.name, value: license.licenseName)
                            .bedrockType(.body)
                    }
                }
            } header: {
                Text("Open source")
                    .bedrockType(.caption)
                    .foregroundStyle(Colors.textMuted)
            }
            .listRowBackground(Colors.bgSurface)
        }
        .scrollContentBackground(.hidden)
        .background(Colors.bg)
        .navigationTitle("Sources and Licenses")
        .navigationBarTitleDisplayMode(.inline)
    }

    private static let usdaURL = URL.validated("https://fdc.nal.usda.gov")
    private static let cc0URL = URL.validated("https://creativecommons.org/publicdomain/zero/1.0/")
    private static let openFoodFactsURL = URL.validated("https://openfoodfacts.org")
    private static let odblURL = URL.validated("https://opendatacommons.org/licenses/odbl/1-0/")
    private static let dbclURL = URL.validated("https://opendatacommons.org/licenses/dbcl/1-0/")
}

#Preview("Light") {
    NavigationStack {
        AttributionView()
            .attributionDestinations()
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    NavigationStack {
        AttributionView()
            .attributionDestinations()
    }
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}

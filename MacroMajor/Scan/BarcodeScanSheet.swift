import Bedrock
import MacroMajorKit
import SwiftUI

/// Scans a barcode and logs what it finds: the product sheet for a known barcode, a new
/// Custom food tied to the barcode for an unknown one. Falls back to typing the barcode or
/// searching when the camera can't be used.
struct BarcodeScanSheet: View {
    let lookup: BarcodeLookup
    let logbook: Logbook
    let day: Day
    let meal: Meal
    let onLogged: () -> Void
    let onSearchInstead: () -> Void

    @State private var path: [ScanDestination] = []
    @State private var access = CameraAccess.current
    @State private var request: LookupRequest?
    /// Ignored if the scanner reads it again, so backing out of its product sheet with the
    /// package still in view doesn't open it again.
    @State private var lastScanned: Barcode?
    @State private var unknownBarcode: UnknownBarcode?
    @State private var failure: LookupFailure?
    @State private var isEnteringBarcode = false
    @State private var typedBarcode = ""
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    private var isScanning: Bool {
        path.isEmpty && request == nil && unknownBarcode == nil && failure == nil && !isEnteringBarcode
    }

    var body: some View {
        NavigationStack(path: $path) {
            scanStage
                .overlay(alignment: .bottom) {
                    if let request {
                        LookupProgress(barcode: request.barcode)
                    }
                }
                .background(Colors.bg)
                .navigationTitle("Scan barcode")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel", systemImage: "xmark", role: .cancel, action: close)
                    }
                    if access == .available {
                        ToolbarItem(placement: .primaryAction) {
                            Button("Enter Barcode", systemImage: "number", action: enterBarcode)
                        }
                    }
                }
                .navigationDestination(for: ScanDestination.self, destination: destination)
        }
        .sheet(item: $unknownBarcode) { unknown in
            CustomFoodForm(logbook: logbook, name: unknown.name, barcode: unknown.barcode, onSaved: customFoodSaved)
        }
        .alert("Enter barcode", isPresented: $isEnteringBarcode) {
            TextField("Barcode", text: $typedBarcode)
                .keyboardType(.numberPad)
            Button("Look Up", action: lookUpTypedBarcode)
                .disabled(Barcode(typedBarcode) == nil)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Type the 8 to 14 digits printed under the bars.")
        }
        .alert(failure?.title ?? "Can't look up this barcode", item: $failure) { failure in
            Button("Try Again") { request = LookupRequest(barcode: failure.barcode) }
            Button("Add Custom Food") { unknownBarcode = UnknownBarcode(barcode: failure.barcode, name: "") }
            Button("Cancel", role: .cancel) {}
        } message: { failure in
            Text(failure.message)
        }
        .sensoryFeedback(.selection, trigger: lastScanned)
        .task(id: request) { await runLookup() }
        .task { await prepare() }
        .onChange(of: scenePhase) { _, phase in
            // Back from Settings, camera access may have changed.
            if phase == .active, access != .available { access = .current }
        }
    }

    @ViewBuilder private var scanStage: some View {
        switch access {
        case .available:
            BarcodeScanner(isScanning: isScanning, onScan: scanned, onUnavailable: scannerBecameUnavailable)
                .ignoresSafeArea()
                .accessibilityLabel("Camera viewfinder")
                .accessibilityHint("Point the camera at a barcode.")
        case .notDetermined:
            ProgressView()
        case .denied, .unsupported:
            ScanUnavailableView(access: access, onSearch: onSearchInstead, onEnterBarcode: enterBarcode)
        }
    }

    @ViewBuilder private func destination(_ destination: ScanDestination) -> some View {
        switch destination {
        case .product(let food, let serving, let barcode):
            ScannedFoodView(food: food, serving: serving, barcode: barcode) {
                path.append(.portion(food, serving: serving))
            }
        case .portion(let food, let serving):
            LogFoodForm(
                food: food,
                logbook: logbook,
                day: day,
                meal: meal,
                startingUnit: serving.map(PortionUnit.measure),
                onLogged: onLogged
            )
        }
    }

    private func prepare() async {
        if access == .notDetermined {
            access = await CameraAccess.request()
        }
        #if DEBUG
        if let debugBarcode = DebugLaunchOptions.scanBarcode.flatMap(Barcode.init) {
            request = LookupRequest(barcode: debugBarcode)
        }
        #endif
    }

    private func scanned(_ barcode: Barcode) {
        guard request == nil, barcode != lastScanned else { return }
        lastScanned = barcode
        request = LookupRequest(barcode: barcode)
    }

    private func scannerBecameUnavailable() {
        let current = CameraAccess.current
        access = current == .available ? .unsupported : current
    }

    private func enterBarcode() {
        typedBarcode = ""
        isEnteringBarcode = true
    }

    private func lookUpTypedBarcode() {
        guard let barcode = Barcode(typedBarcode) else { return }
        request = LookupRequest(barcode: barcode)
    }

    /// Looks the barcode up on the phone, then Open Food Facts, and opens what comes next.
    private func runLookup() async {
        guard let request else { return }
        do {
            switch try await lookup.food(for: request.barcode) {
            case .found(let food, let serving):
                path.append(.product(food, serving: serving, barcode: request.barcode))
            case .notFound(let productName):
                unknownBarcode = UnknownBarcode(barcode: request.barcode, name: productName ?? "")
            }
        } catch {
            // The sheet closed mid-lookup; URLSession reports that as its own error.
            if Task.isCancelled { return }
            failure = LookupFailure(barcode: request.barcode, error: error)
        }
        self.request = nil
    }

    /// Logs the new Custom food straight away, starting at its serving.
    private func customFoodSaved(_ customFood: CustomFood) {
        path.append(.portion(customFood.food, serving: customFood.serving))
    }

    private func close() {
        dismiss()
    }
}

#Preview("Light") {
    let logbook = Logbook.preview()
    BarcodeScanSheet(
        lookup: BarcodeLookup(logbook: logbook, openFoodFacts: .app),
        logbook: logbook,
        day: logbook.today,
        meal: .snacks,
        onLogged: {},
        onSearchInstead: {}
    )
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
}

#Preview("Dark") {
    let logbook = Logbook.preview()
    BarcodeScanSheet(
        lookup: BarcodeLookup(logbook: logbook, openFoodFacts: .app),
        logbook: logbook,
        day: logbook.today,
        meal: .breakfast,
        onLogged: {},
        onSearchInstead: {}
    )
    .tint(Colors.primary)
    .bedrockFontSet(.katagami)
    .preferredColorScheme(.dark)
}

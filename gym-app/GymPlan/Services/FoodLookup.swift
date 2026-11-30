import Foundation
import SwiftUI
import Vision
import VisionKit

/// Produkt aus der freien Datenbank OpenFoodFacts (Nährwerte je 100 g)
struct FoodProduct: Hashable {
    var code: String
    var name: String
    var kcal100: Double
    var protein100: Double
    var carbs100: Double
    var fat100: Double
    var servingGrams: Double?
}

enum FoodLookup {
    enum LookupError: LocalizedError {
        case notFound
        case network

        var errorDescription: String? {
            switch self {
            case .notFound: return "Produkt nicht gefunden – trag die Werte bitte von der Verpackung ein."
            case .network: return "Keine Verbindung zu OpenFoodFacts."
            }
        }
    }

    static func lookup(_ code: String) async throws -> FoodProduct {
        let digits = code.filter(\.isNumber)
        guard !digits.isEmpty,
              let url = URL(string: "https://world.openfoodfacts.org/api/v2/product/\(digits).json?fields=product_name,product_name_de,brands,nutriments,serving_quantity") else {
            throw LookupError.notFound
        }
        var req = URLRequest(url: url)
        req.timeoutInterval = 15
        req.setValue("GymPlan-iOS/1.0", forHTTPHeaderField: "User-Agent")
        guard let result = try? await URLSession.shared.data(for: req) else { throw LookupError.network }
        let (data, response) = result
        guard (response as? HTTPURLResponse)?.statusCode == 200,
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              (root["status"] as? Int) == 1,
              let product = root["product"] as? [String: Any] else { throw LookupError.notFound }
        let n = product["nutriments"] as? [String: Any] ?? [:]
        func num(_ key: String) -> Double {
            if let d = n[key] as? Double { return d }
            if let i = n[key] as? Int { return Double(i) }
            if let s = n[key] as? String { return Fmt.parse(s) ?? 0 }
            return 0
        }
        var kcal = num("energy-kcal_100g")
        if kcal == 0 { kcal = num("energy_100g") / 4.184 }
        let nameDe = (product["product_name_de"] as? String) ?? ""
        let name = nameDe.isEmpty ? ((product["product_name"] as? String) ?? "Produkt") : nameDe
        let brand = (product["brands"] as? String)?.split(separator: ",").first.map { String($0).trimmingCharacters(in: .whitespaces) }
        var serving: Double?
        if let d = product["serving_quantity"] as? Double { serving = d }
        else if let s = product["serving_quantity"] as? String { serving = Fmt.parse(s) }
        else if let i = product["serving_quantity"] as? Int { serving = Double(i) }
        return FoodProduct(code: digits,
                           name: brand.map { "\(name) (\($0))" } ?? name,
                           kcal100: kcal, protein100: num("proteins_100g"),
                           carbs100: num("carbohydrates_100g"), fat100: num("fat_100g"),
                           servingGrams: serving)
    }
}

/// Kamera-Scanner für Strichcodes (EAN) auf Verpackungen
struct BarcodeScannerView: UIViewControllerRepresentable {
    let onCode: (String) -> Void

    static var isAvailable: Bool { DataScannerViewController.isSupported && DataScannerViewController.isAvailable }

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let vc = DataScannerViewController(recognizedDataTypes: [.barcode(symbologies: [.ean13, .ean8, .upce, .code128])],
                                           qualityLevel: .balanced,
                                           recognizesMultipleItems: false,
                                           isHighFrameRateTrackingEnabled: false,
                                           isHighlightingEnabled: true)
        vc.delegate = context.coordinator
        DispatchQueue.main.async { try? vc.startScanning() }
        return vc
    }

    func updateUIViewController(_ vc: DataScannerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onCode: onCode) }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        let onCode: (String) -> Void
        private var done = false

        init(onCode: @escaping (String) -> Void) { self.onCode = onCode }

        func dataScanner(_ dataScanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            guard !done else { return }
            for item in addedItems {
                if case .barcode(let code) = item, let value = code.payloadStringValue {
                    done = true
                    dataScanner.stopScanning()
                    onCode(value)
                    return
                }
            }
        }
    }
}

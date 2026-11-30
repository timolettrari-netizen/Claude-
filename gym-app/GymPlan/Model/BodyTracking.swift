import Foundation
import UIKit

// MARK: - Körpermaße

enum BodyMeasure: String, Codable, CaseIterable, Identifiable {
    case waist, chest, hips, arm, thigh, bodyFat
    var id: String { rawValue }

    var title: String {
        switch self {
        case .waist: return "Bauch"
        case .chest: return "Brust"
        case .hips: return "Hüfte"
        case .arm: return "Oberarm"
        case .thigh: return "Oberschenkel"
        case .bodyFat: return "Körperfett"
        }
    }

    var unit: String { self == .bodyFat ? "%" : "cm" }

    var hint: String {
        switch self {
        case .waist: return "Auf Höhe des Bauchnabels, entspannt ausatmen"
        case .chest: return "Über die Brustwarzen, Arme hängen"
        case .hips: return "An der breitesten Stelle des Pos"
        case .arm: return "Rechter Oberarm, angespannt, dickste Stelle"
        case .thigh: return "Rechts, Mitte zwischen Hüfte und Knie"
        case .bodyFat: return "Von Waage oder Messgerät, falls vorhanden"
        }
    }

    /// Weniger ist besser (beim Abnehmen)
    var lowerIsBetter: Bool { self == .waist || self == .hips || self == .bodyFat }
}

struct MeasurementEntry: Codable, Identifiable, Hashable {
    var id = UUID()
    var date: Date
    var values: [String: Double]      // BodyMeasure.rawValue → Wert

    func value(_ m: BodyMeasure) -> Double? { values[m.rawValue] }
}

// MARK: - Fortschrittsfotos

enum PhotoPose: String, Codable, CaseIterable, Identifiable {
    case front, side, back
    var id: String { rawValue }

    var title: String {
        switch self {
        case .front: return "Vorne"
        case .side: return "Seite"
        case .back: return "Hinten"
        }
    }
}

struct ProgressPhoto: Codable, Identifiable, Hashable {
    var id = UUID()
    var date: Date
    var pose: PhotoPose
    var fileName: String
    var weight: Double?
}

extension Store {
    static var photoFolder: URL {
        URL.applicationSupportDirectory.appending(path: "Fortschrittsfotos")
    }

    static func photoURL(_ fileName: String) -> URL {
        photoFolder.appending(path: fileName)
    }

    static func loadPhoto(_ photo: ProgressPhoto) -> UIImage? {
        UIImage(contentsOfFile: photoURL(photo.fileName).path)
    }

    func addPhoto(_ image: UIImage, pose: PhotoPose, date: Date = .now) {
        let maxSide: CGFloat = 1600
        let scale = min(1, maxSide / max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let small = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        guard let data = small.jpegData(compressionQuality: 0.8) else { return }
        let id = UUID()
        let name = "\(Self.dayKey(date))-\(pose.rawValue)-\(id.uuidString.prefix(6)).jpg"
        do {
            try FileManager.default.createDirectory(at: Self.photoFolder, withIntermediateDirectories: true)
            try data.write(to: Self.photoURL(name), options: .atomic)
        } catch {
            return
        }
        progressPhotos.append(ProgressPhoto(id: id, date: date, pose: pose, fileName: name, weight: bodyWeights.last?.kg))
        progressPhotos.sort { $0.date < $1.date }
        save()
    }

    func deletePhoto(_ photo: ProgressPhoto) {
        try? FileManager.default.removeItem(at: Self.photoURL(photo.fileName))
        progressPhotos.removeAll { $0.id == photo.id }
        save()
    }

    func addMeasurement(_ values: [BodyMeasure: Double], date: Date) {
        var dict: [String: Double] = [:]
        for (k, v) in values where v > 0 { dict[k.rawValue] = v }
        guard !dict.isEmpty else { return }
        measurements.removeAll { Self.calendar.isDate($0.date, inSameDayAs: date) }
        measurements.append(MeasurementEntry(date: date, values: dict))
        measurements.sort { $0.date < $1.date }
        save()
    }

    func deleteMeasurement(_ id: UUID) {
        measurements.removeAll { $0.id == id }
        save()
    }

    /// Verlauf eines Maßes (älteste zuerst)
    func series(_ m: BodyMeasure) -> [(date: Date, value: Double)] {
        measurements.compactMap { e in e.value(m).map { (date: e.date, value: $0) } }
    }

    /// Veränderung seit dem ersten Eintrag
    func change(_ m: BodyMeasure) -> Double? {
        let s = series(m)
        guard let first = s.first, let last = s.last, s.count > 1 else { return nil }
        return last.value - first.value
    }

    /// Tage seit der letzten Messung
    var daysSinceMeasurement: Int? {
        guard let last = measurements.last?.date else { return nil }
        return Self.days(from: last, to: .now)
    }
}

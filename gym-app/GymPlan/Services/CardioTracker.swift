import Foundation
import CoreLocation

/// Aufzeichnung eines Laufs oder freien Trainings:
/// draußen per GPS, auf dem Laufband/Ergometer über die eingestellte Geschwindigkeit, sonst als Stoppuhr.
final class CardioTracker: NSObject, ObservableObject, CLLocationManagerDelegate {
    enum GPSState { case off, searching, ok, denied }

    @Published var distance: Double = 0          // Meter
    @Published var route: [CLLocationCoordinate2D] = []
    @Published var running = false
    @Published var gps: GPSState = .off
    @Published var now = Date()
    /// Laufband / Ergometer: eingestellte Geschwindigkeit in km/h
    @Published var indoorSpeed: Double = 9
    @Published var splits: [Double] = []         // Sekunden je Kilometer
    @Published var zoneSeconds: [Int] = [0, 0, 0, 0, 0]
    @Published var hrMax = 0

    let start = Date()
    var useGPS = false
    var indoor = false
    var maxSpeed: Double = 7

    private var hrSum = 0
    private var hrCount = 0
    private var samples: [(t: TimeInterval, d: Double)] = []
    private var accumulated: TimeInterval = 0
    private var resumedAt: Date?
    private var last: CLLocation?
    private var lastSplitAt: TimeInterval = 0
    private let manager = CLLocationManager()
    private var timer: Timer?

    override init() {
        super.init()
        manager.delegate = self
        manager.activityType = .fitness
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = 5
        manager.pausesLocationUpdatesAutomatically = false
        // Hintergrund nur, wenn der Hintergrundmodus "location" im Info.plist steht (sonst Absturz)
        if let modes = Bundle.main.object(forInfoDictionaryKey: "UIBackgroundModes") as? [String], modes.contains("location") {
            manager.allowsBackgroundLocationUpdates = true
            manager.showsBackgroundLocationIndicator = true
        }
    }

    var elapsed: TimeInterval { accumulated + (resumedAt.map { now.timeIntervalSince($0) } ?? 0) }
    var km: Double { distance / 1000 }
    var avgHR: Int? { hrCount > 0 ? hrSum / hrCount : nil }

    /// Durchschnittstempo in min/km
    var paceMinPerKm: Double? { km > 0.05 ? elapsed / 60 / km : nil }

    /// Tempo der letzten ~60 Sekunden in min/km
    var rollingPace: Double? {
        if indoor { return indoorSpeed > 0.5 ? 60 / indoorSpeed : nil }
        guard let first = samples.first, let lastSample = samples.last, lastSample.t - first.t >= 30 else { return nil }
        let d = lastSample.d - first.d
        guard d > 20 else { return nil }
        return (lastSample.t - first.t) / 60 / (d / 1000)
    }

    var speedKmh: Double? {
        if indoor { return indoorSpeed }
        return elapsed > 30 && km > 0.05 ? km / (elapsed / 3600) : nil
    }

    func begin() {
        if useGPS {
            gps = .searching
            manager.requestWhenInUseAuthorization()
            manager.startUpdatingLocation()
        }
        resume()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.now = Date() }
    }

    /// Jede Sekunde aufrufen: Laufband-Strecke, Tempo-Verlauf, Puls und Zonen
    func recordSecond(hr: Int?, zone: Int?) {
        guard running else { return }
        if indoor { distance += indoorSpeed / 3.6 }
        let t = elapsed
        samples.append((t, distance))
        samples.removeAll { t - $0.t > 60 }
        if let hr {
            hrSum += hr
            hrCount += 1
            hrMax = max(hrMax, hr)
            if let zone, zone >= 1, zone <= 5 { zoneSeconds[zone - 1] += 1 }
        }
        // Kilometer-Zeiten
        let fullKm = Int(km)
        if fullKm > splits.count {
            splits.append(t - lastSplitAt)
            lastSplitAt = t
        }
    }

    func pause() {
        guard running else { return }
        accumulated += Date().timeIntervalSince(resumedAt ?? Date())
        resumedAt = nil
        running = false
        last = nil
    }

    func resume() {
        resumedAt = Date()
        running = true
    }

    func finish() {
        pause()
        manager.stopUpdatingLocation()
        timer?.invalidate()
        timer = nil
        now = Date()
    }

    func locationManagerDidChangeAuthorization(_ m: CLLocationManager) {
        guard useGPS else { return }
        switch m.authorizationStatus {
        case .denied, .restricted: gps = .denied
        case .authorizedAlways, .authorizedWhenInUse: if gps == .denied { gps = .searching }
        default: break
        }
    }

    func locationManager(_ m: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        for loc in locations {
            guard loc.horizontalAccuracy > 0, loc.horizontalAccuracy <= 30 else { continue }
            if gps != .ok { gps = .ok }
            guard running else { continue }
            if let prev = last {
                let d = loc.distance(from: prev)
                let dt = loc.timestamp.timeIntervalSince(prev.timestamp)
                // Sprünge und unrealistische Geschwindigkeiten ignorieren
                guard dt > 0, d > 2, d / dt < maxSpeed else { continue }
                distance += d
            }
            last = loc
            route.append(loc.coordinate)
        }
    }

    func locationManager(_ m: CLLocationManager, didFailWithError error: Error) {
        if (error as? CLError)?.code == .denied { gps = .denied }
    }
}

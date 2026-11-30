import Foundation

/// Tägliche Sicherung in einen selbst gewählten Ordner (z. B. iCloud Drive → GymPlan).
/// Der Ordner wird als Lesezeichen gespeichert; die letzten 14 Sicherungen bleiben erhalten.
enum AutoBackup {
    private static let bookmarkKey = "backupFolderBookmark"
    private static let lastKey = "backupLastDate"
    private static let keep = 14

    static var isConfigured: Bool { UserDefaults.standard.data(forKey: bookmarkKey) != nil }

    static var lastBackup: Date? {
        UserDefaults.standard.object(forKey: lastKey) as? Date
    }

    static var folderName: String? {
        guard let url = resolveFolder() else { return nil }
        return url.lastPathComponent
    }

    /// Ordner aus dem Dateiauswahl-Dialog merken
    static func setFolder(_ url: URL) -> Bool {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil) else { return false }
        UserDefaults.standard.set(data, forKey: bookmarkKey)
        return true
    }

    static func clearFolder() {
        UserDefaults.standard.removeObject(forKey: bookmarkKey)
        UserDefaults.standard.removeObject(forKey: lastKey)
    }

    private static func resolveFolder() -> URL? {
        guard let data = UserDefaults.standard.data(forKey: bookmarkKey) else { return nil }
        var stale = false
        guard let url = try? URL(resolvingBookmarkData: data, options: [], relativeTo: nil, bookmarkDataIsStale: &stale) else { return nil }
        if stale, let fresh = try? url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil) {
            UserDefaults.standard.set(fresh, forKey: bookmarkKey)
        }
        return url
    }

    /// Sichert, wenn die letzte Sicherung älter als 20 Stunden ist (oder `force`)
    @discardableResult
    static func runIfDue(store: Store, force: Bool = false) -> Bool {
        if !force, let last = lastBackup, Date.now.timeIntervalSince(last) < 20 * 3600 { return false }
        guard let folder = resolveFolder(), let source = store.exportBackup() else { return false }
        let access = folder.startAccessingSecurityScopedResource()
        defer { if access { folder.stopAccessingSecurityScopedResource() } }

        let fm = FileManager.default
        let coordinator = NSFileCoordinator()
        var ok = false
        var coordError: NSError?
        coordinator.coordinate(writingItemAt: folder, options: [], error: &coordError) { dir in
            do {
                let target = dir.appending(path: source.lastPathComponent)
                if fm.fileExists(atPath: target.path) { try fm.removeItem(at: target) }
                try fm.copyItem(at: source, to: target)

                // Fortschrittsfotos in den Unterordner „Fotos“ (nur neue)
                let photoDir = dir.appending(path: "Fotos")
                try? fm.createDirectory(at: photoDir, withIntermediateDirectories: true)
                for photo in store.progressPhotos {
                    let dest = photoDir.appending(path: photo.fileName)
                    if !fm.fileExists(atPath: dest.path) {
                        try? fm.copyItem(at: Store.photoURL(photo.fileName), to: dest)
                    }
                }

                // Alte Sicherungen aufräumen
                let files = (try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? []
                let backups = files.filter { $0.lastPathComponent.hasPrefix("GymPlan-Backup-") && $0.pathExtension == "json" }
                    .sorted { $0.lastPathComponent > $1.lastPathComponent }
                for old in backups.dropFirst(keep) { try? fm.removeItem(at: old) }
                ok = true
            } catch {
                ok = false
            }
        }
        if ok { UserDefaults.standard.set(Date.now, forKey: lastKey) }
        return ok
    }
}

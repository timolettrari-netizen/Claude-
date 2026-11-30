import SwiftUI
import Charts
import PhotosUI

// MARK: - Karte im Fortschritt

struct BodyMeasureCard: View {
    @Environment(Store.self) private var store
    @State private var showMeasure = false
    @State private var showPhotos = false
    @State private var chartMeasure: BodyMeasure = .waist

    var body: some View {
        let latest = store.measurements.last
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Körpermaße & Fotos", systemImage: "ruler").font(.headline)
                Spacer()
                Button {
                    showMeasure = true
                } label: {
                    Image(systemName: "plus").font(.headline).frame(width: 34, height: 34)
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .accessibilityLabel("Maße eintragen")
            }

            if let latest {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(BodyMeasure.allCases) { m in
                        if let v = latest.value(m) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(m.title).font(.caption).foregroundStyle(.secondary)
                                Text("\(Fmt.kg(v)) \(m.unit)").font(.subheadline.bold().monospacedDigit())
                                if let c = store.change(m), abs(c) >= 0.1 {
                                    let good = m.lowerIsBetter ? c < 0 : c > 0
                                    Text("\(c > 0 ? "+" : "−")\(Fmt.kg(abs(c)))")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(good ? Color.green : Color.orange)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }

                let available = BodyMeasure.allCases.filter { store.series($0).count > 1 }
                if !available.isEmpty {
                    Picker("Maß", selection: $chartMeasure) {
                        ForEach(available) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    let points = store.series(available.contains(chartMeasure) ? chartMeasure : available[0])
                    Chart(points, id: \.date) { p in
                        LineMark(x: .value("Datum", p.date), y: .value("Wert", p.value))
                            .interpolationMethod(.catmullRom)
                            .foregroundStyle(Theme.accent)
                            .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round))
                        PointMark(x: .value("Datum", p.date), y: .value("Wert", p.value))
                            .foregroundStyle(Theme.accent)
                    }
                    .chartYScale(domain: .automatic(includesZero: false))
                    .frame(height: 120)
                }
                if let days = store.daysSinceMeasurement, days >= 14 {
                    Label("Letzte Messung vor \(days) Tagen – alle 2 Wochen messen zeigt den Fortschritt gut.", systemImage: "clock")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } else {
                Text("Bauch, Brust, Arme … alle 2 Wochen messen. Beim Abnehmen zeigen Maße und Fotos oft mehr als die Waage.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Button {
                showPhotos = true
            } label: {
                HStack(spacing: 10) {
                    if let last = store.progressPhotos.last, let img = Store.loadPhoto(last) {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 44, height: 44)
                            .clipShape(.rect(cornerRadius: 10))
                    } else {
                        Image(systemName: "camera.fill").frame(width: 44, height: 44)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Fortschrittsfotos").font(.subheadline.weight(.semibold))
                        Text(store.progressPhotos.isEmpty ? "Erstes Foto machen" : "\(store.progressPhotos.count) Fotos · Vorher/Nachher vergleichen")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .glassCard()
        .sheet(isPresented: $showMeasure) { MeasurementSheet() }
        .sheet(isPresented: $showPhotos) { ProgressPhotosView() }
    }
}

// MARK: - Maße eintragen

struct MeasurementSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var texts: [BodyMeasure: String] = [:]
    @State private var date = Date.now

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("Datum", selection: $date, in: ...Date.now, displayedComponents: .date)
                }
                .listRowBackground(Rectangle().fill(.thinMaterial))
                Section {
                    ForEach(BodyMeasure.allCases) { m in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(m.title)
                                Spacer()
                                TextField(lastValue(m) ?? "–", text: Binding(get: { texts[m] ?? "" }, set: { texts[m] = $0 }))
                                    .keyboardType(.decimalPad)
                                    .multilineTextAlignment(.trailing)
                                    .frame(width: 80)
                                Text(m.unit).foregroundStyle(.secondary).frame(width: 24, alignment: .leading)
                            }
                            Text(m.hint).font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                } footer: {
                    Text("Nur ausfüllen, was du gemessen hast. Immer morgens und an derselben Stelle messen.")
                }
                .listRowBackground(Rectangle().fill(.thinMaterial))

                if !store.measurements.isEmpty {
                    Section("Bisherige Messungen") {
                        ForEach(store.measurements.reversed()) { e in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(e.date.formatted(date: .abbreviated, time: .omitted)).font(.subheadline.weight(.semibold))
                                Text(BodyMeasure.allCases.compactMap { m in e.value(m).map { "\(m.title) \(Fmt.kg($0)) \(m.unit)" } }.joined(separator: " · "))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .swipeActions {
                                Button("Löschen", systemImage: "trash", role: .destructive) { store.deleteMeasurement(e.id) }
                            }
                        }
                    }
                    .listRowBackground(Rectangle().fill(.thinMaterial))
                }
            }
            .scrollContentBackground(.hidden)
            .appBackground()
            .navigationTitle("Körpermaße")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Sichern") {
                        var values: [BodyMeasure: Double] = [:]
                        for (m, t) in texts {
                            if let v = Fmt.parse(t), v > 0 { values[m] = v }
                        }
                        store.addMeasurement(values, date: date)
                        dismiss()
                    }
                    .disabled(!texts.values.contains { Fmt.parse($0) != nil })
                }
            }
        }
    }

    private func lastValue(_ m: BodyMeasure) -> String? {
        store.series(m).last.map { Fmt.kg($0.value) }
    }
}

// MARK: - Fortschrittsfotos

struct ProgressPhotosView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var pose: PhotoPose = .front
    @State private var showCamera = false
    @State private var pick: PhotosPickerItem?
    @State private var compareA: UUID?
    @State private var compareB: UUID?
    @State private var viewing: ProgressPhoto?

    var body: some View {
        let photos = store.progressPhotos.filter { $0.pose == pose }
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Picker("Ansicht", selection: $pose) {
                        ForEach(PhotoPose.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)

                    GlassEffectContainer(spacing: 10) {
                        HStack(spacing: 10) {
                            if UIImagePickerController.isSourceTypeAvailable(.camera) {
                                Button {
                                    showCamera = true
                                } label: {
                                    Label("Foto machen", systemImage: "camera")
                                        .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.glassProminent)
                            }
                            PhotosPicker(selection: $pick, matching: .images) {
                                Label("Aus Fotos", systemImage: "photo")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.glass)
                        }
                    }
                    Text("Tipp: gleiches Licht, gleicher Ort, gleiche Kleidung – am besten morgens. Die Fotos bleiben nur auf deinem iPhone (und im Backup-Ordner, falls eingerichtet).")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    if photos.count >= 2 {
                        compareView(photos)
                    }

                    if photos.isEmpty {
                        Text("Noch keine Fotos für „\(pose.title)“.")
                            .foregroundStyle(.secondary)
                            .glassCard()
                    } else {
                        Text("Alle Fotos").font(.headline)
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                            ForEach(photos.reversed()) { p in
                                Button {
                                    viewing = p
                                } label: {
                                    PhotoThumb(photo: p)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .appBackground()
            .navigationTitle("Fortschrittsfotos")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }
                }
            }
            .onChange(of: pick) {
                guard let item = pick else { return }
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self), let img = UIImage(data: data) {
                        store.addPhoto(img, pose: pose)
                    }
                    pick = nil
                }
            }
            .fullScreenCover(isPresented: $showCamera) {
                PhotoCamera { img in
                    showCamera = false
                    if let img { store.addPhoto(img, pose: pose) }
                }
                .ignoresSafeArea()
            }
            .sheet(item: $viewing) { p in PhotoDetailView(photo: p) }
        }
    }

    private func compareView(_ photos: [ProgressPhoto]) -> some View {
        let a = photos.first { $0.id == compareA } ?? photos.first!
        let b = photos.first { $0.id == compareB } ?? photos.last!
        return VStack(alignment: .leading, spacing: 10) {
            Text("Vorher / Nachher").font(.headline)
            HStack(spacing: 8) {
                comparePane(a, all: photos) { compareA = $0 }
                comparePane(b, all: photos) { compareB = $0 }
            }
            let days = Store.days(from: a.date, to: b.date)
            if let wa = a.weight, let wb = b.weight {
                Text("\(days) Tage · \(Fmt.kg(wa)) → \(Fmt.kg(wb)) kg")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text("\(days) Tage dazwischen").font(.caption).foregroundStyle(.secondary)
            }
        }
        .glassCard()
    }

    private func comparePane(_ p: ProgressPhoto, all: [ProgressPhoto], choose: @escaping (UUID) -> Void) -> some View {
        VStack(spacing: 6) {
            PhotoThumb(photo: p, height: 220)
            Menu {
                ForEach(all) { other in
                    Button(other.date.formatted(date: .abbreviated, time: .omitted)) { choose(other.id) }
                }
            } label: {
                Label(p.date.formatted(date: .abbreviated, time: .omitted), systemImage: "chevron.up.chevron.down")
                    .font(.caption.weight(.semibold))
            }
        }
        .frame(maxWidth: .infinity)
    }
}

struct PhotoThumb: View {
    let photo: ProgressPhoto
    var height: CGFloat = 140

    var body: some View {
        Color.black
            .frame(height: height)
            .frame(maxWidth: .infinity)
            .overlay {
                if let img = Store.loadPhoto(photo) {
                    Image(uiImage: img).resizable().scaledToFill()
                }
            }
            .overlay(alignment: .bottomLeading) {
                Text(photo.date.formatted(.dateTime.day().month(.abbreviated)))
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .glassEffect(.regular, in: .capsule)
                    .padding(5)
            }
            .clipShape(.rect(cornerRadius: 14))
    }
}

struct PhotoDetailView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let photo: ProgressPhoto
    @State private var confirmDelete = false

    var body: some View {
        NavigationStack {
            VStack {
                if let img = Store.loadPhoto(photo) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFit()
                        .clipShape(.rect(cornerRadius: 20))
                }
                if let w = photo.weight {
                    Text("\(Fmt.kg(w)) kg").font(.headline)
                }
                Spacer(minLength: 0)
            }
            .padding()
            .appBackground()
            .navigationTitle(photo.date.formatted(date: .abbreviated, time: .omitted))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }
                }
                ToolbarItem(placement: .destructiveAction) {
                    Button("Löschen", systemImage: "trash", role: .destructive) { confirmDelete = true }
                }
            }
            .confirmationDialog("Foto löschen?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Löschen", role: .destructive) {
                    store.deletePhoto(photo)
                    dismiss()
                }
            }
        }
    }
}

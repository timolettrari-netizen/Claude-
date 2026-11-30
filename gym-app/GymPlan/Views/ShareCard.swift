import SwiftUI
import UIKit

/// Bild zum Teilen (WhatsApp, Instagram …) – bewusst ohne Glas-Effekte, damit es sich sauber rendern lässt.
struct ShareCardView: View {
    struct Stat: Hashable {
        let value: String
        let label: String
    }

    let title: String
    let subtitle: String
    let icon: String
    let date: Date
    let stats: [Stat]
    let lines: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                Image(systemName: "dumbbell.fill")
                Text("GymPlan").fontWeight(.bold)
                Spacer()
                Text(date.formatted(.dateTime.day().month(.wide).year()))
                    .font(.caption)
                    .opacity(0.8)
            }
            .font(.subheadline)

            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 30, weight: .bold))
                    .frame(width: 56, height: 56)
                    .background(Color.white.opacity(0.18), in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.system(size: 28, weight: .heavy)).lineLimit(2).minimumScaleFactor(0.7)
                    Text(subtitle).font(.subheadline).opacity(0.85).lineLimit(1)
                }
            }

            HStack(spacing: 8) {
                ForEach(stats, id: \.self) { s in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(s.value).font(.system(size: 22, weight: .bold, design: .rounded)).lineLimit(1).minimumScaleFactor(0.6)
                        Text(s.label).font(.caption).opacity(0.8)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 14))
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                ForEach(Array(lines.prefix(7).enumerated()), id: \.offset) { _, line in
                    Text(line).font(.subheadline).lineLimit(1).minimumScaleFactor(0.8)
                }
                if lines.count > 7 {
                    Text("+ \(lines.count - 7) weitere").font(.caption).opacity(0.8)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(26)
        .frame(width: 360, height: 480, alignment: .topLeading)
        .foregroundStyle(.white)
        .background(
            LinearGradient(colors: [Color(red: 1.0, green: 0.45, blue: 0.16), Color(red: 0.92, green: 0.2, blue: 0.42),
                                    Color(red: 0.36, green: 0.16, blue: 0.62)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        )
    }

    static func workout(_ log: WorkoutLog) -> ShareCardView {
        var stats = [Stat(value: Fmt.duration(log.duration), label: "Dauer"),
                     Stat(value: "\(log.setCount)", label: "Sätze"),
                     Stat(value: Fmt.volume(log.volume), label: "Volumen")]
        if let hr = log.avgHR { stats.append(Stat(value: "\(hr)", label: "Ø Puls")) }
        let lines = log.exercises.map { e -> String in
            let best = e.sets.max { Store.score($0) < Store.score($1) }
            let pr = log.prs.contains(e.exerciseID) ? " 🏆" : ""
            let top = best.map { $0.weight > 0 ? "\(Fmt.kg($0.weight)) kg × \($0.reps)" : "\($0.reps) Wdh." } ?? ""
            return "\(ExerciseLibrary.name(e.exerciseID)) – \(top)\(pr)"
        }
        let sub = log.prs.isEmpty ? "Training geschafft" : "\(log.prs.count) neue Bestleistung\(log.prs.count == 1 ? "" : "en")"
        return ShareCardView(title: log.dayName, subtitle: sub, icon: "figure.strengthtraining.traditional",
                             date: log.date, stats: stats, lines: lines)
    }

    static func cardio(_ log: CardioLog) -> ShareCardView {
        var stats = [Stat(value: CardioFmt.clock(log.seconds), label: "Zeit")]
        if log.km > 0.05 { stats.append(Stat(value: CardioFmt.km(log.km), label: "km")) }
        if let p = log.pace { stats.append(Stat(value: CardioFmt.pace(p), label: "min/km")) }
        stats.append(Stat(value: "\(log.kcal)", label: "kcal"))
        var lines: [String] = []
        if let hr = log.avgHR { lines.append("Ø Puls \(hr)" + (log.maxHR.map { " · max. \($0)" } ?? "")) }
        for (i, s) in log.splits.enumerated() { lines.append("Km \(i + 1): \(CardioFmt.clock(s))") }
        return ShareCardView(title: log.title, subtitle: log.indoor ? log.kind.indoorTitle : "Draußen",
                             icon: log.kind.icon, date: log.date, stats: Array(stats.prefix(4)), lines: lines)
    }
}

@MainActor
func renderShareImage(_ card: ShareCardView) -> UIImage? {
    let renderer = ImageRenderer(content: card)
    renderer.scale = 3
    return renderer.uiImage
}

/// Teilen-Knopf: rendert das Bild beim Erscheinen
struct ShareImageButton: View {
    let card: ShareCardView
    var compact = false
    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image {
                ShareLink(item: Image(uiImage: image),
                          preview: SharePreview(card.title, image: Image(uiImage: image))) {
                    if compact {
                        Image(systemName: "square.and.arrow.up")
                    } else {
                        Label("Als Bild teilen", systemImage: "square.and.arrow.up")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                    }
                }
            } else {
                ProgressView()
            }
        }
        .onAppear {
            if image == nil { image = renderShareImage(card) }
        }
    }
}

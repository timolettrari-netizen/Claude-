import SwiftUI

/// Zeigt, welche Hantelscheiben pro Seite auf die Langhantel gehören.
struct PlateCalculatorView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var text: String
    @State private var bar: Double = 20

    private static let plates: [Double] = [25, 20, 15, 10, 5, 2.5, 1.25]
    private static let bars: [Double] = [20, 15, 10]

    init(weight: String) {
        _text = State(initialValue: weight)
    }

    var body: some View {
        let target = Fmt.parse(text) ?? 0
        let result = Self.split(total: target, bar: bar)
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            TextField("Gewicht", text: $text)
                                .keyboardType(.decimalPad)
                                .font(.system(size: 40, weight: .bold, design: .rounded))
                                .monospacedDigit()
                            Text("kg").font(.title2).foregroundStyle(.secondary)
                        }
                        Picker("Stange", selection: $bar) {
                            ForEach(Self.bars, id: \.self) { b in
                                Text("Stange \(Fmt.kg(b)) kg").tag(b)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                    .glassCard()

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Pro Seite").font(.headline)
                        if target <= bar {
                            Text(target < bar ? "Das Gewicht ist leichter als die Stange." : "Nur die leere Stange.")
                                .foregroundStyle(.secondary)
                        } else {
                            BarbellPicture(plates: result.plates)
                                .frame(height: 120)
                            FlowRow(items: result.plates.map { "\(Fmt.kg($0)) kg" })
                            if result.rest > 0.01 {
                                Label("Nicht genau möglich – es fehlen \(Fmt.kg(result.rest * 2)) kg. Nächstes machbares Gewicht: \(Fmt.kg(target - result.rest * 2)) kg.",
                                      systemImage: "exclamationmark.triangle")
                                    .font(.caption)
                                    .foregroundStyle(.orange)
                            }
                        }
                    }
                    .glassCard()

                    Text("Gerechnet mit Scheiben von 25 bis 1,25 kg.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal)
            }
            .appBackground()
            .navigationTitle("Scheiben-Rechner")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    /// Verteilt das Gewicht gierig auf die größten Scheiben. `rest` = was pro Seite nicht aufgeht.
    static func split(total: Double, bar: Double) -> (plates: [Double], rest: Double) {
        var perSide = max(0, (total - bar) / 2)
        var out: [Double] = []
        for p in plates {
            while perSide + 0.001 >= p {
                out.append(p)
                perSide -= p
            }
        }
        return (out, perSide)
    }
}

/// Einfache Zeichnung einer Hantelseite mit Scheiben
private struct BarbellPicture: View {
    let plates: [Double]

    var body: some View {
        HStack(spacing: 2) {
            Rectangle()
                .fill(Color.gray.opacity(0.6))
                .frame(width: 40, height: 10)
            Rectangle()
                .fill(Color.gray)
                .frame(width: 8, height: 34)
            ForEach(Array(plates.enumerated()), id: \.offset) { _, p in
                RoundedRectangle(cornerRadius: 4)
                    .fill(color(p).gradient)
                    .frame(width: p >= 10 ? 16 : 11, height: height(p))
            }
            Rectangle()
                .fill(Color.gray.opacity(0.6))
                .frame(width: 24, height: 10)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func height(_ p: Double) -> CGFloat {
        switch p {
        case 25, 20: return 110
        case 15: return 96
        case 10: return 80
        case 5: return 60
        case 2.5: return 46
        default: return 36
        }
    }

    // Farben wie bei Wettkampfscheiben
    private func color(_ p: Double) -> Color {
        switch p {
        case 25: return .red
        case 20: return .blue
        case 15: return .yellow
        case 10: return .green
        case 5: return .white
        case 2.5: return .red
        default: return .gray
        }
    }
}

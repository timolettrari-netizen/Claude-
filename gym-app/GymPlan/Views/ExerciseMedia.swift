import SwiftUI

/// Foto einer Übung: wechselt langsam zwischen Start- und Endposition (Free Exercise DB, gemeinfrei).
struct ExercisePhoto: View {
    let exerciseID: String
    @State private var showEnd = false

    var body: some View {
        Color.black
            .aspectRatio(3 / 2, contentMode: .fit)
            .overlay {
                ZStack {
                    Image("ex_\(exerciseID)-0").resizable().scaledToFill()
                    Image("ex_\(exerciseID)-1").resizable().scaledToFill().opacity(showEnd ? 1 : 0)
                }
            }
            .overlay(alignment: .bottomLeading) {
                Text("Start ⇄ Ende")
                    .font(.caption2.weight(.bold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .glassEffect(.regular, in: .capsule)
                    .padding(10)
            }
            .clipShape(.rect(cornerRadius: 22))
            .onAppear {
                showEnd = false
                withAnimation(.easeInOut(duration: 1.2).delay(0.5).repeatForever(autoreverses: true)) {
                    showEnd = true
                }
            }
            .accessibilityLabel("Foto der Übung in Start- und Endposition")
    }
}

/// Kleines Vorschaubild einer Übung (Startposition).
struct ExerciseThumb: View {
    let exerciseID: String
    var size: CGFloat = 44

    var body: some View {
        Image("ex_\(exerciseID)-0")
            .resizable()
            .scaledToFill()
            .frame(width: size, height: size)
            .clipShape(.rect(cornerRadius: size * 0.28))
            .accessibilityHidden(true)
    }
}

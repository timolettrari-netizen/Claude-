import SwiftUI
import UIKit
import PhotosUI

struct NutritionView: View {
    @Environment(Store.self) private var store
    @State private var day = Store.calendar.startOfDay(for: .now)
    @State private var openMeal: PlannedMeal?
    @State private var swapMeal: PlannedMeal?
    @State private var showShopping = false
    @State private var showGoal = false
    @State private var showAddFood = false
    @State private var showPreferences = false

    var body: some View {
        let meals = store.meals(on: day)
        let type = store.dayType(day)

        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    NutritionDayStrip(selected: $day)

                    if !store.profile.configured {
                        GoalSetupCard { showGoal = true }
                    }

                    DaySummaryCard(day: day)

                    WaterCard(day: day)

                    SectionTitle(text: "Mahlzeiten", trailing: type.title)
                    ForEach(meals) { meal in
                        MealCard(meal: meal,
                                 eaten: store.isEaten(meal),
                                 onToggle: { store.toggleEaten(meal) },
                                 onSwap: { swapMeal = meal })
                            .contentShape(Rectangle())
                            .onTapGesture { openMeal = meal }
                    }

                    FoodLogCard(day: day) { showAddFood = true }

                    SnackIdeasCard()

                    Text(tip(for: type))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .glassCard(padding: 14, radius: 20)
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .appBackground()
            .navigationTitle("Essen")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Einkaufsliste", systemImage: "cart") { showShopping = true }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Ziel", systemImage: "target") { showGoal = true }
                }
                ToolbarItem(placement: .topBarLeading) {
                    Button("Rezepte & Vorlieben", systemImage: "book") { showPreferences = true }
                }
            }
            .sheet(item: $openMeal) { meal in
                RecipeView(meal: meal)
            }
            .sheet(item: $swapMeal) { meal in
                RecipeSwapSheet(meal: meal)
            }
            .sheet(isPresented: $showShopping) {
                ShoppingListView(start: day)
            }
            .sheet(isPresented: $showPreferences) {
                RecipePreferencesView()
            }
            .sheet(isPresented: $showGoal) {
                GoalView()
            }
            .sheet(isPresented: $showAddFood) {
                AddFoodSheet(day: day)
            }
        }
    }

    private func tip(for type: DayType) -> String {
        switch (type, store.goalDirection) {
        case (.training, .lose):
            return "Trainingstag: etwas mehr Kalorien, damit du stark trainierst. Kohlenhydrate am besten vor und nach dem Training, Eiweiß zu jeder Mahlzeit."
        case (.rest, .lose):
            return "Ruhetag: kohlenhydratärmere Gerichte, viel Gemüse und Eiweiß. Trink 2,5–3 Liter Wasser oder ungesüßten Tee."
        case (.training, _):
            return "Trainingstag: Iss 1–2 Stunden vorher eine Mahlzeit mit Kohlenhydraten und nach dem Training Eiweiß plus Kohlenhydrate."
        case (.rest, .gain):
            return "Ruhetag: Auch heute wachsen die Muskeln – genug Eiweiß und Kalorien sind wichtig."
        case (.rest, _):
            return "Ruhetag: Eiweiß zu jeder Mahlzeit, viel Gemüse und ausreichend trinken."
        }
    }
}

// MARK: - Foto eines Gerichts

struct FoodImage: View {
    let recipe: Recipe

    var body: some View {
        if UIImage(named: recipe.imageName) != nil {
            Image(recipe.imageName)
                .resizable()
                .scaledToFill()
        } else {
            ZStack {
                LinearGradient(colors: [Theme.accent.opacity(0.55), Theme.accent2.opacity(0.45)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                Text(recipe.emoji.prefix(2).joined())
                    .font(.system(size: 30))
            }
        }
    }
}

// MARK: - Tage

private struct NutritionDayStrip: View {
    @Environment(Store.self) private var store
    @Binding var selected: Date

    var body: some View {
        let cal = Store.calendar
        let today = cal.startOfDay(for: .now)
        let days = (0..<10).compactMap { cal.date(byAdding: .day, value: $0, to: today) }
        ScrollView(.horizontal, showsIndicators: false) {
            GlassEffectContainer(spacing: 6) {
                HStack(spacing: 6) {
                    ForEach(days, id: \.self) { d in
                        let on = cal.isDate(d, inSameDayAs: selected)
                        Button {
                            selected = d
                        } label: {
                            VStack(spacing: 3) {
                                Text(Fmt.weekdayName(Store.weekdayIndex(d), short: true))
                                    .font(.caption2.weight(.semibold))
                                Text("\(cal.component(.day, from: d))")
                                    .font(.title3.weight(.bold))
                                Image(systemName: store.dayType(d).icon)
                                    .font(.system(size: 10))
                            }
                            .foregroundStyle(on ? Color.white : Color.primary)
                            .frame(width: 50, height: 70)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .glassEffect(Glass.make(tint: on ? Theme.accent : nil, interactive: true), in: .rect(cornerRadius: 18))
                        .sensoryFeedback(.selection, trigger: on)
                    }
                }
                .padding(.vertical, 2)
            }
        }
        .scrollClipDisabled()
    }
}

// MARK: - Tageszusammenfassung

private struct DaySummaryCard: View {
    @Environment(Store.self) private var store
    let day: Date

    var body: some View {
        let target = store.calorieTarget(on: day)
        let totals = store.eatenTotals(on: day)
        let type = store.dayType(day)
        let left = target - totals.kcal
        let progress = min(1, Double(totals.kcal) / Double(max(1, target)))
        let proteinProgress = min(1, Double(totals.protein) / Double(max(1, store.proteinTarget)))

        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Badge(text: type.title, icon: type.icon, tint: type == .training ? Theme.accent : .green)
                let bonus = store.trainingBonus(on: day)
                if bonus > 0 {
                    Badge(text: "+\(bonus) kcal", icon: "bolt.fill", tint: .orange)
                }
                Spacer()
            }

            let watch = store.watchWorkouts(on: day)
            if !watch.isEmpty {
                ForEach(watch) { w in
                    Label("\(w.name) von der Uhr: \(w.kcal.map { "\($0) kcal" } ?? "–") · die Hälfte kommt aufs Ziel",
                          systemImage: w.icon)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            HStack(spacing: 18) {
                ZStack {
                    Circle().stroke(Color.primary.opacity(0.1), lineWidth: 10)
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(left < 0 ? AnyShapeStyle(Color.red) : AnyShapeStyle(Theme.accent.gradient),
                                style: StrokeStyle(lineWidth: 10, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(.spring, value: progress)
                    VStack(spacing: 0) {
                        Text("\(abs(left))")
                            .font(.title2.bold())
                            .monospacedDigit()
                            .contentTransition(.numericText())
                        Text(left >= 0 ? "übrig" : "drüber")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(width: 104, height: 104)

                VStack(alignment: .leading, spacing: 10) {
                    macroRow(title: "Kalorien", value: "\(totals.kcal) / \(target) kcal", progress: progress, color: Theme.accent)
                    macroRow(title: "Eiweiß", value: "\(totals.protein) / \(store.proteinTarget) g", progress: proteinProgress, color: .blue)
                    Text("Kohlenhydrate: \(totals.carbs) g")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            if let auto = store.calorieAuto, store.profile.configured {
                Label(auto.text, systemImage: "wand.and.stars")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .glassCard(padding: 18, radius: 28)
    }

    private func macroRow(title: String, value: String, progress: Double, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title).font(.caption.weight(.semibold))
                Spacer()
                Text(value).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
            }
            ProgressView(value: progress)
                .tint(color)
        }
    }
}

private struct GoalSetupCard: View {
    let action: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "target")
                .font(.title2)
                .foregroundStyle(.white)
                .frame(width: 48, height: 48)
                .glassEffect(Glass.make(tint: Theme.accent), in: .circle)
            VStack(alignment: .leading, spacing: 2) {
                Text("Gewichtsziel festlegen").font(.headline)
                Text("Daraus berechnet die App dein Kalorienziel und passt die Portionen an.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("Los", action: action)
                .buttonStyle(.glassProminent)
        }
        .glassCard()
    }
}

// MARK: - Mahlzeit

private struct MealCard: View {
    let meal: PlannedMeal
    let eaten: Bool
    let onToggle: () -> Void
    let onSwap: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            FoodImage(recipe: meal.recipe)
                .frame(width: 86, height: 86)
                .clipShape(.rect(cornerRadius: 18))
                .overlay(alignment: .topLeading) {
                    if eaten {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.title3)
                            .foregroundStyle(.white, .green)
                            .padding(5)
                    }
                }
                .saturation(eaten ? 0.4 : 1)

            VStack(alignment: .leading, spacing: 4) {
                Text("\(meal.slot.name) · \(meal.slot.time)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                Text(meal.recipe.name)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(2)
                    .strikethrough(eaten, color: .secondary)
                Text("\(meal.kcal) kcal · \(meal.protein) g Eiweiß · \(meal.recipe.minutes) Min")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)

            VStack(spacing: 10) {
                Button(action: onToggle) {
                    Image(systemName: eaten ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 28))
                        .foregroundStyle(eaten ? Color.green : Color.secondary)
                        .contentTransition(.symbolEffect(.replace))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(eaten ? "Gegessen" : "Als gegessen markieren")
                .sensoryFeedback(.success, trigger: eaten)

                Button(action: onSwap) {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Gericht tauschen")
            }
        }
        .glassCard(padding: 10, radius: 26)
    }
}

// MARK: - Rezept

struct RecipeView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let meal: PlannedMeal
    @State private var showSwap = false

    var body: some View {
        let eaten = store.isEaten(meal)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    FoodImage(recipe: meal.recipe)
                        .frame(height: 250)
                        .frame(maxWidth: .infinity)
                        .clipShape(.rect(cornerRadius: 30))

                    VStack(alignment: .leading, spacing: 8) {
                        Text("\(meal.slot.name) · \(meal.slot.time)")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.accent)
                        Text(meal.recipe.name).font(.title2.bold())
                        FlowRow(items: ["\(meal.recipe.minutes) Min"] + meal.recipe.devices)
                    }

                    HStack(spacing: 10) {
                        StatTile(value: "\(meal.kcal)", label: "kcal", icon: "flame.fill")
                        StatTile(value: "\(meal.protein) g", label: "Eiweiß", icon: "bolt.heart.fill", tint: .blue)
                        StatTile(value: "\(meal.carbs) g", label: "Kohlenh.", icon: "leaf.fill", tint: .green)
                        StatTile(value: "\(meal.fat) g", label: "Fett", icon: "drop.fill", tint: .yellow)
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Zutaten").font(.headline)
                            Spacer()
                            if abs(meal.factor - 1) > 0.01 {
                                Text("Portion ×\(meal.factor.formatted(.number.precision(.fractionLength(0...2))))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        ForEach(meal.ingredients, id: \.self) { ing in
                            HStack {
                                Text(ing.name)
                                Spacer()
                                Text(ing.text)
                                    .monospacedDigit()
                                    .foregroundStyle(.secondary)
                            }
                            .font(.subheadline)
                        }
                        Text("Mengen sind an dein Kalorienziel angepasst.")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                    .glassCard()

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Zubereitung").font(.headline)
                        ForEach(Array(meal.recipe.steps.enumerated()), id: \.offset) { i, step in
                            HStack(alignment: .top, spacing: 12) {
                                Text("\(i + 1)")
                                    .font(.caption.bold())
                                    .foregroundStyle(.white)
                                    .frame(width: 24, height: 24)
                                    .background(Theme.accent.gradient, in: Circle())
                                Text(step).font(.subheadline)
                            }
                        }
                    }
                    .glassCard()

                    GlassEffectContainer(spacing: 10) {
                        HStack(spacing: 10) {
                            Button {
                                store.toggleEaten(meal)
                            } label: {
                                Label(eaten ? "Gegessen" : "Als gegessen markieren",
                                      systemImage: eaten ? "checkmark.circle.fill" : "fork.knife")
                                    .font(.headline)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 4)
                            }
                            .buttonStyle(.glassProminent)

                            Button {
                                showSwap = true
                            } label: {
                                Image(systemName: "arrow.triangle.2.circlepath")
                                    .font(.headline)
                                    .padding(.vertical, 4)
                            }
                            .buttonStyle(.glass)
                            .accessibilityLabel("Gericht tauschen")
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .appBackground()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        store.toggleFavorite(meal.recipe.id)
                    } label: {
                        Image(systemName: store.favoriteRecipes.contains(meal.recipe.id) ? "heart.fill" : "heart")
                            .foregroundStyle(.pink)
                    }
                    .accessibilityLabel("Favorit")
                    .sensoryFeedback(.selection, trigger: store.favoriteRecipes.contains(meal.recipe.id))
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }
                }
            }
            .sheet(isPresented: $showSwap) {
                RecipeSwapSheet(meal: meal) { dismiss() }
            }
        }
    }
}

struct RecipeSwapSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let meal: PlannedMeal
    var onPicked: (() -> Void)? = nil

    var body: some View {
        let slotKcal = Double(meal.kcal)
        NavigationStack {
            List {
                if store.mealPicks[meal.key] != nil {
                    Button("Zurück zum Vorschlag", systemImage: "arrow.uturn.backward") {
                        store.mealPicks[meal.key] = nil
                        store.save()
                        close()
                    }
                    .listRowBackground(Rectangle().fill(.thinMaterial))
                }
                Section("\(meal.slot.name) – \(store.swapOptions(for: meal).count) Gerichte") {
                    ForEach(store.swapOptions(for: meal)) { r in
                        Button {
                            store.pickRecipe(r.id, for: meal)
                            close()
                        } label: {
                            HStack(spacing: 12) {
                                FoodImage(recipe: r)
                                    .frame(width: 58, height: 58)
                                    .clipShape(.rect(cornerRadius: 14))
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(r.name).font(.subheadline.weight(.semibold)).lineLimit(2)
                                    Text("\(r.minutes) Min · \(r.protein * 100 / max(1, r.kcal)) g Eiweiß je 100 kcal")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    if r.isCarb {
                                        Text("mit Kohlenhydraten – ideal am Trainingstag")
                                            .font(.caption2)
                                            .foregroundStyle(Theme.accent)
                                    }
                                }
                                Spacer()
                                if r.id == meal.recipe.id {
                                    Image(systemName: "checkmark").foregroundStyle(Theme.accent)
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .listRowBackground(Rectangle().fill(.thinMaterial))
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .appBackground()
            .navigationTitle("Gericht tauschen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen") { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                Text("Die Portion wird automatisch auf ca. \(Int(slotKcal)) kcal angepasst.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(10)
                    .glassEffect(.regular, in: .capsule)
                    .padding(.bottom, 6)
            }
        }
    }

    private func close() {
        dismiss()
        onPicked?()
    }
}

// MARK: - Selbst erfasstes Essen

private struct FoodLogCard: View {
    @Environment(Store.self) private var store
    let day: Date
    let onAdd: () -> Void

    var body: some View {
        let entries = store.foods(on: day)
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Sonstiges Essen", systemImage: "camera.fill").font(.headline)
                Spacer()
                Button(action: onAdd) {
                    Image(systemName: "plus")
                        .font(.headline)
                        .frame(width: 34, height: 34)
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
            }
            if entries.isEmpty {
                Text("Auswärts gegessen oder etwas extra? Foto machen – der Coach schätzt Kalorien und Eiweiß.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(entries) { e in
                    HStack {
                        Text(e.name).font(.subheadline)
                        Spacer()
                        Text("\(e.kcal) kcal · \(e.protein) g")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                        Button {
                            store.deleteFood(e.id)
                        } label: {
                            Image(systemName: "xmark.circle.fill").foregroundStyle(.tertiary)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Löschen")
                    }
                }
            }
        }
        .glassCard()
    }
}

/// Essen erfassen: Foto oder Beschreibung → Schätzung durch den Coach → prüfen → speichern.
private struct AddFoodSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let day: Date

    @State private var pick: PhotosPickerItem?
    @State private var image: UIImage?
    @State private var showScanner = false
    @State private var product: FoodProduct?
    @State private var grams = "100"
    @State private var lookingUp = false
    @State private var showCamera = false
    @State private var hint = ""
    @State private var busy = false
    @State private var errorText: String?
    @State private var comment = ""
    @State private var name = ""
    @State private var kcal = ""
    @State private var protein = ""
    @State private var carbs = ""
    @State private var fat = ""
    @State private var showKey = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    barcodeCard
                    photoCard
                    valuesCard
                    if !comment.isEmpty {
                        Label(comment, systemImage: "sparkles")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .glassCard(padding: 14, radius: 20)
                    }
                    quickCard
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .appBackground()
            .navigationTitle("Essen eintragen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Sichern") { saveEntry() }
                        .disabled(Int(kcal) == nil)
                }
            }
            .onChange(of: pick) {
                if let item = pick { load(item) }
            }
            .fullScreenCover(isPresented: $showCamera) {
                PhotoCamera { img in
                    showCamera = false
                    if let img { image = img }
                }
                .ignoresSafeArea()
            }
            .sheet(isPresented: $showKey) { CoachKeySheet() }
            .fullScreenCover(isPresented: $showScanner) {
                ZStack(alignment: .topTrailing) {
                    BarcodeScannerView { code in
                        showScanner = false
                        lookup(code)
                    }
                    .ignoresSafeArea()
                    Button {
                        showScanner = false
                    } label: {
                        Image(systemName: "xmark").font(.headline).frame(width: 44, height: 44)
                    }
                    .buttonStyle(.glass)
                    .buttonBorderShape(.circle)
                    .padding()
                }
            }
            .onChange(of: grams) { applyProduct() }
        }
    }

    private var barcodeCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Verpackung scannen", systemImage: "barcode.viewfinder").font(.headline)
            if BarcodeScannerView.isAvailable {
                Button {
                    showScanner = true
                } label: {
                    HStack(spacing: 8) {
                        if lookingUp { ProgressView() } else { Image(systemName: "barcode") }
                        Text(lookingUp ? "Suche Produkt …" : "Barcode scannen")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glass)
                .disabled(lookingUp)
            } else {
                Text("Der Scanner braucht die Kamera und ein neueres iPhone.").font(.caption).foregroundStyle(.secondary)
            }
            if let product {
                VStack(alignment: .leading, spacing: 6) {
                    Text(product.name).font(.subheadline.weight(.semibold))
                    Text("Je 100 g: \(Int(product.kcal100.rounded())) kcal · \(Int(product.protein100.rounded())) g Eiweiß · \(Int(product.carbs100.rounded())) g KH · \(Int(product.fat100.rounded())) g Fett")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    HStack {
                        Text("Menge")
                        Spacer()
                        TextField("100", text: $grams)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                        Text("g").foregroundStyle(.secondary)
                    }
                    if let serving = product.servingGrams, serving > 0 {
                        Button("1 Portion (\(Fmt.kg(serving)) g)") { grams = Fmt.kg(serving) }
                            .font(.caption)
                    }
                }
            }
            Text("Nährwerte aus OpenFoodFacts (freie Datenbank).").font(.caption2).foregroundStyle(.tertiary)
        }
        .glassCard()
    }

    private func lookup(_ code: String) {
        lookingUp = true
        errorText = nil
        Task {
            do {
                let p = try await FoodLookup.lookup(code)
                product = p
                if let serving = p.servingGrams, serving > 0 { grams = Fmt.kg(serving) } else { grams = "100" }
                applyProduct()
            } catch {
                errorText = error.localizedDescription
            }
            lookingUp = false
        }
    }

    private func applyProduct() {
        guard let p = product, let g = Fmt.parse(grams), g > 0 else { return }
        let f = g / 100
        name = "\(p.name), \(Fmt.kg(g)) g"
        kcal = "\(Int((p.kcal100 * f).rounded()))"
        protein = "\(Int((p.protein100 * f).rounded()))"
        carbs = "\(Int((p.carbs100 * f).rounded()))"
        fat = "\(Int((p.fat100 * f).rounded()))"
        comment = ""
    }

    private var photoCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Foto vom Essen", systemImage: "camera.fill").font(.headline)
            if let image {
                Color.black
                    .aspectRatio(4 / 3, contentMode: .fit)
                    .overlay { Image(uiImage: image).resizable().scaledToFill() }
                    .clipShape(.rect(cornerRadius: 18))
                    .overlay(alignment: .topTrailing) {
                        Button {
                            self.image = nil
                            pick = nil
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.title2)
                                .foregroundStyle(.white, .black.opacity(0.5))
                        }
                        .padding(8)
                        .accessibilityLabel("Foto entfernen")
                    }
            }
            GlassEffectContainer(spacing: 8) {
                HStack(spacing: 8) {
                    if UIImagePickerController.isSourceTypeAvailable(.camera) {
                        Button {
                            showCamera = true
                        } label: {
                            Label("Kamera", systemImage: "camera")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.glass)
                    }
                    PhotosPicker(selection: $pick, matching: .images) {
                        Label("Aus Fotos", systemImage: "photo")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glass)
                }
            }
            TextField("Was und wie viel? (optional, z. B. „halber Döner“)", text: $hint, axis: .vertical)
                .lineLimit(1...3)
                .padding(12)
                .background(Color.primary.opacity(0.06), in: .rect(cornerRadius: 14))
            Button {
                estimate()
            } label: {
                HStack(spacing: 8) {
                    if busy { ProgressView() } else { Image(systemName: "sparkles") }
                    Text(busy ? "Coach schätzt …" : "Kalorien schätzen lassen")
                }
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 4)
            }
            .buttonStyle(.glassProminent)
            .disabled(busy || (image == nil && hint.trimmingCharacters(in: .whitespaces).isEmpty))
            if let errorText {
                Label(errorText, systemImage: "exclamationmark.triangle")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
            if !store.hasCoachKey {
                Button("Für die Schätzung API-Schlüssel eintragen") { showKey = true }
                    .font(.caption)
            }
        }
        .glassCard()
    }

    private var valuesCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextField("Name des Essens", text: $name)
                .font(.headline)
            HStack(spacing: 8) {
                numberField("kcal", $kcal)
                numberField("Eiweiß g", $protein)
                numberField("KH g", $carbs)
                numberField("Fett g", $fat)
            }
            Text("Schätzwerte – Portionen auf Fotos sind schwer zu erkennen. Im Zweifel anpassen.")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .glassCard()
    }

    private var quickCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Schnell eintragen").font(.headline)
            ForEach(quick, id: \.0) { item in
                Button {
                    name = item.0
                    kcal = "\(item.1)"
                    protein = "\(item.2)"
                    carbs = ""
                    fat = ""
                } label: {
                    HStack {
                        Text(item.0)
                        Spacer()
                        Text("\(item.1) kcal").foregroundStyle(.secondary)
                    }
                    .font(.subheadline)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .glassCard()
    }

    private func numberField(_ label: String, _ value: Binding<String>) -> some View {
        VStack(spacing: 4) {
            TextField("0", text: value)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.center)
                .font(.title3.bold().monospacedDigit())
                .padding(.vertical, 8)
                .background(Color.primary.opacity(0.06), in: .rect(cornerRadius: 12))
            Text(label).font(.caption2).foregroundStyle(.secondary)
        }
    }

    private var quick: [(String, Int, Int)] {
        [("Hartgekochtes Ei", 75, 6), ("Skyr, 150 g", 95, 16), ("Proteinriegel", 200, 20), ("Banane", 105, 1),
         ("Mandeln, 20 g", 120, 4), ("Döner", 750, 35), ("Pizza (ganze)", 900, 35), ("Bier, 0,5 l", 210, 2)]
    }

    private func load(_ item: PhotosPickerItem) {
        Task {
            if let data = try? await item.loadTransferable(type: Data.self), let img = UIImage(data: data) {
                image = img
            } else {
                errorText = "Das Foto konnte nicht geladen werden."
            }
        }
    }

    private func estimate() {
        guard store.hasCoachKey else {
            showKey = true
            return
        }
        busy = true
        errorText = nil
        let jpeg = image.flatMap { Self.jpeg($0) }
        let note = hint.trimmingCharacters(in: .whitespacesAndNewlines)
        let remaining = store.calorieTarget(on: day) - store.eatenTotals(on: day).kcal
        let system = Self.systemPrompt(store)
        Task {
            do {
                var content: [[String: Any]] = []
                if let jpeg { content.append(ClaudeClient.imageBlock(jpeg)) }
                var text = jpeg == nil ? "Kein Foto, nur Beschreibung." : "Schätze das Essen auf dem Foto."
                if !note.isEmpty { text += " Angabe von mir: \(note)" }
                text += " Mein Kalorienbudget für den Tag ist vor diesem Essen noch ca. \(remaining) kcal."
                content.append(["type": "text", "text": text])
                let raw = try await ClaudeClient.stream(system: system,
                                                        rawMessages: [["role": "user", "content": content]],
                                                        effort: "medium", maxTokens: 2000,
                                                        format: Self.schema) { _ in }
                guard let obj = (try? JSONSerialization.jsonObject(with: Data(raw.utf8))) as? [String: Any] else {
                    throw ClaudeClient.ClaudeError.http(0, "Antwort nicht lesbar")
                }
                name = obj["name"] as? String ?? ""
                kcal = Self.num(obj["kcal"])
                protein = Self.num(obj["protein"])
                carbs = Self.num(obj["carbs"])
                fat = Self.num(obj["fat"])
                let portion = obj["portion"] as? String ?? ""
                let c = obj["comment"] as? String ?? ""
                comment = [portion.isEmpty ? "" : "Annahme: \(portion)", c].filter { !$0.isEmpty }.joined(separator: "\n")
            } catch {
                errorText = error.localizedDescription
            }
            busy = false
        }
    }

    private func saveEntry() {
        let date = Store.calendar.isDateInToday(day) ? Date.now : day.addingTimeInterval(12 * 3600)
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        store.addFood(FoodEntry(date: date,
                                name: trimmed.isEmpty ? "Essen" : trimmed,
                                kcal: Int(kcal) ?? 0,
                                protein: Int(protein) ?? 0,
                                carbs: Int(carbs),
                                fat: Int(fat),
                                note: comment.isEmpty ? nil : comment))
        dismiss()
    }

    static func num(_ v: Any?) -> String {
        if let i = v as? Int { return String(i) }
        if let d = v as? Double { return String(Int(d.rounded())) }
        if let n = v as? NSNumber { return String(n.intValue) }
        return ""
    }

    /// Foto verkleinern (längste Seite 1024 px) und als JPEG
    static func jpeg(_ img: UIImage) -> Data? {
        let maxSide: CGFloat = 1024
        let scale = min(1, maxSide / max(img.size.width, img.size.height))
        let size = CGSize(width: img.size.width * scale, height: img.size.height * scale)
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = 1
        let small = UIGraphicsImageRenderer(size: size, format: fmt).image { _ in img.draw(in: CGRect(origin: .zero, size: size)) }
        return small.jpegData(compressionQuality: 0.7)
    }

    static let schema: [String: Any] = [
        "type": "object",
        "properties": [
            "name": ["type": "string"],
            "portion": ["type": "string"],
            "kcal": ["type": "integer"],
            "protein": ["type": "integer"],
            "carbs": ["type": "integer"],
            "fat": ["type": "integer"],
            "comment": ["type": "string"],
        ],
        "required": ["name", "portion", "kcal", "protein", "carbs", "fat", "comment"],
        "additionalProperties": false,
    ]

    static func systemPrompt(_ store: Store) -> String {
        var who = "Du schätzt Nährwerte von Essen für die Gym-App GymPlan."
        if store.profile.configured {
            let goal: String
            switch store.goalDirection {
            case .lose: goal = "möchte abnehmen und Muskeln erhalten"
            case .gain: goal = "möchte Muskeln aufbauen"
            case .keep: goal = "möchte sein Gewicht halten"
            }
            who += " Der Nutzer wiegt etwa \(Fmt.kg(store.currentKg)) kg, \(goal) und braucht viel Eiweiß (Ziel \(store.proteinTarget) g am Tag)."
        }
        return who + """

        Schätze die gezeigte bzw. beschriebene Portion so genau wie möglich. Nutze Größenhinweise im Bild (Teller, Besteck, Hand, Verpackung). \
        Eine Angabe des Nutzers zur Menge hat Vorrang vor dem Bild. Bei Unsicherheit eher etwas höher schätzen als zu niedrig.

        Felder:
        - name: kurzer deutscher Name des Gerichts (z. B. „Döner mit Soße“).
        - portion: deine Annahme zur Menge in wenigen Worten (z. B. „ganzer Döner, ca. 400 g“).
        - kcal, protein, carbs, fat: ganze Zahlen für die gesamte Portion (Gramm bei den Makros).
        - comment: ein bis zwei kurze Sätze auf Deutsch, per Du: Einordnung zum Tagesbudget und ein konkreter Tipp. Nicht belehrend.
        Wenn auf dem Foto kein Essen zu sehen ist: name „Kein Essen erkannt“, alle Zahlen 0, im comment kurz sagen, was zu tun ist.
        """
    }
}

/// Kamera für ein Foto
struct PhotoCamera: UIViewControllerRepresentable {
    let done: (UIImage?) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let p = UIImagePickerController()
        p.sourceType = .camera
        p.delegate = context.coordinator
        return p
    }

    func updateUIViewController(_ vc: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(done: done) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let done: (UIImage?) -> Void
        init(done: @escaping (UIImage?) -> Void) { self.done = done }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            done(info[.originalImage] as? UIImage)
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { done(nil) }
    }
}

private struct SnackIdeasCard: View {
    @Environment(Store.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Snack-Ideen bei Hunger", systemImage: "carrot.fill").font(.headline)
            ForEach(store.recipeBook.snacks, id: \.self) { s in
                HStack {
                    Text(s.name).font(.subheadline)
                    Spacer()
                    Text(s.info).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .glassCard()
    }
}

// MARK: - Einkaufsliste

private struct ShoppingListView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let start: Date
    @State private var days = 7
    @State private var checked: Set<String> = []

    var body: some View {
        let items = store.shoppingList(from: start, days: days)
        NavigationStack {
            List {
                Section {
                    Picker("Zeitraum", selection: $days) {
                        Text("3 Tage").tag(3)
                        Text("7 Tage").tag(7)
                        Text("10 Tage").tag(10)
                    }
                    .pickerStyle(.segmented)
                }
                .listRowBackground(Color.clear)

                Section("\(items.count) Zutaten ab \(start.formatted(.dateTime.weekday(.abbreviated).day().month()))") {
                    ForEach(items) { item in
                        Button {
                            if checked.contains(item.id) { checked.remove(item.id) } else { checked.insert(item.id) }
                        } label: {
                            HStack {
                                Image(systemName: checked.contains(item.id) ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(checked.contains(item.id) ? Color.green : Color.secondary)
                                Text(item.name)
                                    .strikethrough(checked.contains(item.id))
                                    .foregroundStyle(checked.contains(item.id) ? Color.secondary : Color.primary)
                                Spacer()
                                Text(item.text).monospacedDigit().foregroundStyle(.secondary)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .listRowBackground(Rectangle().fill(.thinMaterial))
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .appBackground()
            .navigationTitle("Einkaufsliste")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fertig") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    ShareLink(item: shareText(items)) {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
            }
        }
    }

    private func shareText(_ items: [ShoppingItem]) -> String {
        "Einkaufsliste (\(days) Tage)\n" + items.map { "• \($0.name): \($0.text)" }.joined(separator: "\n")
    }
}

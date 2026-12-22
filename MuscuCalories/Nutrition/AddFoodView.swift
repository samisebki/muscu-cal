import SwiftUI
import SwiftData

struct AddFoodView: View {
    enum Mode: String, CaseIterable, Identifiable {
        case plan = "Mon plan"
        case foods = "Aliments"
        case recent = "Récents"
        case manual = "Manuel"
        var id: String { rawValue }
    }

    let date: Date

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \FoodEntry.date, order: .reverse) private var history: [FoodEntry]

    @State private var meal: Meal
    @State private var mode: Mode = .plan
    @State private var search = ""

    @State private var manualName = ""
    @State private var manualKcal = ""
    @State private var manualProtein = ""
    @State private var manualCarbs = ""
    @State private var manualFat = ""

    init(meal: Meal, date: Date) {
        self.date = date
        _meal = State(initialValue: meal)
    }

    private var recents: [FoodEntry] {
        var seen = Set<String>()
        var result: [FoodEntry] = []
        for entry in history where !seen.contains(entry.name) {
            seen.insert(entry.name)
            result.append(entry)
            if result.count == 40 { break }
        }
        return result
    }

    private var filteredFoods: [FoodItem] {
        let query = search.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return NutritionPlan.foods }
        return NutritionPlan.foods.filter { $0.name.localizedStandardContains(query) }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("Repas", selection: $meal) {
                        ForEach(Meal.allCases) { Text($0.label).tag($0) }
                    }
                    Picker("Source", selection: $mode) {
                        ForEach(Mode.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }

                switch mode {
                case .plan: planSections
                case .foods: foodSections
                case .recent: recentSection
                case .manual: manualSection
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Ajouter")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fermer") { dismiss() }
                }
            }
            .keyboardDoneButton()
        }
    }

    // MARK: - Sections

    @ViewBuilder
    private var planSections: some View {
        Section("Repas du plan") {
            ForEach(NutritionPlan.meals) { preset in presetButton(preset) }
        }
        Section("Collations de 16 h") {
            ForEach(NutritionPlan.snacks) { preset in presetButton(preset) }
        }
    }

    private func presetButton(_ preset: FoodPreset) -> some View {
        Button {
            add(name: preset.name, kcal: preset.kcal, protein: preset.protein, carbs: preset.carbs, fat: preset.fat)
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(preset.name).foregroundStyle(.primary)
                    if !preset.detail.isEmpty {
                        Text(preset.detail).font(.caption).foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Text("\(preset.kcal.rounded0) kcal").foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private var foodSections: some View {
        Section {
            TextField("Rechercher un aliment", text: $search)
                .autocorrectionDisabled()
        } footer: {
            Text("Valeurs moyennes approximatives. Pour un produit précis, utilise « Manuel » avec l'étiquette.")
        }
        Section {
            ForEach(filteredFoods) { food in
                NavigationLink {
                    QuantityView(food: food) { quantity in
                        let ratio = quantity / 100
                        add(name: "\(food.name) (\(quantity.clean) \(food.unit))",
                            kcal: food.kcal * ratio, protein: food.protein * ratio,
                            carbs: food.carbs * ratio, fat: food.fat * ratio)
                    }
                } label: {
                    HStack {
                        Text(food.name)
                        Spacer()
                        Text("\(food.kcal.rounded0) kcal / 100 \(food.unit)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var recentSection: some View {
        let items = recents
        if items.isEmpty {
            Section {
                Text("Les aliments que tu ajoutes apparaîtront ici pour les reprendre en un geste.")
                    .foregroundStyle(.secondary)
            }
        } else {
            Section("Déjà mangés") {
                ForEach(items) { entry in
                    Button {
                        add(name: entry.name, kcal: entry.kcal, protein: entry.protein, carbs: entry.carbs, fat: entry.fat)
                    } label: {
                        HStack {
                            Text(entry.name).foregroundStyle(.primary)
                            Spacer()
                            Text("\(entry.kcal.rounded0) kcal").foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var manualSection: some View {
        Section {
            TextField("Nom (ex. Kebab, Pizza...)", text: $manualName)
            numberField("Calories", text: $manualKcal, unit: "kcal")
            numberField("Protéines", text: $manualProtein, unit: "g")
            numberField("Glucides", text: $manualCarbs, unit: "g")
            numberField("Lipides", text: $manualFat, unit: "g")
        } footer: {
            Text("Seules les calories sont obligatoires.")
        }
        Section {
            Button("Ajouter") {
                add(name: manualName.trimmingCharacters(in: .whitespaces),
                    kcal: Double.parse(manualKcal) ?? 0,
                    protein: Double.parse(manualProtein) ?? 0,
                    carbs: Double.parse(manualCarbs) ?? 0,
                    fat: Double.parse(manualFat) ?? 0)
            }
            .disabled(manualName.trimmingCharacters(in: .whitespaces).isEmpty || Double.parse(manualKcal) == nil)
        }
    }

    private func numberField(_ title: String, text: Binding<String>, unit: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            TextField("0", text: text)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 90)
            Text(unit).foregroundStyle(.secondary).frame(width: 34, alignment: .leading)
        }
    }

    private func add(name: String, kcal: Double, protein: Double, carbs: Double, fat: Double) {
        context.insert(FoodEntry(date: date, name: name, meal: meal,
                                 kcal: kcal, protein: protein, carbs: carbs, fat: fat))
        dismiss()
    }
}

struct QuantityView: View {
    let food: FoodItem
    let onAdd: (Double) -> Void

    @State private var quantity: String

    init(food: FoodItem, onAdd: @escaping (Double) -> Void) {
        self.food = food
        self.onAdd = onAdd
        _quantity = State(initialValue: food.defaultQuantity.clean)
    }

    private var amount: Double { Double.parse(quantity) ?? 0 }
    private func scaled(_ value: Double) -> Double { value * amount / 100 }

    var body: some View {
        Form {
            Section("Quantité") {
                HStack {
                    TextField("Quantité", text: $quantity)
                        .keyboardType(.decimalPad)
                        .font(.title2.monospacedDigit())
                    Text(food.unit).foregroundStyle(.secondary)
                }
            }
            Section("Apport") {
                LabeledContent("Calories", value: "\(scaled(food.kcal).rounded0) kcal")
                LabeledContent("Protéines", value: "\(scaled(food.protein).rounded0) g")
                LabeledContent("Glucides", value: "\(scaled(food.carbs).rounded0) g")
                LabeledContent("Lipides", value: "\(scaled(food.fat).rounded0) g")
            }
            Section {
                Button("Ajouter") { onAdd(amount) }
                    .disabled(amount <= 0)
            }
        }
        .navigationTitle(food.name)
        .navigationBarTitleDisplayMode(.inline)
        .keyboardDoneButton()
    }
}

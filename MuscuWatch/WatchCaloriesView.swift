import SwiftUI
import WatchKit

struct WatchCaloriesView: View {
    @EnvironmentObject private var store: WatchStore

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(spacing: 6) {
                        ZStack {
                            Circle().stroke(Color.orange.opacity(0.2), lineWidth: 10)
                            Circle()
                                .trim(from: 0, to: store.goalKcal > 0 ? min(store.kcalToday / store.goalKcal, 1) : 0)
                                .stroke(Color.orange, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                            VStack(spacing: 0) {
                                Text(max(0, store.goalKcal - store.kcalToday).rounded0)
                                    .font(.system(size: 26, weight: .bold, design: .rounded))
                                    .monospacedDigit()
                                Text("kcal restantes").font(.caption2).foregroundStyle(.secondary)
                            }
                        }
                        .frame(width: 110, height: 110)
                        Text("\(store.kcalToday.rounded0) / \(store.goalKcal.rounded0) kcal")
                            .font(.footnote)
                        Text("Protéines \(store.proteinToday.rounded0) / \(store.goalProtein.rounded0) g")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                }

                Section {
                    NavigationLink {
                        WatchAddFoodView()
                    } label: {
                        Label("Ajouter un repas", systemImage: "plus.circle.fill")
                    }
                }

                if !store.todayFoods.isEmpty {
                    Section("Aujourd'hui") {
                        ForEach(store.todayFoods) { food in
                            VStack(alignment: .leading) {
                                Text(food.name).lineLimit(2)
                                Text("\(food.kcal.rounded0) kcal").font(.footnote).foregroundStyle(.secondary)
                            }
                        }
                        .onDelete { offsets in
                            let foods = store.todayFoods
                            for index in offsets { store.deleteFood(foods[index]) }
                        }
                    }
                }
            }
            .navigationTitle("Calories")
        }
    }
}

struct WatchAddFoodView: View {
    @EnvironmentObject private var store: WatchStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List {
            Section("Mon plan") {
                ForEach(NutritionPlan.meals + NutritionPlan.snacks) { preset in
                    Button {
                        add(name: preset.name, meal: preset.meal, kcal: preset.kcal,
                            protein: preset.protein, carbs: preset.carbs, fat: preset.fat)
                    } label: {
                        row(preset.name, kcal: preset.kcal)
                    }
                }
            }
            if !store.recentFoods.isEmpty {
                Section("Récents") {
                    ForEach(store.recentFoods) { food in
                        Button {
                            add(name: food.name, meal: Meal.guess(), kcal: food.kcal,
                                protein: food.protein, carbs: food.carbs, fat: food.fat)
                        } label: {
                            row(food.name, kcal: food.kcal)
                        }
                    }
                }
            }
            Section {
                NavigationLink {
                    WatchQuickAddView()
                } label: {
                    Label("Saisie rapide", systemImage: "plusminus.circle")
                }
            }
        }
        .navigationTitle("Ajouter")
    }

    private func row(_ name: String, kcal: Double) -> some View {
        VStack(alignment: .leading) {
            Text(name).lineLimit(2)
            Text("\(kcal.rounded0) kcal").font(.footnote).foregroundStyle(.secondary)
        }
    }

    private func add(name: String, meal: Meal, kcal: Double, protein: Double, carbs: Double, fat: Double) {
        store.logFood(name: name, meal: meal, kcal: kcal, protein: protein, carbs: carbs, fat: fat)
        WKInterfaceDevice.current().play(.success)
        dismiss()
    }
}

/// Ajout de calories à la couronne, pour un repas hors plan.
struct WatchQuickAddView: View {
    @EnvironmentObject private var store: WatchStore
    @Environment(\.dismiss) private var dismiss
    @State private var kcal: Double = 300
    @State private var protein: Double = 0
    @State private var editingProtein = false

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                Text(editingProtein ? "Protéines (couronne)" : "Calories (couronne)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                if editingProtein {
                    valueView("\(protein.rounded0) g")
                        .focusable()
                        .digitalCrownRotation($protein, from: 0, through: 200, by: 1,
                                              sensitivity: .medium, isContinuous: false, isHapticFeedbackEnabled: true)
                } else {
                    valueView("\(kcal.rounded0) kcal")
                        .focusable()
                        .digitalCrownRotation($kcal, from: 0, through: 3000, by: 10,
                                              sensitivity: .medium, isContinuous: false, isHapticFeedbackEnabled: true)
                }
                Button(editingProtein ? "Régler les calories" : "Régler les protéines (\(protein.rounded0) g)") {
                    editingProtein.toggle()
                }
                .font(.footnote)
                Button {
                    store.logFood(name: "Ajout rapide", meal: Meal.guess(), kcal: kcal,
                                  protein: protein, carbs: 0, fat: 0)
                    WKInterfaceDevice.current().play(.success)
                    dismiss()
                } label: {
                    Label("Ajouter", systemImage: "checkmark").frame(maxWidth: .infinity)
                }
                .tint(.green)
                .buttonStyle(.borderedProminent)
                .disabled(kcal <= 0)
            }
        }
        .navigationTitle("Saisie rapide")
    }

    private func valueView(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 34, weight: .bold, design: .rounded))
            .monospacedDigit()
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 10).stroke(Color.accentColor, lineWidth: 1.5))
    }
}

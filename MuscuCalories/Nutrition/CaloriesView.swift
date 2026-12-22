import SwiftUI
import SwiftData

struct CaloriesView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \FoodEntry.date) private var allFood: [FoodEntry]

    @AppStorage("goalKcal") private var goalKcal = NutritionPlan.defaultKcal
    @AppStorage("goalProtein") private var goalProtein = NutritionPlan.defaultProtein
    @AppStorage("goalCarbs") private var goalCarbs = NutritionPlan.defaultCarbs
    @AppStorage("goalFat") private var goalFat = NutritionPlan.defaultFat

    @State private var day = Date()
    @State private var addingMeal: Meal?
    @State private var showingGoals = false

    private var entries: [FoodEntry] {
        allFood.filter { Calendar.current.isDate($0.date, inSameDayAs: day) }
    }

    private func entries(for meal: Meal) -> [FoodEntry] {
        entries.filter { $0.mealType == meal }
    }

    private func total(_ items: [FoodEntry], _ key: KeyPath<FoodEntry, Double>) -> Double {
        items.reduce(0) { $0 + $1[keyPath: key] }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    dayPicker
                    summary
                }

                ForEach(Meal.allCases) { meal in
                    let items = entries(for: meal)
                    Section {
                        ForEach(items) { item in
                            FoodRow(entry: item)
                        }
                        .onDelete { offsets in
                            for index in offsets { context.delete(items[index]) }
                        }
                        Button {
                            addingMeal = meal
                        } label: {
                            Label("Ajouter", systemImage: "plus")
                                .font(.subheadline)
                        }
                    } header: {
                        HStack {
                            Label(meal.label, systemImage: meal.icon)
                            Spacer()
                            if !items.isEmpty {
                                Text("\(total(items, \.kcal).rounded0) kcal")
                            }
                        }
                    }
                }
            }
            .navigationTitle("Calories")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            copyPreviousDay()
                        } label: {
                            Label("Copier les repas de la veille", systemImage: "doc.on.doc")
                        }
                        Button {
                            showingGoals = true
                        } label: {
                            Label("Mes objectifs", systemImage: "target")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .sheet(item: $addingMeal) { meal in
                AddFoodView(meal: meal, date: day.entryDate)
            }
            .sheet(isPresented: $showingGoals) {
                GoalsView()
            }
        }
    }

    private var dayPicker: some View {
        HStack {
            Button {
                shiftDay(-1)
            } label: {
                Image(systemName: "chevron.left")
            }
            Spacer()
            Text(day.dayLabel.capitalized(with: Locale.current))
                .font(.headline)
                .onTapGesture { day = .now }
            Spacer()
            Button {
                shiftDay(1)
            } label: {
                Image(systemName: "chevron.right")
            }
        }
        .buttonStyle(.borderless)
    }

    private var summary: some View {
        let items = entries
        let kcal = total(items, \.kcal)
        let remaining = goalKcal - kcal
        return VStack(spacing: 16) {
            CalorieRing(consumed: kcal, goal: goalKcal)
            Text(remaining >= 0
                 ? "Encore \(remaining.rounded0) kcal à manger"
                 : "Objectif dépassé de \((-remaining).rounded0) kcal")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            VStack(spacing: 10) {
                MacroBar(label: "Protéines", value: total(items, \.protein), goal: goalProtein, color: .red)
                MacroBar(label: "Glucides", value: total(items, \.carbs), goal: goalCarbs, color: .blue)
                MacroBar(label: "Lipides", value: total(items, \.fat), goal: goalFat, color: .yellow)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }

    private func shiftDay(_ offset: Int) {
        if let newDay = Calendar.current.date(byAdding: .day, value: offset, to: day) {
            day = newDay
        }
    }

    private func copyPreviousDay() {
        guard let previous = Calendar.current.date(byAdding: .day, value: -1, to: day) else { return }
        let source = allFood.filter { Calendar.current.isDate($0.date, inSameDayAs: previous) }
        for item in source {
            let date = Calendar.current.date(byAdding: .day, value: 1, to: item.date) ?? day.entryDate
            context.insert(FoodEntry(date: date, name: item.name, meal: item.mealType,
                                     kcal: item.kcal, protein: item.protein, carbs: item.carbs, fat: item.fat))
        }
    }
}

struct FoodRow: View {
    let entry: FoodEntry

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.name)
                Text("P \(entry.protein.rounded0) g · G \(entry.carbs.rounded0) g · L \(entry.fat.rounded0) g")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text("\(entry.kcal.rounded0) kcal")
                .monospacedDigit()
                .foregroundStyle(.secondary)
        }
    }
}

struct CalorieRing: View {
    let consumed: Double
    let goal: Double

    private var progress: Double { goal > 0 ? min(consumed / goal, 1) : 0 }

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.orange.opacity(0.18), lineWidth: 16)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(consumed > goal * 1.05 ? Color.red : Color.orange,
                        style: StrokeStyle(lineWidth: 16, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeOut, value: progress)
            VStack(spacing: 2) {
                Text(consumed.rounded0)
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .monospacedDigit()
                Text("/ \(goal.rounded0) kcal")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: 160, height: 160)
    }
}

struct MacroBar: View {
    let label: String
    let value: Double
    let goal: Double
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label).font(.subheadline)
                Spacer()
                Text("\(value.rounded0) / \(goal.rounded0) g")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            ProgressView(value: min(value, max(goal, 1)), total: max(goal, 1))
                .tint(color)
        }
    }
}

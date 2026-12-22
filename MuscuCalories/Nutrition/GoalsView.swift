import SwiftUI

struct GoalsView: View {
    @Environment(\.dismiss) private var dismiss

    @AppStorage("goalKcal") private var goalKcal = NutritionPlan.defaultKcal
    @AppStorage("goalProtein") private var goalProtein = NutritionPlan.defaultProtein
    @AppStorage("goalCarbs") private var goalCarbs = NutritionPlan.defaultCarbs
    @AppStorage("goalFat") private var goalFat = NutritionPlan.defaultFat
    @AppStorage("goalWeight") private var goalWeight = NutritionPlan.defaultGoalWeight

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    goalRow("Calories", value: $goalKcal, unit: "kcal")
                    goalRow("Protéines", value: $goalProtein, unit: "g")
                    goalRow("Glucides", value: $goalCarbs, unit: "g")
                    goalRow("Lipides", value: $goalFat, unit: "g")
                } header: {
                    Text("Objectifs par jour")
                } footer: {
                    Text("Plan de départ : 2 700 kcal, 110-140 g de protéines, 330-380 g de glucides, 70-80 g de lipides.")
                }

                Section {
                    goalRow("Poids visé", value: $goalWeight, unit: "kg")
                }

                Section("Ajustement (toutes les 2 semaines)") {
                    Text("Moins de 0,25 kg pris par semaine pendant 2 semaines : ajoute 150 à 200 kcal.")
                    Text("Plus de 0,6 kg par semaine pendant 2 semaines : retire 150 kcal.")
                    Text("Vers 55 kg, tu seras sans doute autour de 3 000 kcal.")
                }
                .font(.subheadline)

                Section {
                    Button("Revenir au plan de départ") {
                        goalKcal = NutritionPlan.defaultKcal
                        goalProtein = NutritionPlan.defaultProtein
                        goalCarbs = NutritionPlan.defaultCarbs
                        goalFat = NutritionPlan.defaultFat
                        goalWeight = NutritionPlan.defaultGoalWeight
                    }
                }
            }
            .navigationTitle("Mes objectifs")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("OK") { dismiss() }
                }
            }
            .keyboardDoneButton()
            .onDisappear { SyncManager.shared.pushSnapshot() }
        }
    }

    private func goalRow(_ title: String, value: Binding<Double>, unit: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            TextField(title, value: value, format: .number)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 90)
            Text(unit).foregroundStyle(.secondary).frame(width: 34, alignment: .leading)
        }
    }
}

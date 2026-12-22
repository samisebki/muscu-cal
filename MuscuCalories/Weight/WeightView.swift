import SwiftUI
import SwiftData
import Charts

struct WeightView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \BodyWeight.date, order: .reverse) private var weights: [BodyWeight]
    @AppStorage("goalWeight") private var goalWeight = NutritionPlan.defaultGoalWeight

    @State private var newWeight = ""
    @State private var newDate = Date()

    /// Moyenne des pesées faites entre `from` et `to` jours avant aujourd'hui.
    private func average(fromDaysAgo from: Int, to: Int) -> Double? {
        let now = Date.now
        let values = weights
            .filter {
                let days = now.timeIntervalSince($0.date) / 86_400
                return days >= Double(from) && days < Double(to)
            }
            .map(\.kg)
        guard !values.isEmpty else { return nil }
        return values.reduce(0, +) / Double(values.count)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    DatePicker("Date", selection: $newDate, in: ...Date.now, displayedComponents: .date)
                    HStack {
                        TextField("Poids", text: $newWeight)
                            .keyboardType(.decimalPad)
                            .font(.title3.monospacedDigit())
                        Text("kg").foregroundStyle(.secondary)
                        Spacer()
                        Button("Enregistrer", action: save)
                            .buttonStyle(.borderedProminent)
                            .disabled(Double.parse(newWeight) == nil)
                    }
                } header: {
                    Text("Nouvelle pesée")
                } footer: {
                    Text("Pèse-toi 3 matins par semaine, à jeun, et compare les moyennes d'une semaine à l'autre.")
                }

                if !weights.isEmpty {
                    trendSection
                    Section("Pesées") {
                        ForEach(weights) { item in
                            HStack {
                                Text(item.date.formatted(.dateTime.weekday(.abbreviated).day().month()))
                                Spacer()
                                Text("\(item.kg.clean) kg").monospacedDigit()
                            }
                        }
                        .onDelete { offsets in
                            for index in offsets { context.delete(weights[index]) }
                        }
                    }
                }
            }
            .navigationTitle("Poids")
            .keyboardDoneButton()
        }
    }

    @ViewBuilder
    private var trendSection: some View {
        let values = weights.map(\.kg)
        let low = (values.min() ?? 45) - 1
        let high = (values.max() ?? 50) + 1
        let thisWeek = average(fromDaysAgo: 0, to: 7)
        let lastWeek = average(fromDaysAgo: 7, to: 14)

        Section("Tendance") {
            Chart(weights) { item in
                LineMark(x: .value("Date", item.date), y: .value("Poids", item.kg))
                    .interpolationMethod(.monotone)
                PointMark(x: .value("Date", item.date), y: .value("Poids", item.kg))
                    .symbolSize(20)
            }
            .chartYScale(domain: low...high)
            .frame(height: 200)
            .padding(.vertical, 8)

            if let current = weights.first {
                LabeledContent("Objectif", value: "\(goalWeight.clean) kg (encore \(max(0, goalWeight - current.kg).clean) kg)")
            }
            if let thisWeek {
                LabeledContent("Moyenne 7 derniers jours", value: "\(thisWeek.clean) kg")
            }
            if let thisWeek, let lastWeek {
                let change = thisWeek - lastWeek
                let sign = change >= 0 ? "+" : ""
                LabeledContent("Évolution sur 1 semaine", value: sign + change.clean + " kg")
                Text(advice(for: change))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func advice(for change: Double) -> String {
        if change < 0.25 {
            return "Moins de 0,25 kg pris cette semaine. Si ça dure 2 semaines, ajoute 150 à 200 kcal à ton objectif (onglet Calories > Mes objectifs)."
        } else if change > 0.6 {
            return "Plus de 0,6 kg pris cette semaine. Si ça dure 2 semaines, retire 150 kcal à ton objectif."
        } else {
            return "Rythme dans la cible (+0,3 à 0,5 kg par semaine). Continue comme ça."
        }
    }

    private func save() {
        guard let kg = Double.parse(newWeight) else { return }
        let date = newDate.entryDate
        context.insert(BodyWeight(date: date, kg: kg))
        newWeight = ""
        newDate = .now
        hideKeyboard()
    }
}

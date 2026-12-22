import SwiftUI
import SwiftData
import Charts

struct WorkoutSummary: Identifiable {
    let id: UUID
    let sets: [SetEntry]

    var date: Date { sets.map(\.date).min() ?? .now }
    var title: String { sets.first?.dayTitle ?? "Séance" }
    var volume: Double { sets.reduce(0) { $0 + $1.weight * Double($1.reps) } }
    var exerciseCount: Int { Set(sets.map(\.exercise)).count }
}

struct HistoryView: View {
    enum Mode: String, CaseIterable, Identifiable {
        case sessions = "Séances"
        case exercises = "Exercices"
        var id: String { rawValue }
    }

    @Environment(\.modelContext) private var context
    @Query(sort: \SetEntry.date, order: .reverse) private var allSets: [SetEntry]
    @State private var mode: Mode = .sessions

    private var sessions: [WorkoutSummary] {
        Dictionary(grouping: allSets, by: \.sessionID)
            .map { WorkoutSummary(id: $0.key, sets: $0.value) }
            .sorted { $0.date > $1.date }
    }

    private var exerciseNames: [String] {
        Array(Set(allSets.map(\.exercise))).sorted()
    }

    var body: some View {
        NavigationStack {
            Group {
                if allSets.isEmpty {
                    ContentUnavailableView("Aucune séance",
                                           systemImage: "dumbbell",
                                           description: Text("Valide tes séries dans l'onglet Séance : elles apparaîtront ici."))
                } else {
                    List {
                        Picker("Affichage", selection: $mode) {
                            ForEach(Mode.allCases) { Text($0.rawValue).tag($0) }
                        }
                        .pickerStyle(.segmented)
                        .listRowBackground(Color.clear)

                        switch mode {
                        case .sessions: sessionList
                        case .exercises: exerciseList
                        }
                    }
                }
            }
            .navigationTitle("Historique")
        }
    }

    @ViewBuilder
    private var sessionList: some View {
        let list = sessions
        ForEach(list) { session in
            NavigationLink {
                SessionDetailView(sessionID: session.id)
            } label: {
                VStack(alignment: .leading, spacing: 3) {
                    Text(session.date.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                        .font(.headline)
                    Text(session.title).font(.subheadline).foregroundStyle(.secondary)
                    Text("\(session.exerciseCount) exercices · \(session.sets.count) séries · \(session.volume.rounded0) kg soulevés")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .onDelete { offsets in
            for index in offsets {
                for entry in list[index].sets {
                    context.delete(entry)
                }
            }
        }
    }

    @ViewBuilder
    private var exerciseList: some View {
        ForEach(exerciseNames, id: \.self) { name in
            NavigationLink(name) {
                ExerciseHistoryView(exerciseName: name)
            }
        }
    }
}

struct SessionDetailView: View {
    let sessionID: UUID

    @Environment(\.modelContext) private var context
    @Query(sort: \SetEntry.date) private var allSets: [SetEntry]

    private var sets: [SetEntry] { allSets.filter { $0.sessionID == sessionID } }

    private var exercises: [String] {
        var seen = Set<String>()
        var result: [String] = []
        for entry in sets where !seen.contains(entry.exercise) {
            seen.insert(entry.exercise)
            result.append(entry.exercise)
        }
        return result
    }

    var body: some View {
        List {
            ForEach(exercises, id: \.self) { name in
                let rows = sets.filter { $0.exercise == name }.sorted { $0.setNumber < $1.setNumber }
                Section {
                    ForEach(rows) { entry in
                        HStack {
                            Text("Série \(entry.setNumber)").foregroundStyle(.secondary)
                            Spacer()
                            Text(entry.weight == 0 ? "PDC × \(entry.reps)" : "\(entry.weight.clean) kg × \(entry.reps)")
                                .monospacedDigit()
                        }
                    }
                    .onDelete { offsets in
                        for index in offsets { context.delete(rows[index]) }
                    }
                } header: {
                    NavigationLink {
                        ExerciseHistoryView(exerciseName: name)
                    } label: {
                        HStack {
                            Text(name).textCase(nil)
                            Spacer()
                            Image(systemName: "chart.xyaxis.line")
                        }
                    }
                }
            }
        }
        .navigationTitle(sets.first?.date.formatted(.dateTime.day().month(.wide)) ?? "Séance")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct ExercisePoint: Identifiable {
    let id: UUID
    let date: Date
    let bestWeight: Double
    let bestReps: Int
    let volume: Double
    let summary: String
}

struct ExerciseHistoryView: View {
    let exerciseName: String

    @Query(sort: \SetEntry.date, order: .reverse) private var allSets: [SetEntry]

    private var points: [ExercisePoint] {
        let sets = allSets.filter { $0.exercise == exerciseName }
        return Dictionary(grouping: sets, by: \.sessionID)
            .compactMap { element -> ExercisePoint? in
                let id = element.key
                let group = element.value
                let ordered = group.sorted { $0.setNumber < $1.setNumber }
                guard let date = group.map(\.date).min(),
                      let best = group.max(by: { ($0.weight, $0.reps) < ($1.weight, $1.reps) }) else { return nil }
                let volume = group.reduce(0) { $0 + $1.weight * Double($1.reps) }
                let summary = ordered.map { "\($0.weight.clean)×\($0.reps)" }.joined(separator: "  ")
                return ExercisePoint(id: id, date: date, bestWeight: best.weight, bestReps: best.reps, volume: volume, summary: summary)
            }
            .sorted { $0.date < $1.date }
    }

    var body: some View {
        let data = points
        List {
            if data.isEmpty {
                ContentUnavailableView("Pas encore de données",
                                       systemImage: "chart.xyaxis.line",
                                       description: Text("Valide au moins une série de cet exercice."))
            } else {
                Section("Charge max par séance (kg)") {
                    Chart(data) { point in
                        LineMark(x: .value("Date", point.date), y: .value("Charge", point.bestWeight))
                            .interpolationMethod(.monotone)
                        PointMark(x: .value("Date", point.date), y: .value("Charge", point.bestWeight))
                    }
                    .frame(height: 220)
                    .padding(.vertical, 8)
                }

                if let record = data.max(by: { ($0.bestWeight, $0.bestReps) < ($1.bestWeight, $1.bestReps) }) {
                    Section("Record") {
                        LabeledContent("Meilleure série", value: "\(record.bestWeight.clean) kg × \(record.bestReps)")
                        LabeledContent("Le", value: record.date.formatted(.dateTime.day().month().year()))
                    }
                }

                Section("Séances") {
                    ForEach(data.reversed()) { point in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(point.date.formatted(.dateTime.weekday(.abbreviated).day().month()))
                                .font(.subheadline.bold())
                            Text(point.summary).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle(exerciseName)
        .navigationBarTitleDisplayMode(.inline)
    }
}

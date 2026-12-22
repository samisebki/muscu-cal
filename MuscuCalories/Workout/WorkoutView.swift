import SwiftUI
import SwiftData

struct SetDraft: Identifiable {
    let id = UUID()
    var weight: String = ""
    var reps: String = ""
    var weightHint: String = "0"
    var repsHint: String = "–"
    var entry: SetEntry?

    var isDone: Bool { entry != nil }
}

struct ExerciseDraft: Identifiable {
    let id = UUID()
    var exercise: ProgramExercise
    var sets: [SetDraft]
    var previous: [SetEntry]
}

struct WorkoutView: View {
    let day: ProgramDay

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \SetEntry.date, order: .reverse) private var allSets: [SetEntry]

    @State private var drafts: [ExerciseDraft] = []
    @State private var sessionID = UUID()
    @State private var loaded = false
    @State private var restEnd: Date?
    @State private var showingAddExercise = false
    @State private var newExerciseName = ""

    private var doneCount: Int { drafts.reduce(0) { $0 + $1.sets.filter(\.isDone).count } }
    private var totalCount: Int { drafts.reduce(0) { $0 + $1.sets.count } }

    var body: some View {
        List {
            if let climbing = day.climbing {
                Section {
                    Label {
                        Text(climbing).font(.subheadline)
                    } icon: {
                        Image(systemName: "figure.climbing")
                    }
                } header: {
                    Text("Escalade d'abord")
                }
            }
            if let notes = day.notes {
                Section {
                    Text(notes).font(.subheadline).foregroundStyle(.secondary)
                }
            }

            ForEach($drafts) { $draft in
                Section {
                    ForEach($draft.sets) { $set in
                        SetRow(number: number(of: set, in: draft), set: $set, timed: draft.exercise.timed) {
                            toggle($set, number: number(of: set, in: draft), exercise: draft.exercise)
                        }
                    }
                    .onDelete { offsets in deleteSets(at: offsets, in: $draft) }

                    Button {
                        addSet(to: $draft)
                    } label: {
                        Label("Ajouter une série", systemImage: "plus")
                            .font(.subheadline)
                    }
                } header: {
                    ExerciseHeader(exercise: draft.exercise)
                } footer: {
                    ExerciseFooter(exercise: draft.exercise, previous: draft.previous)
                }
            }

            Section {
                Button {
                    showingAddExercise = true
                } label: {
                    Label("Ajouter un exercice", systemImage: "plus.circle")
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(day.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                VStack(spacing: 0) {
                    Text(day.name).font(.headline)
                    Text("\(doneCount) / \(totalCount) séries").font(.caption).foregroundStyle(.secondary)
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Terminer") { dismiss() }
            }
        }
        .keyboardDoneButton()
        .safeAreaInset(edge: .bottom) {
            if let end = restEnd {
                RestBanner(end: end) { restEnd = nil }
            }
        }
        .alert("Nouvel exercice", isPresented: $showingAddExercise) {
            TextField("Nom de l'exercice", text: $newExerciseName)
            Button("Ajouter") { addExercise() }
            Button("Annuler", role: .cancel) { newExerciseName = "" }
        }
        .onAppear(perform: load)
    }

    // MARK: - Actions

    private func number(of set: SetDraft, in draft: ExerciseDraft) -> Int {
        (draft.sets.firstIndex(where: { $0.id == set.id }) ?? 0) + 1
    }

    private func toggle(_ set: Binding<SetDraft>, number: Int, exercise: ProgramExercise) {
        hideKeyboard()
        if let entry = set.wrappedValue.entry {
            set.wrappedValue.entry = nil
            context.delete(entry)
            return
        }
        let value = set.wrappedValue
        let repsText = value.reps.isEmpty ? value.repsHint : value.reps
        guard let reps = Int(repsText.trimmingCharacters(in: .whitespaces)), reps > 0 else { return }
        let weight = Double.parse(value.weight.isEmpty ? value.weightHint : value.weight) ?? 0

        let entry = SetEntry(date: .now, sessionID: sessionID, dayTitle: day.title,
                             exercise: exercise.name, setNumber: number, weight: weight, reps: reps)
        context.insert(entry)
        set.wrappedValue.weight = weight.clean
        set.wrappedValue.reps = String(reps)
        set.wrappedValue.entry = entry

        if exercise.restSeconds > 0 {
            restEnd = Date.now.addingTimeInterval(Double(exercise.restSeconds))
        }
    }

    private func addSet(to draft: Binding<ExerciseDraft>) {
        var newSet = SetDraft()
        if let last = draft.wrappedValue.sets.last {
            newSet.weight = last.weight
            newSet.weightHint = last.weightHint
            newSet.repsHint = last.reps.isEmpty ? last.repsHint : last.reps
        }
        draft.wrappedValue.sets.append(newSet)
    }

    private func deleteSets(at offsets: IndexSet, in draft: Binding<ExerciseDraft>) {
        for index in offsets {
            if let entry = draft.wrappedValue.sets[index].entry {
                context.delete(entry)
            }
        }
        draft.wrappedValue.sets.remove(atOffsets: offsets)
    }

    private func addExercise() {
        let name = newExerciseName.trimmingCharacters(in: .whitespaces)
        newExerciseName = ""
        guard !name.isEmpty, !drafts.contains(where: { $0.exercise.name == name }) else { return }
        let exercise = ProgramExercise(name: name, sets: 3, reps: "", rest: "1 min 30")
        drafts.append(makeDraft(for: exercise, todaySets: []))
    }

    // MARK: - Chargement

    private func load() {
        guard !loaded else { return }
        loaded = true

        // Si la séance du jour est déjà commencée, on la reprend.
        let today = allSets.filter { Calendar.current.isDateInToday($0.date) && $0.dayTitle == day.title }
        if let existing = today.first {
            sessionID = existing.sessionID
        }

        var exercises = day.exercises
        for entry in today.reversed() where !exercises.contains(where: { $0.name == entry.exercise }) {
            exercises.append(ProgramExercise(name: entry.exercise, sets: 1, reps: "", rest: "1 min 30"))
        }
        drafts = exercises.map { makeDraft(for: $0, todaySets: today) }
    }

    private func makeDraft(for exercise: ProgramExercise, todaySets: [SetEntry]) -> ExerciseDraft {
        let done = todaySets.filter { $0.exercise == exercise.name }.sorted { $0.setNumber < $1.setNumber }
        let previous = previousSession(for: exercise.name)
        let count = max(exercise.sets, done.count, 1)

        var sets: [SetDraft] = []
        for index in 0..<count {
            var draft = SetDraft()
            let reference: SetEntry? = index < previous.count ? previous[index] : previous.last
            if let reference {
                draft.weight = reference.weight.clean
                draft.weightHint = reference.weight.clean
                draft.repsHint = String(reference.reps)
            }
            if index < done.count {
                draft.weight = done[index].weight.clean
                draft.reps = String(done[index].reps)
                draft.entry = done[index]
            }
            sets.append(draft)
        }
        return ExerciseDraft(exercise: exercise, sets: sets, previous: previous)
    }

    /// Les séries de la dernière séance (autre que celle-ci) où cet exercice a été fait.
    private func previousSession(for name: String) -> [SetEntry] {
        guard let last = allSets.first(where: { $0.exercise == name && $0.sessionID != sessionID }) else { return [] }
        return allSets
            .filter { $0.sessionID == last.sessionID && $0.exercise == name }
            .sorted { $0.setNumber < $1.setNumber }
    }
}

// MARK: - Sous-vues

private struct SetRow: View {
    let number: Int
    @Binding var set: SetDraft
    let timed: Bool
    let onToggle: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Text("\(number)")
                .font(.headline)
                .foregroundStyle(.secondary)
                .frame(width: 22)

            TextField(set.weightHint, text: $set.weight)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 56)
            Text("kg").foregroundStyle(.secondary)

            Text("×").foregroundStyle(.secondary)

            TextField(set.repsHint, text: $set.reps)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 40)
            Text(timed ? "s" : "reps").foregroundStyle(.secondary)

            Spacer()

            Button(action: onToggle) {
                Image(systemName: set.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(set.isDone ? Color.green : Color.secondary)
            }
            .buttonStyle(.borderless)
        }
        .opacity(set.isDone ? 0.75 : 1)
    }
}

private struct ExerciseHeader: View {
    let exercise: ProgramExercise

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(exercise.name)
                    .font(.headline)
                    .foregroundStyle(.primary)
                if !exercise.reps.isEmpty {
                    Text("\(exercise.sets) × \(exercise.reps) · repos \(exercise.rest)")
                        .font(.caption)
                }
            }
            Spacer()
            NavigationLink {
                ExerciseHistoryView(exerciseName: exercise.name)
            } label: {
                Image(systemName: "chart.xyaxis.line")
            }
        }
        .textCase(nil)
    }
}

private struct ExerciseFooter: View {
    let exercise: ProgramExercise
    let previous: [SetEntry]

    private var summary: String {
        let weights = Set(previous.map(\.weight))
        if weights.count == 1, let weight = weights.first {
            let load = weight == 0 ? "PDC" : "\(weight.clean) kg"
            return "\(load) × " + previous.map { String($0.reps) }.joined(separator: ", ")
        }
        return previous.map { "\($0.weight.clean)×\($0.reps)" }.joined(separator: ", ")
    }

    private var shouldIncrease: Bool {
        guard let top = exercise.topOfRange, !previous.isEmpty else { return false }
        return previous.count >= exercise.sets && previous.allSatisfy { $0.reps >= top }
    }

    var body: some View {
        if let first = previous.first {
            VStack(alignment: .leading, spacing: 4) {
                Text("Dernière fois (\(first.date.formatted(.dateTime.day().month()))) : \(summary)")
                if shouldIncrease {
                    Label("Haut de fourchette atteint : augmente la charge", systemImage: "arrow.up.circle.fill")
                        .foregroundStyle(.green)
                }
            }
        }
    }
}

private struct RestBanner: View {
    let end: Date
    let onClose: () -> Void

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { timeline in
            let remaining = max(0, Int(end.timeIntervalSince(timeline.date).rounded(.up)))
            HStack(spacing: 12) {
                Image(systemName: remaining > 0 ? "timer" : "checkmark.circle.fill")
                    .font(.title2)
                    .foregroundStyle(remaining > 0 ? Color.accentColor : Color.green)
                Text(remaining > 0
                     ? "Repos  \(remaining / 60):\(String(format: "%02d", remaining % 60))"
                     : "C'est reparti !")
                    .font(.title3.monospacedDigit().bold())
                Spacer()
                Button(remaining > 0 ? "Passer" : "OK", action: onClose)
                    .buttonStyle(.bordered)
            }
            .padding()
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
            .padding(.horizontal)
            .padding(.bottom, 6)
        }
    }
}

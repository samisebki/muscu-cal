import SwiftUI
import WatchKit

struct WatchProgramView: View {
    @EnvironmentObject private var store: WatchStore

    var body: some View {
        NavigationStack {
            List {
                if let today = Program.today {
                    Section("Aujourd'hui") {
                        if today.isRest {
                            VStack(alignment: .leading) {
                                Text(today.title).font(.headline)
                                if let notes = today.notes {
                                    Text(notes).font(.footnote).foregroundStyle(.secondary)
                                }
                            }
                        } else {
                            dayLink(today)
                        }
                    }
                }
                Section("Semaine") {
                    ForEach(Program.days.filter { !$0.isRest }) { day in
                        dayLink(day)
                    }
                }
                if let lastSync = store.lastSync {
                    Section {
                        Text("Synchro iPhone : \(lastSync.formatted(.relative(presentation: .named)))")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Séance")
        }
    }

    private func dayLink(_ day: ProgramDay) -> some View {
        NavigationLink {
            WatchDayView(day: day)
        } label: {
            VStack(alignment: .leading) {
                Text(day.name).font(.headline)
                Text(day.title).font(.footnote).foregroundStyle(.secondary)
            }
        }
    }
}

struct WatchDayView: View {
    let day: ProgramDay
    @EnvironmentObject private var store: WatchStore

    var body: some View {
        List {
            ForEach(day.exercises) { exercise in
                let done = store.sets(for: exercise.name, dayTitle: day.title).count
                NavigationLink {
                    WatchExerciseView(day: day, exercise: exercise)
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(exercise.name).font(.headline).lineLimit(2)
                            Text("\(done)/\(exercise.sets) · \(exercise.reps)")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if done >= exercise.sets {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                        }
                    }
                }
            }
        }
        .navigationTitle(day.name)
    }
}

struct WatchExerciseView: View {
    let day: ProgramDay
    let exercise: ProgramExercise

    @EnvironmentObject private var store: WatchStore
    @State private var weight: Double = 0
    @State private var reps: Int = 10
    @State private var restEnd: Date?
    @State private var prepared = false
    @FocusState private var weightFocused: Bool

    private var done: [SetSnap] { store.sets(for: exercise.name, dayTitle: day.title) }
    private var previous: [SetSnap] { store.previous(for: exercise.name) }

    private var shouldIncrease: Bool {
        guard let top = exercise.topOfRange, !previous.isEmpty else { return false }
        return previous.count >= exercise.sets && previous.allSatisfy { $0.reps >= top }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                Text("Série \(done.count + 1) · objectif \(exercise.reps)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                if let restEnd {
                    WatchRestCountdown(end: restEnd) {
                        self.restEnd = nil
                        store.cancelRest()
                    }
                }

                // Poids : boutons - / + (1 kg) ou couronne (0,5 kg).
                HStack(spacing: 4) {
                    Button { weight = max(0, weight - 1) } label: { Image(systemName: "minus") }
                        .buttonStyle(.bordered)
                    HStack(alignment: .firstTextBaseline, spacing: 2) {
                        Text(weight.clean)
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .minimumScaleFactor(0.6)
                            .lineLimit(1)
                        Text("kg").font(.footnote).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
                    .background(RoundedRectangle(cornerRadius: 10)
                        .stroke(weightFocused ? Color.accentColor : Color.secondary.opacity(0.5), lineWidth: 1.5))
                    .focusable()
                    .focused($weightFocused)
                    .digitalCrownRotation($weight, from: 0, through: 300, by: 0.5,
                                          sensitivity: .low, isContinuous: false, isHapticFeedbackEnabled: true)
                    .onTapGesture { weightFocused = true }
                    Button { weight = min(300, weight + 1) } label: { Image(systemName: "plus") }
                        .buttonStyle(.bordered)
                }
                Text("Couronne : ±0,5 kg").font(.caption2).foregroundStyle(.secondary)

                // Répétitions : boutons - / +.
                HStack {
                    Button { reps = max(1, reps - 1) } label: { Image(systemName: "minus") }
                    Text("\(reps) \(exercise.timed ? "s" : "reps")")
                        .font(.title3.monospacedDigit().bold())
                        .frame(minWidth: 70)
                    Button { reps += 1 } label: { Image(systemName: "plus") }
                }
                .buttonStyle(.bordered)

                Button(action: validate) {
                    Label("Valider la série", systemImage: "checkmark")
                        .frame(maxWidth: .infinity)
                }
                .tint(.green)
                .buttonStyle(.borderedProminent)

                if shouldIncrease {
                    Label("Augmente la charge", systemImage: "arrow.up.circle.fill")
                        .font(.footnote)
                        .foregroundStyle(.green)
                }

                if !done.isEmpty {
                    VStack(spacing: 4) {
                        ForEach(done) { set in
                            HStack {
                                Text("\(set.setNumber).").foregroundStyle(.secondary)
                                Text(set.weight == 0 ? "PDC × \(set.reps)" : "\(set.weight.clean) kg × \(set.reps)")
                                Spacer()
                                Button {
                                    store.deleteSet(set)
                                } label: {
                                    Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                                }
                                .buttonStyle(.plain)
                            }
                            .font(.footnote.monospacedDigit())
                        }
                    }
                    .padding(.top, 4)
                }

                if !previous.isEmpty {
                    Text("Dernière fois : " + previous.map { "\($0.weight.clean)×\($0.reps)" }.joined(separator: " "))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
        }
        .navigationTitle(exercise.name)
        .onAppear(perform: prepare)
    }

    /// Préremplit avec la série correspondante de la dernière séance.
    private func prepare() {
        weightFocused = true
        guard !prepared else { return }
        prepared = true
        let index = done.count
        let reference: SetSnap?
        if let last = done.last {
            reference = last
        } else if index < previous.count {
            reference = previous[index]
        } else {
            reference = previous.last
        }
        if let reference {
            weight = reference.weight
            reps = reference.reps
        } else if let top = exercise.topOfRange {
            reps = top
        }
    }

    private func validate() {
        store.logSet(dayTitle: day.title, exercise: exercise.name, setNumber: done.count + 1, weight: weight, reps: reps)
        WKInterfaceDevice.current().play(.success)
        if exercise.restSeconds > 0 {
            restEnd = Date.now.addingTimeInterval(Double(exercise.restSeconds))
            store.scheduleRest(seconds: exercise.restSeconds, next: exercise.name)
        }
        // Prépare la série suivante avec la même charge, et les reps de la dernière fois.
        let next = done.count
        if next < previous.count {
            reps = previous[next].reps
        }
    }
}

struct WatchRestCountdown: View {
    let end: Date
    let onClose: () -> Void

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { timeline in
            let remaining = max(0, Int(end.timeIntervalSince(timeline.date).rounded(.up)))
            Button(action: onClose) {
                HStack {
                    Image(systemName: remaining > 0 ? "timer" : "checkmark.circle.fill")
                    Text(remaining > 0 ? "\(remaining / 60):\(String(format: "%02d", remaining % 60))" : "Go !")
                        .font(.title3.monospacedDigit().bold())
                }
                .frame(maxWidth: .infinity)
            }
            .tint(remaining > 0 ? Color.orange : Color.green)
            .buttonStyle(.bordered)
        }
    }
}

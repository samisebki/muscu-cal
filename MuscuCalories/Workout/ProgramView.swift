import SwiftUI

struct ProgramView: View {
    var body: some View {
        NavigationStack {
            List {
                if let today = Program.today {
                    Section("Aujourd'hui") {
                        DayRow(day: today)
                    }
                }
                Section("Ma semaine") {
                    ForEach(Program.days) { day in
                        DayRow(day: day)
                    }
                }
                Section("Progression") {
                    Text(Program.progressionTip)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Programme")
        }
    }
}

private struct DayRow: View {
    let day: ProgramDay

    var body: some View {
        if day.isRest {
            label
        } else {
            NavigationLink {
                WorkoutView(day: day)
            } label: {
                label
            }
        }
    }

    private var label: some View {
        HStack(spacing: 12) {
            Image(systemName: day.isRest ? "bed.double.fill" : (day.climbing != nil ? "figure.climbing" : "dumbbell.fill"))
                .font(.title3)
                .foregroundStyle(day.isRest ? Color.secondary : Color.accentColor)
                .frame(width: 32)
            VStack(alignment: .leading, spacing: 2) {
                Text(day.name).font(.headline)
                Text(day.title).font(.subheadline).foregroundStyle(.secondary)
                if day.isRest, let notes = day.notes {
                    Text(notes).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 2)
    }
}

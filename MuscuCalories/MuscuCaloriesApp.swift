import SwiftUI
import SwiftData

@main
struct MuscuCaloriesApp: App {
    let container: ModelContainer

    init() {
        do {
            container = try ModelContainer(for: SetEntry.self, FoodEntry.self, BodyWeight.self)
        } catch {
            fatalError("Impossible d'ouvrir la base de données : \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .onAppear { SyncManager.shared.start(container: container) }
        }
        .modelContainer(container)
    }
}

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TabView {
            ProgramView()
                .tabItem { Label("Séance", systemImage: "dumbbell.fill") }
            HistoryView()
                .tabItem { Label("Historique", systemImage: "chart.line.uptrend.xyaxis") }
            CaloriesView()
                .tabItem { Label("Calories", systemImage: "fork.knife") }
            WeightView()
                .tabItem { Label("Poids", systemImage: "scalemass.fill") }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { SyncManager.shared.pushSnapshot() }
        }
    }
}

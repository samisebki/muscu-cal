import Foundation
import SwiftData
import WatchConnectivity

/// Synchronise l'iPhone avec l'Apple Watch.
/// L'iPhone garde la base de données ; la montre lui envoie ce que tu notes
/// et reçoit en retour un résumé de la journée.
@MainActor
final class SyncManager: NSObject {
    static let shared = SyncManager()

    private var container: ModelContainer?
    private var observer: NSObjectProtocol?

    func start(container: ModelContainer) {
        guard self.container == nil else { return }
        self.container = container
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
        // Chaque enregistrement dans la base renvoie le résumé à la montre.
        observer = NotificationCenter.default.addObserver(forName: ModelContext.didSave, object: nil, queue: .main) { _ in
            Task { @MainActor in SyncManager.shared.pushSnapshot() }
        }
    }

    func pushSnapshot() {
        guard let container, WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated, session.isPaired, session.isWatchAppInstalled else { return }
        do {
            let snapshot = try makeSnapshot(context: container.mainContext)
            let data = try JSONEncoder().encode(snapshot)
            try session.updateApplicationContext([SyncKeys.snapshot: data])
        } catch {
            print("Synchro montre impossible : \(error)")
        }
    }

    private func makeSnapshot(context: ModelContext) throws -> PhoneSnapshot {
        let calendar = Calendar.current
        let sets = try context.fetch(FetchDescriptor<SetEntry>(sortBy: [SortDescriptor(\SetEntry.date, order: .reverse)]))
        let foods = try context.fetch(FetchDescriptor<FoodEntry>(sortBy: [SortDescriptor(\FoodEntry.date, order: .reverse)]))

        let todaySets = sets.filter { calendar.isDateInToday($0.date) }

        // Dernière séance (avant aujourd'hui) de chaque exercice.
        var lastSession: [String: UUID] = [:]
        for entry in sets where !calendar.isDateInToday(entry.date) && lastSession[entry.exercise] == nil {
            lastSession[entry.exercise] = entry.sessionID
        }
        var previous: [String: [SetSnap]] = [:]
        for (exercise, sessionID) in lastSession {
            previous[exercise] = sets
                .filter { $0.exercise == exercise && $0.sessionID == sessionID }
                .sorted { $0.setNumber < $1.setNumber }
                .map(Self.snap)
        }

        var seen = Set<String>()
        var recents: [FoodSnap] = []
        for food in foods where !seen.contains(food.name) {
            seen.insert(food.name)
            recents.append(Self.snap(food))
            if recents.count == 15 { break }
        }

        let defaults = UserDefaults.standard
        return PhoneSnapshot(
            generatedAt: .now,
            goalKcal: defaults.object(forKey: "goalKcal") as? Double ?? NutritionPlan.defaultKcal,
            goalProtein: defaults.object(forKey: "goalProtein") as? Double ?? NutritionPlan.defaultProtein,
            todayFoods: foods.filter { calendar.isDateInToday($0.date) }.map(Self.snap),
            todaySets: todaySets.map(Self.snap),
            previousSets: previous,
            recentFoods: recents
        )
    }

    private static func snap(_ entry: SetEntry) -> SetSnap {
        SetSnap(id: entry.uid, date: entry.date, dayTitle: entry.dayTitle, exercise: entry.exercise,
                setNumber: entry.setNumber, weight: entry.weight, reps: entry.reps)
    }

    private static func snap(_ entry: FoodEntry) -> FoodSnap {
        FoodSnap(id: entry.uid, date: entry.date, name: entry.name, meal: entry.meal,
                 kcal: entry.kcal, protein: entry.protein, carbs: entry.carbs, fat: entry.fat)
    }

    /// Applique dans la base ce qui a été noté sur la montre.
    private func apply(_ message: WatchMessage) {
        guard let container else { return }
        let context = container.mainContext
        do {
            switch message {
            case .addSet(let set):
                let sets = try context.fetch(FetchDescriptor<SetEntry>())
                guard !sets.contains(where: { $0.uid == set.id }) else { break }
                // Même séance que les séries déjà notées aujourd'hui pour ce jour du programme.
                let sessionID = sets.first(where: {
                    Calendar.current.isDate($0.date, inSameDayAs: set.date) && $0.dayTitle == set.dayTitle
                })?.sessionID ?? UUID()
                context.insert(SetEntry(date: set.date, sessionID: sessionID, dayTitle: set.dayTitle,
                                        exercise: set.exercise, setNumber: set.setNumber,
                                        weight: set.weight, reps: set.reps, uid: set.id))
            case .deleteSet(let id):
                for entry in try context.fetch(FetchDescriptor<SetEntry>()) where entry.uid == id {
                    context.delete(entry)
                }
            case .addFood(let food):
                let foods = try context.fetch(FetchDescriptor<FoodEntry>())
                guard !foods.contains(where: { $0.uid == food.id }) else { break }
                context.insert(FoodEntry(date: food.date, name: food.name, meal: Meal(rawValue: food.meal) ?? .snack,
                                         kcal: food.kcal, protein: food.protein, carbs: food.carbs, fat: food.fat,
                                         uid: food.id))
            case .deleteFood(let id):
                for entry in try context.fetch(FetchDescriptor<FoodEntry>()) where entry.uid == id {
                    context.delete(entry)
                }
            }
            try context.save()
        } catch {
            print("Message de la montre non appliqué : \(error)")
        }
        pushSnapshot()
    }
}

extension SyncManager: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        Task { @MainActor in SyncManager.shared.pushSnapshot() }
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }

    nonisolated func sessionWatchStateDidChange(_ session: WCSession) {
        Task { @MainActor in SyncManager.shared.pushSnapshot() }
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        guard let data = userInfo[SyncKeys.payload] as? Data,
              let message = try? JSONDecoder().decode(WatchMessage.self, from: data) else { return }
        Task { @MainActor in SyncManager.shared.apply(message) }
    }
}

import Foundation
import WatchConnectivity
import UserNotifications

/// Données de la montre : le dernier résumé reçu de l'iPhone,
/// plus ce qui a été noté sur la montre et pas encore confirmé par l'iPhone.
@MainActor
final class WatchStore: NSObject, ObservableObject {
    @Published private(set) var snapshot: PhoneSnapshot?
    @Published private(set) var localSets: [SetSnap] = []
    @Published private(set) var localFoods: [FoodSnap] = []
    @Published private(set) var deletedIDs: Set<UUID> = []

    private var started = false
    private var outbox: [WatchMessage] = []
    private let defaults = UserDefaults.standard

    // MARK: - Démarrage

    func start() {
        guard !started else { return }
        started = true
        restore()
        UNUserNotificationCenter.current().delegate = self
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    // MARK: - Lecture

    /// Séries notées aujourd'hui (iPhone + montre).
    var todaySets: [SetSnap] {
        var result: [SetSnap] = snapshot?.isFromToday == true ? (snapshot?.todaySets ?? []) : []
        let known = Set(result.map(\.id))
        result += localSets.filter { !known.contains($0.id) && Calendar.current.isDateInToday($0.date) }
        return result.filter { !deletedIDs.contains($0.id) }
    }

    func sets(for exercise: String, dayTitle: String) -> [SetSnap] {
        todaySets
            .filter { $0.exercise == exercise && $0.dayTitle == dayTitle }
            .sorted { ($0.setNumber, $0.date) < ($1.setNumber, $1.date) }
    }

    /// Séries de la dernière séance avant aujourd'hui.
    func previous(for exercise: String) -> [SetSnap] {
        guard let snapshot else { return [] }
        if !snapshot.isFromToday {
            let fromThatDay = snapshot.todaySets.filter { $0.exercise == exercise }.sorted { $0.setNumber < $1.setNumber }
            if !fromThatDay.isEmpty { return fromThatDay }
        }
        return snapshot.previousSets[exercise] ?? []
    }

    var todayFoods: [FoodSnap] {
        var result: [FoodSnap] = snapshot?.isFromToday == true ? (snapshot?.todayFoods ?? []) : []
        let known = Set(result.map(\.id))
        result += localFoods.filter { !known.contains($0.id) && Calendar.current.isDateInToday($0.date) }
        return result.filter { !deletedIDs.contains($0.id) }.sorted { $0.date > $1.date }
    }

    var recentFoods: [FoodSnap] { snapshot?.recentFoods ?? [] }
    var goalKcal: Double { snapshot?.goalKcal ?? NutritionPlan.defaultKcal }
    var goalProtein: Double { snapshot?.goalProtein ?? NutritionPlan.defaultProtein }
    var kcalToday: Double { todayFoods.reduce(0) { $0 + $1.kcal } }
    var proteinToday: Double { todayFoods.reduce(0) { $0 + $1.protein } }

    var lastSync: Date? { snapshot?.generatedAt }

    // MARK: - Écriture

    func logSet(dayTitle: String, exercise: String, setNumber: Int, weight: Double, reps: Int) {
        let set = SetSnap(id: UUID(), date: .now, dayTitle: dayTitle, exercise: exercise,
                          setNumber: setNumber, weight: weight, reps: reps)
        localSets.append(set)
        send(.addSet(set))
    }

    func deleteSet(_ set: SetSnap) {
        localSets.removeAll { $0.id == set.id }
        deletedIDs.insert(set.id)
        send(.deleteSet(set.id))
    }

    func logFood(name: String, meal: Meal, kcal: Double, protein: Double, carbs: Double, fat: Double) {
        let food = FoodSnap(id: UUID(), date: .now, name: name, meal: meal.rawValue,
                            kcal: kcal, protein: protein, carbs: carbs, fat: fat)
        localFoods.append(food)
        send(.addFood(food))
    }

    func deleteFood(_ food: FoodSnap) {
        localFoods.removeAll { $0.id == food.id }
        deletedIDs.insert(food.id)
        send(.deleteFood(food.id))
    }

    // MARK: - Minuteur de repos

    /// Programme une notification (vibration) à la fin du repos, même poignet baissé.
    func scheduleRest(seconds: Int, next exercise: String) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["rest"])
        let content = UNMutableNotificationContent()
        content.title = "Repos terminé"
        content.body = "Série suivante : \(exercise)"
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(max(seconds, 1)), repeats: false)
        center.add(UNNotificationRequest(identifier: "rest", content: content, trigger: trigger))
    }

    func cancelRest() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["rest"])
    }

    // MARK: - Envoi à l'iPhone

    private func send(_ message: WatchMessage) {
        outbox.append(message)
        flush()
        save()
    }

    /// transferUserInfo met les messages en file : ils partent dès que l'iPhone est joignable.
    private func flush() {
        guard WCSession.isSupported(), WCSession.default.activationState == .activated else { return }
        let encoder = JSONEncoder()
        for message in outbox {
            if let data = try? encoder.encode(message) {
                WCSession.default.transferUserInfo([SyncKeys.payload: data])
            }
        }
        outbox.removeAll()
        save()
    }

    fileprivate func receive(_ newSnapshot: PhoneSnapshot) {
        snapshot = newSnapshot
        // L'iPhone a confirmé ces éléments : plus besoin de les garder ici.
        let phoneSetIDs = Set(newSnapshot.todaySets.map(\.id))
        let phoneFoodIDs = Set(newSnapshot.todayFoods.map(\.id))
        localSets.removeAll { phoneSetIDs.contains($0.id) || !Calendar.current.isDateInToday($0.date) }
        localFoods.removeAll { phoneFoodIDs.contains($0.id) || !Calendar.current.isDateInToday($0.date) }
        deletedIDs = deletedIDs.filter { phoneSetIDs.contains($0) || phoneFoodIDs.contains($0) }
        save()
    }

    fileprivate func sessionActivated() {
        if let data = WCSession.default.receivedApplicationContext[SyncKeys.snapshot] as? Data,
           let received = try? JSONDecoder().decode(PhoneSnapshot.self, from: data),
           received.generatedAt > (snapshot?.generatedAt ?? .distantPast) {
            receive(received)
        }
        flush()
    }

    // MARK: - Sauvegarde locale (si la montre redémarre avant la synchro)

    private struct Stored: Codable {
        var snapshot: PhoneSnapshot?
        var localSets: [SetSnap]
        var localFoods: [FoodSnap]
        var deletedIDs: Set<UUID>
        var outbox: [WatchMessage]
    }

    private func save() {
        let stored = Stored(snapshot: snapshot, localSets: localSets, localFoods: localFoods,
                            deletedIDs: deletedIDs, outbox: outbox)
        if let data = try? JSONEncoder().encode(stored) {
            defaults.set(data, forKey: "watchStore")
        }
    }

    private func restore() {
        guard let data = defaults.data(forKey: "watchStore"),
              let stored = try? JSONDecoder().decode(Stored.self, from: data) else { return }
        snapshot = stored.snapshot
        localSets = stored.localSets
        localFoods = stored.localFoods
        deletedIDs = stored.deletedIDs
        outbox = stored.outbox
    }
}

extension WatchStore: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        Task { @MainActor in self.sessionActivated() }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        guard let data = applicationContext[SyncKeys.snapshot] as? Data,
              let snapshot = try? JSONDecoder().decode(PhoneSnapshot.self, from: data) else { return }
        Task { @MainActor in self.receive(snapshot) }
    }
}

extension WatchStore: UNUserNotificationCenterDelegate {
    /// Affiche (et fait vibrer) la fin du repos même quand l'app est ouverte.
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification,
                                            withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }
}

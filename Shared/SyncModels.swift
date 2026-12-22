import Foundation

/// Une série, telle qu'elle circule entre l'iPhone et la montre.
struct SetSnap: Codable, Identifiable, Hashable {
    var id: UUID
    var date: Date
    var dayTitle: String
    var exercise: String
    var setNumber: Int
    var weight: Double
    var reps: Int
}

/// Un aliment, tel qu'il circule entre l'iPhone et la montre.
struct FoodSnap: Codable, Identifiable, Hashable {
    var id: UUID
    var date: Date
    var name: String
    var meal: String
    var kcal: Double
    var protein: Double
    var carbs: Double
    var fat: Double
}

/// Ce que l'iPhone envoie à la montre : l'état de la journée.
struct PhoneSnapshot: Codable {
    var generatedAt: Date
    var goalKcal: Double
    var goalProtein: Double
    var todayFoods: [FoodSnap]
    var todaySets: [SetSnap]
    /// Pour chaque exercice, les séries de la dernière séance avant aujourd'hui.
    var previousSets: [String: [SetSnap]]
    var recentFoods: [FoodSnap]

    var isFromToday: Bool { Calendar.current.isDateInToday(generatedAt) }
}

/// Ce que la montre envoie à l'iPhone.
enum WatchMessage: Codable {
    case addSet(SetSnap)
    case deleteSet(UUID)
    case addFood(FoodSnap)
    case deleteFood(UUID)
}

enum SyncKeys {
    static let payload = "payload"
    static let snapshot = "snapshot"
}

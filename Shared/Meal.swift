import Foundation

enum Meal: String, CaseIterable, Identifiable {
    case breakfast, lunch, snack, dinner

    var id: String { rawValue }

    var label: String {
        switch self {
        case .breakfast: return "Repas 1 · matin"
        case .lunch: return "Repas 2 · midi"
        case .snack: return "Collation"
        case .dinner: return "Repas 3 · soir"
        }
    }

    var icon: String {
        switch self {
        case .breakfast: return "sunrise.fill"
        case .lunch: return "sun.max.fill"
        case .snack: return "takeoutbag.and.cup.and.straw.fill"
        case .dinner: return "moon.stars.fill"
        }
    }

    /// Repas le plus probable selon l'heure.
    static func guess(for date: Date = .now) -> Meal {
        let hour = Calendar.current.component(.hour, from: date)
        switch hour {
        case ..<11: return .breakfast
        case ..<15: return .lunch
        case ..<18: return .snack
        default: return .dinner
        }
    }
}

import Foundation
import SwiftData

/// Une série validée pendant une séance de musculation.
@Model
final class SetEntry {
    var date: Date
    var sessionID: UUID
    var dayTitle: String
    var exercise: String
    var setNumber: Int
    var weight: Double
    var reps: Int
    /// Identifiant stable, partagé avec l'Apple Watch.
    var uid: UUID = UUID()

    init(date: Date, sessionID: UUID, dayTitle: String, exercise: String, setNumber: Int, weight: Double, reps: Int, uid: UUID = UUID()) {
        self.uid = uid
        self.date = date
        self.sessionID = sessionID
        self.dayTitle = dayTitle
        self.exercise = exercise
        self.setNumber = setNumber
        self.weight = weight
        self.reps = reps
    }
}

/// Un aliment ou un repas ajouté au compteur de calories.
@Model
final class FoodEntry {
    var date: Date
    var name: String
    var meal: String
    var kcal: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    /// Identifiant stable, partagé avec l'Apple Watch.
    var uid: UUID = UUID()

    init(date: Date, name: String, meal: Meal, kcal: Double, protein: Double, carbs: Double, fat: Double, uid: UUID = UUID()) {
        self.uid = uid
        self.date = date
        self.name = name
        self.meal = meal.rawValue
        self.kcal = kcal
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
    }

    var mealType: Meal { Meal(rawValue: meal) ?? .snack }
}

/// Une pesée.
@Model
final class BodyWeight {
    var date: Date
    var kg: Double

    init(date: Date, kg: Double) {
        self.date = date
        self.kg = kg
    }
}

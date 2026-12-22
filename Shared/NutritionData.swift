import Foundation

/// Un repas tout prêt du plan nutrition (sport/nutrition-prise-de-masse.md).
struct FoodPreset: Identifiable {
    let name: String
    let detail: String
    let kcal: Double
    let protein: Double
    let carbs: Double
    let fat: Double
    let meal: Meal

    var id: String { name }
}

/// Un aliment de base, valeurs pour 100 g (ou 100 ml).
struct FoodItem: Identifiable {
    let name: String
    let kcal: Double
    let protein: Double
    let carbs: Double
    let fat: Double
    var unit: String = "g"
    var defaultQuantity: Double = 100

    var id: String { name }
}

enum NutritionPlan {
    static let defaultKcal = 2700.0
    static let defaultProtein = 130.0
    static let defaultCarbs = 350.0
    static let defaultFat = 75.0
    static let defaultGoalWeight = 65.0

    static let meals: [FoodPreset] = [
        FoodPreset(name: "Repas 1 complet", detail: "Avoine 100 g + lait 300 ml, banane, beurre de cacahuète 20 g, skyr 150 g", kcal: 820, protein: 43, carbs: 100, fat: 22, meal: .breakfast),
        FoodPreset(name: "Repas 2 complet", detail: "Riz/pâtes 120 g cru, poulet 180 g, légumes, huile d'olive, yaourt + fruit", kcal: 1000, protein: 55, carbs: 120, fat: 22, meal: .lunch),
        FoodPreset(name: "Repas 2 (version 2 repas)", detail: "Comme le repas 2 avec 150 g de riz ou de pâtes", kcal: 1100, protein: 57, carbs: 143, fat: 22, meal: .lunch),
        FoodPreset(name: "Repas 3 complet", detail: "Pommes de terre 300 g ou féculents 100 g, saumon 150 g ou œufs + jambon, légumes, yaourt", kcal: 750, protein: 42, carbs: 85, fat: 25, meal: .dinner),
        FoodPreset(name: "Gainer Bulk + 300 ml de lait", detail: "1 dose, vérifie l'étiquette de ton pot", kcal: 550, protein: 30, carbs: 85, fat: 9, meal: .breakfast),
    ]

    static let snacks: [FoodPreset] = [
        FoodPreset(name: "Noix de cajou 40 g + 1 fruit", detail: "La meilleure option", kcal: 300, protein: 8, carbs: 35, fat: 18, meal: .snack),
        FoodPreset(name: "Chips 40 g + yaourt à boire", detail: "2 à 3 fois par semaine max", kcal: 310, protein: 6, carbs: 38, fat: 15, meal: .snack),
        FoodPreset(name: "Mélange cajou, amandes, raisins 50 g", detail: "", kcal: 250, protein: 6, carbs: 25, fat: 14, meal: .snack),
        FoodPreset(name: "Tartine + beurre de cacahuète 20 g", detail: "", kcal: 250, protein: 9, carbs: 22, fat: 13, meal: .snack),
        FoodPreset(name: "Barre de céréales + 250 ml de lait", detail: "", kcal: 300, protein: 10, carbs: 40, fat: 10, meal: .snack),
    ]

    /// Valeurs moyennes approximatives pour 100 g, à remplacer par l'étiquette si tu l'as.
    static let foods: [FoodItem] = [
        FoodItem(name: "Flocons d'avoine", kcal: 370, protein: 13, carbs: 59, fat: 7),
        FoodItem(name: "Lait demi-écrémé", kcal: 46, protein: 3.3, carbs: 4.8, fat: 1.6, unit: "ml", defaultQuantity: 250),
        FoodItem(name: "Lait entier", kcal: 64, protein: 3.2, carbs: 4.8, fat: 3.6, unit: "ml", defaultQuantity: 250),
        FoodItem(name: "Skyr nature", kcal: 60, protein: 10, carbs: 4, fat: 0.2, defaultQuantity: 150),
        FoodItem(name: "Fromage blanc nature", kcal: 75, protein: 7.4, carbs: 3.9, fat: 3.2, defaultQuantity: 150),
        FoodItem(name: "Yaourt nature", kcal: 60, protein: 4, carbs: 5, fat: 3, defaultQuantity: 125),
        FoodItem(name: "Œufs", kcal: 140, protein: 12.5, carbs: 0.5, fat: 10, defaultQuantity: 110),
        FoodItem(name: "Blanc de poulet (cru)", kcal: 110, protein: 23, carbs: 0, fat: 1.5, defaultQuantity: 180),
        FoodItem(name: "Dinde (crue)", kcal: 105, protein: 23, carbs: 0, fat: 1.2, defaultQuantity: 180),
        FoodItem(name: "Steak haché 5 %", kcal: 125, protein: 21, carbs: 0, fat: 5, defaultQuantity: 125),
        FoodItem(name: "Bœuf (rumsteck)", kcal: 130, protein: 22, carbs: 0, fat: 4.5, defaultQuantity: 150),
        FoodItem(name: "Saumon", kcal: 200, protein: 20, carbs: 0, fat: 13, defaultQuantity: 150),
        FoodItem(name: "Thon au naturel (égoutté)", kcal: 115, protein: 26, carbs: 0, fat: 1, defaultQuantity: 110),
        FoodItem(name: "Jambon blanc", kcal: 115, protein: 20, carbs: 1, fat: 3.5, defaultQuantity: 80),
        FoodItem(name: "Riz blanc (cru)", kcal: 355, protein: 7, carbs: 79, fat: 0.6, defaultQuantity: 120),
        FoodItem(name: "Pâtes (crues)", kcal: 355, protein: 12.5, carbs: 70, fat: 1.5, defaultQuantity: 120),
        FoodItem(name: "Semoule (crue)", kcal: 360, protein: 12, carbs: 73, fat: 1.2, defaultQuantity: 100),
        FoodItem(name: "Pommes de terre", kcal: 80, protein: 2, carbs: 17, fat: 0.1, defaultQuantity: 300),
        FoodItem(name: "Pain (baguette)", kcal: 270, protein: 9, carbs: 52, fat: 1.5, defaultQuantity: 50),
        FoodItem(name: "Légumes verts", kcal: 30, protein: 2, carbs: 4, fat: 0.3, defaultQuantity: 200),
        FoodItem(name: "Banane", kcal: 90, protein: 1.1, carbs: 20, fat: 0.3, defaultQuantity: 120),
        FoodItem(name: "Pomme", kcal: 54, protein: 0.3, carbs: 12, fat: 0.2, defaultQuantity: 150),
        FoodItem(name: "Beurre de cacahuète", kcal: 600, protein: 25, carbs: 15, fat: 50, defaultQuantity: 20),
        FoodItem(name: "Huile d'olive", kcal: 900, protein: 0, carbs: 0, fat: 100, defaultQuantity: 10),
        FoodItem(name: "Beurre", kcal: 740, protein: 0.7, carbs: 0.6, fat: 82, defaultQuantity: 10),
        FoodItem(name: "Emmental", kcal: 380, protein: 28, carbs: 0, fat: 30, defaultQuantity: 30),
        FoodItem(name: "Noix de cajou", kcal: 580, protein: 18, carbs: 30, fat: 46, defaultQuantity: 40),
        FoodItem(name: "Amandes", kcal: 610, protein: 21, carbs: 9, fat: 53, defaultQuantity: 30),
        FoodItem(name: "Raisins secs", kcal: 300, protein: 3, carbs: 70, fat: 0.5, defaultQuantity: 30),
        FoodItem(name: "Chips", kcal: 540, protein: 6, carbs: 50, fat: 34, defaultQuantity: 40),
    ]
}

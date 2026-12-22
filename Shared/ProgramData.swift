import Foundation

struct ProgramExercise: Identifiable, Hashable {
    var name: String
    var sets: Int
    var reps: String
    var rest: String
    /// Exercice compté en secondes (gainage) plutôt qu'en répétitions.
    var timed: Bool = false

    var id: String { name }

    /// Haut de la fourchette : "6-10" -> 10, "10 / jambe" -> 10, "max-2" -> nil.
    var topOfRange: Int? {
        guard let first = reps.first, first.isNumber else { return nil }
        let numbers = reps.split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) }
        return numbers.count >= 2 ? numbers[1] : numbers.first
    }

    /// Durée du repos en secondes : "2 min" -> 120, "1 min 30" -> 90, "2-3 min" -> 120, "45 s" -> 45.
    var restSeconds: Int {
        let numbers = rest.split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) }
        guard let first = numbers.first else { return 0 }
        if rest.contains("min") {
            if rest.contains("-") { return first * 60 }
            return first * 60 + (numbers.count > 1 ? numbers[1] : 0)
        }
        return first
    }
}

struct ProgramDay: Identifiable {
    /// Jour de la semaine au sens de Calendar : 1 = dimanche, 2 = lundi … 7 = samedi.
    let weekday: Int
    let name: String
    let title: String
    var climbing: String? = nil
    var notes: String? = nil
    var exercises: [ProgramExercise] = []

    var id: Int { weekday }
    var isRest: Bool { exercises.isEmpty }
}

/// Programme 7 jours escalade + musculation (sport/programme-escalade-muscu.md).
enum Program {
    static let progressionTip = "Double progression : quand tu atteins le haut de la fourchette de reps sur toutes les séries, augmente la charge (+1 à 2 kg en haltères, +2,5 kg à la barre) et redescends en bas de la fourchette. Termine chaque série à 1-2 reps de l'échec. Décharge toutes les 5-6 semaines : moitié des séries."

    static let days: [ProgramDay] = [
        ProgramDay(
            weekday: 2, name: "Lundi", title: "Escalade bloc + Push",
            climbing: "Bloc intensité (1h15) : 6-8 blocs faciles pour t'échauffer, puis 4-6 blocs proches de ta limite, 3-4 essais chacun, 3-4 min de repos. Arrête dès que la qualité baisse ou qu'un doigt tire.",
            exercises: [
                ProgramExercise(name: "Développé militaire haltères assis", sets: 4, reps: "6-10", rest: "2 min"),
                ProgramExercise(name: "Développé incliné haltères", sets: 3, reps: "8-12", rest: "2 min"),
                ProgramExercise(name: "Élévations latérales haltères", sets: 4, reps: "12-15", rest: "1 min"),
                ProgramExercise(name: "Extensions triceps poulie haute (corde)", sets: 3, reps: "10-15", rest: "1 min"),
                ProgramExercise(name: "Extensions triceps au-dessus de la tête", sets: 3, reps: "10-12", rest: "1 min"),
            ]
        ),
        ProgramDay(
            weekday: 3, name: "Mardi", title: "Jambes + gainage",
            exercises: [
                ProgramExercise(name: "Squat (barre ou goblet)", sets: 4, reps: "6-10", rest: "2-3 min"),
                ProgramExercise(name: "Soulevé de terre roumain", sets: 3, reps: "8-10", rest: "2 min"),
                ProgramExercise(name: "Fentes bulgares", sets: 3, reps: "10 / jambe", rest: "1 min 30"),
                ProgramExercise(name: "Leg curl", sets: 3, reps: "10-12", rest: "1 min"),
                ProgramExercise(name: "Mollets debout", sets: 3, reps: "12-15", rest: "1 min"),
                ProgramExercise(name: "Relevés de jambes suspendu", sets: 3, reps: "10-12", rest: "1 min"),
                ProgramExercise(name: "Planche latérale", sets: 3, reps: "30-45 s / côté", rest: "45 s", timed: true),
            ]
        ),
        ProgramDay(
            weekday: 4, name: "Mercredi", title: "Escalade technique + Pecs",
            climbing: "Technique / volume (1h15), 2-3 niveaux sous ta limite : pieds précis, lecture de voie, placement des hanches. 3-4 circuits de 4 blocs faciles sans repos, 3 min de pause entre les circuits.",
            notes: "Finis par 10 min d'étirements des avant-bras, des pecs et des épaules. Épaules fatiguées : remplace les dips par des pompes lestées.",
            exercises: [
                ProgramExercise(name: "Développé couché", sets: 4, reps: "6-10", rest: "2-3 min"),
                ProgramExercise(name: "Dips buste penché", sets: 3, reps: "8-12", rest: "2 min"),
                ProgramExercise(name: "Écarté poulie vis-à-vis / pec deck", sets: 3, reps: "12-15", rest: "1 min"),
            ]
        ),
        ProgramDay(
            weekday: 5, name: "Jeudi", title: "Dos + biceps + épaules",
            notes: "Straps sur les tirages pour épargner les avant-bras. Pas de tractions lourdes : l'escalade travaille déjà le dos.",
            exercises: [
                ProgramExercise(name: "Rowing poitrine appuyée", sets: 4, reps: "8-12", rest: "2 min"),
                ProgramExercise(name: "Tirage vertical prise neutre", sets: 3, reps: "8-12", rest: "2 min"),
                ProgramExercise(name: "Oiseau haltères ou face pull", sets: 4, reps: "12-15", rest: "1 min"),
                ProgramExercise(name: "Élévations latérales poulie unilatérales", sets: 3, reps: "12-15", rest: "1 min"),
                ProgramExercise(name: "Curl incliné haltères", sets: 3, reps: "8-12", rest: "1 min 30"),
                ProgramExercise(name: "Curl marteau", sets: 3, reps: "10-12", rest: "1 min"),
                ProgramExercise(name: "Extensions de poignet", sets: 2, reps: "15-20", rest: "45 s"),
            ]
        ),
        ProgramDay(
            weekday: 6, name: "Vendredi", title: "Repos complet",
            notes: "Le repos avant la grosse séance du samedi protège les tendons des doigts. Sommeil et protéines en priorité."
        ),
        ProgramDay(
            weekday: 7, name: "Samedi", title: "Escalade projet + finisher bras",
            climbing: "Séance longue (1h30) : échauffement complet, puis ton projet ou des voies proches de ta limite. Poutre seulement si tu grimpes depuis plus d'1-2 ans sans blessure : 6 × 10 s sur réglette de 20 mm, 3 min de repos.",
            notes: "Finisher en superset, charges modérées : enchaîne les deux exercices de chaque paire, puis 1 min de repos.",
            exercises: [
                ProgramExercise(name: "Élévations latérales (superset)", sets: 3, reps: "15", rest: "enchaîner"),
                ProgramExercise(name: "Extensions triceps poulie (superset)", sets: 3, reps: "15", rest: "1 min"),
                ProgramExercise(name: "Curl biceps poulie (superset)", sets: 3, reps: "12", rest: "enchaîner"),
                ProgramExercise(name: "Pompes diamant (superset)", sets: 3, reps: "max-2", rest: "1 min"),
                ProgramExercise(name: "Rotations externes élastique", sets: 2, reps: "15", rest: "30 s"),
            ]
        ),
        ProgramDay(
            weekday: 1, name: "Dimanche", title: "Repos ou récupération active",
            notes: "Optionnel : 30-40 min de vélo, marche rapide ou natation tranquille. 15 min de mobilité : épaules, hanches, ischios, avant-bras."
        ),
    ]

    static var today: ProgramDay? {
        let weekday = Calendar.current.component(.weekday, from: .now)
        return days.first { $0.weekday == weekday }
    }
}

import Foundation

extension Double {
    /// Lit un nombre tapé au clavier, avec une virgule ou un point.
    static func parse(_ text: String) -> Double? {
        let cleaned = text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        return Double(cleaned)
    }

    /// 12 -> "12", 12.5 -> "12,5" (sans séparateur de milliers, pour les champs de saisie).
    var clean: String {
        formatted(.number.precision(.fractionLength(0...2)).grouping(.never))
    }

    /// Arrondi à l'unité, avec séparateur de milliers : 2700 -> "2 700".
    var rounded0: String {
        formatted(.number.precision(.fractionLength(0)))
    }
}

extension Date {
    var startOfDay: Date { Calendar.current.startOfDay(for: self) }

    /// L'heure à utiliser quand on ajoute quelque chose à ce jour-là.
    var entryDate: Date {
        Calendar.current.isDateInToday(self) ? .now : startOfDay.addingTimeInterval(12 * 3600)
    }

    var dayLabel: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(self) { return "Aujourd'hui" }
        if calendar.isDateInYesterday(self) { return "Hier" }
        if calendar.isDateInTomorrow(self) { return "Demain" }
        return formatted(.dateTime.weekday(.wide).day().month(.wide))
    }
}

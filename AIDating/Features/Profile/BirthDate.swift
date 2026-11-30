import Foundation

/// Converts between picker dates and the API's "YYYY-MM-DD" strings, and computes age.
nonisolated enum BirthDate {
    static let minimumAge = 18

    private static var style: Date.ISO8601FormatStyle {
        Date.ISO8601FormatStyle(timeZone: .current).year().month().day().dateSeparator(.dash)
    }

    static func string(from date: Date) -> String {
        date.formatted(style)
    }

    static func date(from string: String) -> Date? {
        try? style.parse(string)
    }

    /// Whole years between `birth` and `now`, in the given calendar.
    static func age(of birth: Date, on now: Date = .now, calendar: Calendar = .current) -> Int {
        calendar.dateComponents([.year], from: calendar.startOfDay(for: birth), to: calendar.startOfDay(for: now)).year ?? 0
    }
}

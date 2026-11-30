import Foundation

/// One person in Saved: who, and when you saved them.
nonisolated struct SavedPerson: Decodable, Identifiable, Hashable, Sendable {
    let savedAt: Date
    let person: PersonCard

    var id: String { person.userId }

    init(savedAt: Date, person: PersonCard) {
        self.savedAt = savedAt
        self.person = person
    }

    private enum CodingKeys: String, CodingKey { case savedAt, person }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        person = try container.decode(PersonCard.self, forKey: .person)
        let raw = try container.decode(String.self, forKey: .savedAt)
        guard let date = (try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(raw))
            ?? (try? Date.ISO8601FormatStyle().parse(raw)) else {
            throw DecodingError.dataCorruptedError(forKey: .savedAt, in: container, debugDescription: "Not ISO 8601: \(raw)")
        }
        savedAt = date
    }
}

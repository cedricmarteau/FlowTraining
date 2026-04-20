import Foundation

public enum MoodState: String, Codable, CaseIterable, Sendable {
    case happy
    case neutral
    case tired
}

public struct MoodEntry: Equatable, Codable, Sendable, Identifiable {
    public let id: UUID
    public let date: Date
    /// User input 1...5 (higher is better).
    public let energy: Int?
    public let mood: MoodState?

    public init(
        id: UUID = UUID(),
        date: Date = .now,
        energy: Int?,
        mood: MoodState?
    ) {
        self.id = id
        self.date = date
        self.energy = energy
        self.mood = mood
    }
}

import Foundation

public enum ExerciseCategory: String, Codable, CaseIterable, Sendable {
    case lower
    case upper
    case core
    case explosive
    case mobility
}

public enum Support: String, Codable, CaseIterable, Sendable {
    case wall
    case chair
    case step
}

public struct Exercise: Codable, Sendable, Identifiable, Equatable {
    public let id: String
    public let name: String
    public let category: ExerciseCategory
    public let intensityRange: [IntensityZone]
    public let requiresSupport: Support?

    public init(
        id: String,
        name: String,
        category: ExerciseCategory,
        intensityRange: [IntensityZone],
        requiresSupport: Support?
    ) {
        self.id = id
        self.name = name
        self.category = category
        self.intensityRange = intensityRange
        self.requiresSupport = requiresSupport
    }
}

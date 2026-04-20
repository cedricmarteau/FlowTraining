import Foundation

public enum ExerciseCategory: String, Codable, Sendable, CaseIterable, Equatable, Hashable {
    case lower
    case upper
    case core
    case explosive
    case mobility
}

public enum Support: String, Codable, Sendable, CaseIterable, Equatable, Hashable {
    case wall
    case chair
    case step
}

public struct Exercise: Codable, Sendable, Identifiable, Equatable, Hashable {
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

// IntensityZone is declared in `WorkoutSession.swift`. We extend it here to add
// the protocol conformances required by the PRD without creating file coupling.
extension IntensityZone: Equatable, Hashable, Comparable {
    private var sortRank: Int {
        switch self {
        case .z1: return 1
        case .z2: return 2
        case .z3: return 3
        case .z4: return 4
        }
    }

    public static func < (lhs: IntensityZone, rhs: IntensityZone) -> Bool {
        lhs.sortRank < rhs.sortRank
    }
}

import Foundation

public enum BlockKind: String, Codable, CaseIterable, Sendable {
    case warmup
    case run
    case exercise
    case cooldown
}

public enum WorkoutType: String, Codable, CaseIterable, Sendable {
    case hybrid
    case runOnly
    case crossOnly
}

public enum WorkoutTemplate: String, Codable, CaseIterable, Sendable {
    case hybridLight
    case hybridModerate
    case hybridIntense
    case runOnly
    case crossOnly
}

public enum IntensityZone: String, Codable, CaseIterable, Sendable {
    case z1
    case z2
    case z3
    case z4
}

public enum HRZone: String, Codable, CaseIterable, Sendable {
    case z1
    case z2
    case z3
    case z4
}

public struct PaceRange: Codable, Sendable, Equatable {
    /// Seconds per kilometer.
    public let minSecondsPerKm: Int
    /// Seconds per kilometer.
    public let maxSecondsPerKm: Int

    public init(minSecondsPerKm: Int, maxSecondsPerKm: Int) {
        self.minSecondsPerKm = minSecondsPerKm
        self.maxSecondsPerKm = maxSecondsPerKm
    }
}

public struct WorkoutBlock: Codable, Sendable, Identifiable, Equatable {
    public let id: UUID
    public let name: String
    public let kind: BlockKind
    public let duration: TimeInterval
    public let exercise: Exercise?
    public let targetPace: PaceRange?
    public let targetHRZone: HRZone?

    public init(
        id: UUID = UUID(),
        name: String,
        kind: BlockKind,
        duration: TimeInterval,
        exercise: Exercise?,
        targetPace: PaceRange?,
        targetHRZone: HRZone?
    ) {
        self.id = id
        self.name = name
        self.kind = kind
        self.duration = duration
        self.exercise = exercise
        self.targetPace = targetPace
        self.targetHRZone = targetHRZone
    }
}

public struct WorkoutSession: Codable, Sendable, Identifiable, Equatable {
    public let id: UUID
    public let type: WorkoutType
    public let template: WorkoutTemplate
    public let blocks: [WorkoutBlock]
    public let targetDuration: TimeInterval
    public let intensityZone: IntensityZone

    public init(
        id: UUID = UUID(),
        type: WorkoutType,
        template: WorkoutTemplate,
        blocks: [WorkoutBlock],
        targetDuration: TimeInterval,
        intensityZone: IntensityZone
    ) {
        self.id = id
        self.type = type
        self.template = template
        self.blocks = blocks
        self.targetDuration = targetDuration
        self.intensityZone = intensityZone
    }
}

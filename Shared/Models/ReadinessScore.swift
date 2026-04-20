import Foundation

public enum ReadinessLevel: String, Codable, CaseIterable, Sendable {
    case low
    case moderate
    case high
}

public struct ReadinessScore: Equatable, Codable, Sendable {
    public let score: Int
    public let level: ReadinessLevel

    public init(score: Int) {
        let clamped = min(100, max(0, score))
        self.score = clamped
        switch clamped {
        case 0...40: self.level = .low
        case 41...70: self.level = .moderate
        default: self.level = .high
        }
    }

    public init(score: Int, level: ReadinessLevel) {
        self.score = min(100, max(0, score))
        self.level = level
    }
}

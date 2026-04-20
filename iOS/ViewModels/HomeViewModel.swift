import Foundation
import Combine

@MainActor
public final class HomeViewModel: ObservableObject {
    @Published public private(set) var readinessScore: ReadinessScore?
    @Published public var selectedMood: MoodState?
    @Published public var energyLevel: Int = 3

    @Published public private(set) var didAdjustEnergy: Bool = false

    @Published public var proposedSession: WorkoutSession?
    @Published public var showSessionProposal: Bool = false

    private let readinessEngine: ReadinessEngine

    public init(readinessEngine: ReadinessEngine) {
        self.readinessEngine = readinessEngine
    }

    public var isMoodCheckInComplete: Bool {
        didAdjustEnergy && selectedMood != nil
    }

    public func setEnergyLevel(_ newValue: Int) {
        energyLevel = min(5, max(1, newValue))
        didAdjustEnergy = true
    }

    public func computeReadiness() async {
        let entry = MoodEntry(energy: energyLevel, mood: selectedMood)
        do {
            readinessScore = try await readinessEngine.compute(moodEntry: entry)
        } catch {
            readinessScore = nil
        }
    }

    public func proposeSession() -> WorkoutSession {
        let score = readinessScore ?? ReadinessScore(score: 60)

        let template: WorkoutTemplate
        let duration: TimeInterval
        let intensity: IntensityZone

        switch score.level {
        case .low:
            template = .hybridLight
            duration = 15 * 60
            intensity = .z1
        case .moderate:
            template = .hybridModerate
            duration = 20 * 60
            intensity = .z2
        case .high:
            template = .hybridIntense
            duration = 30 * 60
            intensity = .z3
        }

        let session = WorkoutSession(
            type: .hybrid,
            template: template,
            blocks: [],
            targetDuration: duration,
            intensityZone: intensity
        )
        proposedSession = session
        showSessionProposal = true
        return session
    }
}


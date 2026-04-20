import Foundation

public protocol ReadinessHealthDataProviding: Sendable {
    /// HRV SDNN (ms) for last night.
    func hrvLastNight() async throws -> Double?
    /// Sleep duration (minutes) for last night.
    func sleepLastNightMinutes() async throws -> Double?
    /// Load proxy for the last 7 days (e.g., active energy sum).
    func loadLast7Days() async throws -> Double?

    /// Historical HRV SDNN (ms), most recent last.
    func hrvHistoryDays() async throws -> [Double]
    /// Historical sleep duration (minutes), most recent last.
    func sleepHistoryDays() async throws -> [Double]
    /// Historical load proxy (same unit as `loadLast7Days()`), most recent last.
    func loadHistoryDays() async throws -> [Double]
}

public struct ReadinessEngine: Sendable {
    public struct Constants: Sendable {
        public var hrvBaselineWindowDays: Int = 14
        public var sleepBaselineWindowDays: Int = 7
        public var loadBaselineWindowDays: Int = 7

        public var fallbackScoreWhenAllMissing: Int = 60

        public init() {}
    }

    public struct Baselines: Equatable, Sendable {
        public let hrv: Double?
        public let sleepMinutes: Double?
        public let load: Double?

        public init(hrv: Double?, sleepMinutes: Double?, load: Double?) {
            self.hrv = hrv
            self.sleepMinutes = sleepMinutes
            self.load = load
        }
    }

    public struct Inputs: Equatable, Sendable {
        public let sleepMinutes: Double?
        public let hrvSDNN: Double?
        public let load7d: Double?
        public let moodEntry: MoodEntry?

        public init(sleepMinutes: Double?, hrvSDNN: Double?, load7d: Double?, moodEntry: MoodEntry?) {
            self.sleepMinutes = sleepMinutes
            self.hrvSDNN = hrvSDNN
            self.load7d = load7d
            self.moodEntry = moodEntry
        }
    }

    private let healthProvider: ReadinessHealthDataProviding
    private let constants: Constants

    public init(healthProvider: ReadinessHealthDataProviding, constants: Constants = .init()) {
        self.healthProvider = healthProvider
        self.constants = constants
    }

    public func compute(moodEntry: MoodEntry?) async throws -> ReadinessScore {
        let sleep = try await healthProvider.sleepLastNightMinutes()
        let hrv = try await healthProvider.hrvLastNight()
        let load = try await healthProvider.loadLast7Days()

        let hrvHistory = try await healthProvider.hrvHistoryDays()
        let sleepHistory = try await healthProvider.sleepHistoryDays()
        let loadHistory = try await healthProvider.loadHistoryDays()

        let baselines = Self.baselines(
            hrvHistory: hrvHistory,
            sleepHistoryMinutes: sleepHistory,
            loadHistory: loadHistory,
            constants: constants
        )

        let inputs = Inputs(sleepMinutes: sleep, hrvSDNN: hrv, load7d: load, moodEntry: moodEntry)
        return Self.computeScore(inputs: inputs, baselines: baselines, constants: constants)
    }

    public static func baselines(
        hrvHistory: [Double],
        sleepHistoryMinutes: [Double],
        loadHistory: [Double],
        constants: Constants = .init()
    ) -> Baselines {
        Baselines(
            hrv: movingAverage(ofMostRecent: hrvHistory, window: constants.hrvBaselineWindowDays),
            sleepMinutes: movingAverage(ofMostRecent: sleepHistoryMinutes, window: constants.sleepBaselineWindowDays),
            load: movingAverage(ofMostRecent: loadHistory, window: constants.loadBaselineWindowDays)
        )
    }

    public static func computeScore(
        inputs: Inputs,
        baselines: Baselines,
        constants: Constants = .init()
    ) -> ReadinessScore {
        // Subscores (0...100). Missing values remain nil.
        let sleepScore = normalizedPositiveMetric(value: inputs.sleepMinutes, baseline: baselines.sleepMinutes)
        let hrvScore = normalizedPositiveMetric(value: inputs.hrvSDNN, baseline: baselines.hrv)
        let loadScore = normalizedLoadMetric(value: inputs.load7d, baseline: baselines.load)
        let moodScore = moodSubscore(from: inputs.moodEntry)

        // PRD edge case: fallback 60 if everything is missing.
        if sleepScore == nil, hrvScore == nil, loadScore == nil, moodScore == nil {
            return ReadinessScore(score: constants.fallbackScoreWhenAllMissing)
        }

        // PRD edge case: "Aucune donnée HRV" => base on sleep + mood only.
        // We interpret this as: when HRV is missing, ignore load as well to keep MVP simple/predictable.
        let forceSleepMoodOnly = (hrvScore == nil)

        let components: [(weight: Double, score: Double?)] = forceSleepMoodOnly
            ? [
                (0.35, sleepScore),
                (0.15, moodScore)
            ]
            : [
                (0.35, sleepScore),
                (0.30, hrvScore),
                (0.20, loadScore.map { 100.0 - $0 }),
                (0.15, moodScore)
            ]

        let (weightedSum, weightSum) = components.reduce(into: (0.0, 0.0)) { acc, item in
            guard let s = item.score else { return }
            acc.0 += item.weight * s
            acc.1 += item.weight
        }

        // If some components are missing, renormalize the weights of the available ones.
        if weightSum > 0 {
            let score = Int((weightedSum / weightSum).rounded())
            return ReadinessScore(score: score)
        } else {
            return ReadinessScore(score: constants.fallbackScoreWhenAllMissing)
        }
    }

    // MARK: - Normalization helpers

    static func movingAverage(ofMostRecent values: [Double], window: Int) -> Double? {
        guard window > 0 else { return nil }
        let filtered = values.filter { $0.isFinite && $0 > 0 }
        guard !filtered.isEmpty else { return nil }
        let slice = filtered.suffix(window)
        guard !slice.isEmpty else { return nil }
        return slice.reduce(0, +) / Double(slice.count)
    }

    /// For "positive" metrics where higher-than-baseline should not push the score > 100 in MVP.
    static func normalizedPositiveMetric(value: Double?, baseline: Double?) -> Double? {
        guard let value, value.isFinite, value > 0 else { return nil }
        guard let baseline, baseline.isFinite, baseline > 0 else { return nil }
        let ratio = value / baseline
        return clamp(ratio * 100.0, min: 0, max: 100)
    }

    /// For load, higher is "worse". We normalize to a 0...100 "loadScore" where baseline ~= 50.
    /// ratio 0 -> 0, ratio 1 -> 50, ratio 2 -> 100 (clamped).
    static func normalizedLoadMetric(value: Double?, baseline: Double?) -> Double? {
        guard let value, value.isFinite, value >= 0 else { return nil }
        guard let baseline, baseline.isFinite, baseline > 0 else { return nil }
        let ratio = value / baseline
        return clamp((ratio / 2.0) * 100.0, min: 0, max: 100)
    }

    static func moodSubscore(from entry: MoodEntry?) -> Double? {
        guard let entry else { return nil }

        var score: Double = 50

        if let energy = entry.energy {
            let clamped = min(5, max(1, energy))
            // 1 -> 20, 5 -> 100
            score = Double(clamped - 1) / 4.0 * 80.0 + 20.0
        }

        if let mood = entry.mood {
            switch mood {
            case .happy: score += 10
            case .neutral: break
            case .tired: score -= 10
            }
        }

        return clamp(score, min: 0, max: 100)
    }

    static func clamp(_ x: Double, min: Double, max: Double) -> Double {
        Swift.max(min, Swift.min(max, x))
    }
}

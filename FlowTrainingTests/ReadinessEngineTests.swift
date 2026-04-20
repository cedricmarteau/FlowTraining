import Foundation
import Testing

@testable import FlowTraining

struct MockReadinessHealthProvider: ReadinessHealthDataProviding {
    var hrvLast: Double?
    var sleepLastMinutes: Double?
    var loadLast7d: Double?

    var hrvHistory: [Double] = []
    var sleepHistory: [Double] = []
    var loadHistory: [Double] = []

    func hrvLastNight() async throws -> Double? { hrvLast }
    func sleepLastNightMinutes() async throws -> Double? { sleepLastMinutes }
    func loadLast7Days() async throws -> Double? { loadLast7d }

    func hrvHistoryDays() async throws -> [Double] { hrvHistory }
    func sleepHistoryDays() async throws -> [Double] { sleepHistory }
    func loadHistoryDays() async throws -> [Double] { loadHistory }
}

@Suite("ReadinessEngine")
struct ReadinessEngineTests {
    @Test("All data available produces a stable score in 0...100")
    func allDataAvailable() throws {
        let baselines = ReadinessEngine.Baselines(hrv: 50, sleepMinutes: 420, load: 1000)
        let mood = MoodEntry(energy: 4, mood: .happy)
        let inputs = ReadinessEngine.Inputs(sleepMinutes: 420, hrvSDNN: 50, load7d: 1000, moodEntry: mood)

        let score = ReadinessEngine.computeScore(inputs: inputs, baselines: baselines).score
        #expect((0...100).contains(score))
        #expect(score >= 60) // With all metrics at baseline and positive mood, should be decent.
    }

    @Test("Missing HRV uses sleep + mood only")
    func missingHRVUsesSleepMoodOnly() throws {
        let baselines = ReadinessEngine.Baselines(hrv: 50, sleepMinutes: 420, load: 1000)
        let mood = MoodEntry(energy: 3, mood: .neutral)

        let inputsWithLoad = ReadinessEngine.Inputs(sleepMinutes: 420, hrvSDNN: nil, load7d: 5000, moodEntry: mood)
        let inputsWithoutLoad = ReadinessEngine.Inputs(sleepMinutes: 420, hrvSDNN: nil, load7d: 0, moodEntry: mood)

        let s1 = ReadinessEngine.computeScore(inputs: inputsWithLoad, baselines: baselines).score
        let s2 = ReadinessEngine.computeScore(inputs: inputsWithoutLoad, baselines: baselines).score
        #expect(s1 == s2)
    }

    @Test("Missing sleep still produces a score if HRV and/or mood exists")
    func missingSleepStillScores() throws {
        let baselines = ReadinessEngine.Baselines(hrv: 50, sleepMinutes: 420, load: 1000)
        let mood = MoodEntry(energy: 2, mood: .tired)
        let inputs = ReadinessEngine.Inputs(sleepMinutes: nil, hrvSDNN: 55, load7d: 1000, moodEntry: mood)

        let score = ReadinessEngine.computeScore(inputs: inputs, baselines: baselines).score
        #expect((0...100).contains(score))
    }

    @Test("Fallback score is 60 when all data is missing")
    func fallbackScoreWhenAllMissing() throws {
        let baselines = ReadinessEngine.Baselines(hrv: nil, sleepMinutes: nil, load: nil)
        let inputs = ReadinessEngine.Inputs(sleepMinutes: nil, hrvSDNN: nil, load7d: nil, moodEntry: nil)

        let score = ReadinessEngine.computeScore(inputs: inputs, baselines: baselines).score
        #expect(score == 60)
    }

    @Test("Baseline calculation uses moving average window (HRV 14d, Sleep 7d)")
    func baselineCalculationWindows() throws {
        let constants = ReadinessEngine.Constants()

        let hrvHistory = Array(1...20).map(Double.init) // last 14 => 7...20 avg = 13.5
        let sleepHistory = Array(1...10).map(Double.init) // last 7 => 4...10 avg = 7
        let loadHistory = Array(repeating: 100, count: 30)

        let baselines = ReadinessEngine.baselines(
            hrvHistory: hrvHistory,
            sleepHistoryMinutes: sleepHistory,
            loadHistory: loadHistory,
            constants: constants
        )

        #expect(baselines.hrv != nil)
        #expect(baselines.sleepMinutes != nil)
        #expect(abs((baselines.hrv ?? 0) - 13.5) < 0.0001)
        #expect(abs((baselines.sleepMinutes ?? 0) - 7.0) < 0.0001)
    }
}


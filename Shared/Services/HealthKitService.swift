import Foundation
import HealthKit

public enum HealthKitError: Error, Equatable, Sendable {
    case healthDataNotAvailable
    case authorizationDenied
    case authorizationNotDetermined
    case queryFailed(String)
}

public struct SleepSummary: Equatable, Sendable {
    /// Total sleep duration in minutes over the selected interval.
    public let totalMinutes: Double
    public let interval: DateInterval

    public init(totalMinutes: Double, interval: DateInterval) {
        self.totalMinutes = totalMinutes
        self.interval = interval
    }
}

public protocol HealthKitServiceProtocol: Sendable {
    func requestAuthorization() async throws
    /// HRV SDNN (ms) for last night.
    func fetchHRV() async throws -> Double?
    /// Sleep summary for last night.
    func fetchSleep() async throws -> SleepSummary?
    /// Active energy burned over the last 7 days (kcal).
    func fetchActiveEnergy() async throws -> Double?
    /// Workouts over the last 7 days.
    func fetchRecentWorkouts() async throws -> [HKWorkout]
}

public final class HealthKitService: HealthKitServiceProtocol {
    private let healthStore: HKHealthStore
    private let calendar: Calendar

    public init(healthStore: HKHealthStore = HKHealthStore(), calendar: Calendar = .current) {
        self.healthStore = healthStore
        self.calendar = calendar
    }

    public func requestAuthorization() async throws {
        guard HKHealthStore.isHealthDataAvailable() else {
            throw HealthKitError.healthDataNotAvailable
        }

        let typesToRead: Set<HKObjectType> = [
            HKQuantityType(.heartRateVariabilitySDNN),
            HKCategoryType(.sleepAnalysis),
            HKQuantityType(.heartRate),
            HKQuantityType(.activeEnergyBurned),
            HKQuantityType(.distanceWalkingRunning),
            HKObjectType.workoutType(),
        ]

        let typesToShare: Set<HKSampleType> = [
            HKObjectType.workoutType(),
            HKQuantityType(.activeEnergyBurned),
            HKQuantityType(.heartRate),
        ]

        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            healthStore.requestAuthorization(toShare: typesToShare, read: typesToRead) { success, error in
                if let error {
                    continuation.resume(throwing: HealthKitError.queryFailed(error.localizedDescription))
                    return
                }
                guard success else {
                    continuation.resume(throwing: HealthKitError.authorizationDenied)
                    return
                }
                continuation.resume()
            }
        }
    }

    public func fetchHRV() async throws -> Double? {
        try ensureAuthorized(for: HKQuantityType(.heartRateVariabilitySDNN))

        let interval = lastNightInterval()
        let type = HKQuantityType(.heartRateVariabilitySDNN)
        let predicate = HKQuery.predicateForSamples(withStart: interval.start, end: interval.end)
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)

        let samples: [HKQuantitySample] = try await querySamples(of: type, predicate: predicate, sortDescriptors: [sort], limit: 1)
        guard let sample = samples.first else { return nil }
        return sample.quantity.doubleValue(for: .secondUnit(with: .milli))
    }

    public func fetchSleep() async throws -> SleepSummary? {
        try ensureAuthorized(for: HKCategoryType(.sleepAnalysis))

        let interval = lastNightInterval()
        let type = HKCategoryType(.sleepAnalysis)
        let predicate = HKQuery.predicateForSamples(withStart: interval.start, end: interval.end)

        let samples: [HKCategorySample] = try await querySamples(of: type, predicate: predicate, sortDescriptors: nil, limit: HKObjectQueryNoLimit)

        let asleepValues: Set<Int> = [
            HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue,
            HKCategoryValueSleepAnalysis.asleepCore.rawValue,
            HKCategoryValueSleepAnalysis.asleepDeep.rawValue,
            HKCategoryValueSleepAnalysis.asleepREM.rawValue,
        ]

        let totalSeconds = samples
            .filter { asleepValues.contains($0.value) }
            .reduce(0.0) { $0 + $1.endDate.timeIntervalSince($1.startDate) }

        if totalSeconds <= 0 { return nil }
        return SleepSummary(totalMinutes: totalSeconds / 60.0, interval: interval)
    }

    public func fetchActiveEnergy() async throws -> Double? {
        try ensureAuthorized(for: HKQuantityType(.activeEnergyBurned))

        let end = Date()
        let start = calendar.date(byAdding: .day, value: -7, to: end) ?? end.addingTimeInterval(-7 * 24 * 3600)
        let type = HKQuantityType(.activeEnergyBurned)
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end)

        return try await withCheckedThrowingContinuation { continuation in
            let query = HKStatisticsQuery(quantityType: type, quantitySamplePredicate: predicate, options: .cumulativeSum) { _, result, error in
                if let error {
                    continuation.resume(throwing: HealthKitError.queryFailed(error.localizedDescription))
                    return
                }
                let kcal = result?.sumQuantity()?.doubleValue(for: .kilocalorie())
                continuation.resume(returning: kcal)
            }
            healthStore.execute(query)
        }
    }

    public func fetchRecentWorkouts() async throws -> [HKWorkout] {
        try ensureAuthorizedForWorkoutType()

        let end = Date()
        let start = calendar.date(byAdding: .day, value: -7, to: end) ?? end.addingTimeInterval(-7 * 24 * 3600)
        let type = HKObjectType.workoutType()
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end)
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)

        let samples: [HKWorkout] = try await querySamples(of: type, predicate: predicate, sortDescriptors: [sort], limit: HKObjectQueryNoLimit)
        return samples
    }

    // MARK: - Helpers

    private func lastNightInterval() -> DateInterval {
        let now = Date()
        let startOfToday = calendar.startOfDay(for: now)
        let start = calendar.date(byAdding: .hour, value: -12, to: startOfToday) ?? startOfToday.addingTimeInterval(-12 * 3600)
        let end = startOfToday
        return DateInterval(start: start, end: end)
    }

    private func ensureAuthorized(for type: HKObjectType) throws {
        let status = healthStore.authorizationStatus(for: type)
        switch status {
        case .notDetermined: throw HealthKitError.authorizationNotDetermined
        case .sharingDenied: throw HealthKitError.authorizationDenied
        case .sharingAuthorized: return
        @unknown default:
            throw HealthKitError.queryFailed("Unknown authorization status")
        }
    }

    private func ensureAuthorizedForWorkoutType() throws {
        // HKHealthStore.authorizationStatus(for:) requires an HKObjectType; workout type is valid here.
        try ensureAuthorized(for: HKObjectType.workoutType())
    }

    private func querySamples<T: HKSample>(
        of type: HKSampleType,
        predicate: NSPredicate?,
        sortDescriptors: [NSSortDescriptor]?,
        limit: Int
    ) async throws -> [T] {
        try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(sampleType: type, predicate: predicate, limit: limit, sortDescriptors: sortDescriptors) { _, samples, error in
                if let error {
                    continuation.resume(throwing: HealthKitError.queryFailed(error.localizedDescription))
                    return
                }
                continuation.resume(returning: (samples as? [T]) ?? [])
            }
            healthStore.execute(query)
        }
    }
}


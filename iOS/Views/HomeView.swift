import SwiftUI

public struct HomeView: View {
    @StateObject private var viewModel: HomeViewModel

    public init() {
        struct EmptyReadinessHealthProvider: ReadinessHealthDataProviding {
            func hrvLastNight() async throws -> Double? { nil }
            func sleepLastNightMinutes() async throws -> Double? { nil }
            func loadLast7Days() async throws -> Double? { nil }
            func hrvHistoryDays() async throws -> [Double] { [] }
            func sleepHistoryDays() async throws -> [Double] { [] }
            func loadHistoryDays() async throws -> [Double] { [] }
        }

        let engine = ReadinessEngine(healthProvider: EmptyReadinessHealthProvider())
        let vm = HomeViewModel(readinessEngine: engine)
        _viewModel = StateObject(wrappedValue: vm)
    }

    public init(viewModel: HomeViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                readinessCard
                moodCard
                startButton
            }
            .padding()
        }
        .task {
            await viewModel.computeReadiness()
        }
        .sheet(isPresented: $viewModel.showSessionProposal) {
            if let session = viewModel.proposedSession {
                SessionProposalView(
                    session: session,
                    onStart: { _ in
                        viewModel.showSessionProposal = false
                    },
                    onRequestAnother: {
                        _ = viewModel.proposeSession()
                    }
                )
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Flow Training")
                .font(.largeTitle)
                .fontWeight(.bold)

            Text("Tu te sens comment ?")
                .font(.headline)
                .foregroundStyle(.secondary)
        }
    }

    private var readinessCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Readiness", systemImage: "gauge.with.dots.needle.50percent")
                .font(.headline)

            if let score = viewModel.readinessScore {
                Gauge(value: Double(score.score), in: 0...100) {
                    Text("Readiness")
                } currentValueLabel: {
                    Text("\(score.score)")
                        .font(.title2)
                        .monospacedDigit()
                }
                .tint(readinessTint(for: score.level))

                Text(levelText(for: score.level))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                HStack(spacing: 12) {
                    ProgressView()
                    Text("Calcul en cours…")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var moodCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Check-in", systemImage: "face.smiling")
                .font(.headline)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Énergie")
                    Spacer()
                    Text("\(viewModel.energyLevel)")
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }

                Slider(
                    value: Binding(
                        get: { Double(viewModel.energyLevel) },
                        set: { viewModel.setEnergyLevel(Int($0.rounded())) }
                    ),
                    in: 1...5,
                    step: 1
                )

                HStack {
                    Text("Faible")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("Élevée")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Humeur")
                    .font(.subheadline)

                HStack(spacing: 12) {
                    moodButton("🙂", mood: .happy)
                    moodButton("😐", mood: .neutral)
                    moodButton("😴", mood: .tired)
                }
            }
        }
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var startButton: some View {
        Button {
            viewModel.proposeSession()
        } label: {
            Label("Démarrer", systemImage: "play.fill")
                .frame(maxWidth: .infinity)
                .font(.headline)
                .padding(.vertical, 14)
        }
        .buttonStyle(.borderedProminent)
        .disabled(!viewModel.isMoodCheckInComplete)
        .opacity(viewModel.isMoodCheckInComplete ? 1 : 0.55)
        .accessibilityHint("Disponible après le check-in humeur.")
    }

    private func moodButton(_ text: String, mood: MoodState) -> some View {
        Button {
            viewModel.selectedMood = mood
            Task { await viewModel.computeReadiness() }
        } label: {
            Text(text)
                .font(.system(size: 28))
                .frame(width: 56, height: 44)
        }
        .buttonStyle(.bordered)
        .tint(viewModel.selectedMood == mood ? .accentColor : .secondary)
    }

    private func readinessTint(for level: ReadinessLevel) -> Color {
        switch level {
        case .low: return .red
        case .moderate: return .orange
        case .high: return .green
        }
    }

    private func levelText(for level: ReadinessLevel) -> String {
        switch level {
        case .low: return "Bas"
        case .moderate: return "Modéré"
        case .high: return "Élevé"
        }
    }
}


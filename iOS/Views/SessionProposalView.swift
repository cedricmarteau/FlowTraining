import SwiftUI

public struct SessionProposalView: View {
    public let session: WorkoutSession
    public let onStart: (WorkoutSession) -> Void
    public let onRequestAnother: () -> Void

    public init(
        session: WorkoutSession,
        onStart: @escaping (WorkoutSession) -> Void,
        onRequestAnother: @escaping () -> Void
    ) {
        self.session = session
        self.onStart = onStart
        self.onRequestAnother = onRequestAnother
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Séance proposée")
                    .font(.title2)
                    .fontWeight(.bold)
                Text("Nom / durée / intensité")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            infoCard

            Button {
                onStart(session)
            } label: {
                Label("Démarrer", systemImage: "play.fill")
                    .frame(maxWidth: .infinity)
                    .font(.headline)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)

            Button {
                onRequestAnother()
            } label: {
                Label("Autre séance", systemImage: "shuffle")
                    .frame(maxWidth: .infinity)
                    .font(.headline)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.bordered)

            Spacer(minLength: 0)
        }
        .padding()
        .presentationDetents([.medium, .large])
    }

    private var infoCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "figure.mixed.cardio")
                    .foregroundStyle(.secondary)
                Text(typeText(session.type))
                    .font(.headline)
            }

            HStack {
                Label(durationText(session.targetDuration), systemImage: "clock")
                Spacer()
                Label(intensityText(session.intensityZone), systemImage: "bolt.heart")
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func durationText(_ duration: TimeInterval) -> String {
        let minutes = Int((duration / 60).rounded())
        return "\(minutes) min"
    }

    private func typeText(_ type: WorkoutType) -> String {
        switch type {
        case .hybrid: return "Hybride"
        case .runOnly: return "Course"
        case .crossOnly: return "Cross training"
        }
    }

    private func intensityText(_ zone: IntensityZone) -> String {
        switch zone {
        case .z1: return "Z1"
        case .z2: return "Z2"
        case .z3: return "Z3"
        case .z4: return "Z4"
        }
    }
}


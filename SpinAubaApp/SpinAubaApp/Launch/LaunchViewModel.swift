import Foundation
import Combine

@MainActor
final class LaunchViewModel: ObservableObject {
    enum Stage: Equatable {
        case splash
        case onboarding
        case studio
    }

    @Published private(set) var stage: Stage = .splash
    @Published private(set) var progress: Double = 0
    @Published private(set) var markPhase: Double = 0
    @Published private(set) var statusIndex = 0

    let subtitle = "Hold the green zone on every block"
    private let statuses = ["Hanging the lights", "Waxing the flywheel", "Tuning the green band", "Warming up the studio"]
    private let store = StudioStore.shared
    private var started = false

    var status: String {
        statuses[statusIndex % statuses.count]
    }

    var percentText: String {
        "\(Int((progress * 100).rounded()))"
    }

    func begin() async {
        guard !started else { return }
        started = true
        markPhase = 1
        let steps = 60
        for step in 1...steps {
            try? await Task.sleep(for: .milliseconds(38))
            let linear = Double(step) / Double(steps)
            progress = 1 - pow(1 - linear, 2.2)
            statusIndex = min(step * statuses.count / steps, statuses.count - 1)
        }
        try? await Task.sleep(for: .milliseconds(320))
        SoundBoard.shared.play(.go)
        stage = store.hasFinishedOnboarding ? .studio : .onboarding
    }

    func finishOnboarding() {
        store.hasFinishedOnboarding = true
        stage = .studio
    }
}

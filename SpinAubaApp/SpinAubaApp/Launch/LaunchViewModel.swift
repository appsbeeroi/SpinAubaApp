import Foundation
import Combine
import AppsFlyerLib

@MainActor
final class LaunchViewModel: ObservableObject {
    enum Stage: Equatable {
        case splash
        case onboarding
        case studio
    }

    enum Lane: Equatable {
        case preparing
        case native
        case page
    }

    @Published private(set) var stage: Stage = .splash
    @Published private(set) var lane: Lane = .preparing
    @Published private(set) var progress: Double = 0
    @Published private(set) var markPhase: Double = 0
    @Published private(set) var statusIndex = 0
    @Published private(set) var holding = false

    let glass = FlyGlass()
    private let statuses = ["Hanging the lights", "Waxing the flywheel", "Tuning the green band", "Warming up the studio"]
    private let store = StudioStore.shared
    private var started = false
    private var arrival: Arrival = .none

    var subtitle: String {
        FlyTuning.studioTagline
    }

    var status: String {
        statuses[statusIndex % statuses.count]
    }

    var percentText: String {
        "\(Int((progress * 100).rounded()))"
    }

    init() {
        glass.onClose = { [weak self] in
            self?.closePage()
        }
        if let kept = CadenceKeep.kept {
            arrival = .page(kept)
            glass.open(kept)
            lane = .page
        }
    }

    func begin() async {
        guard !started else { return }
        started = true
        markPhase = 1
        if case .page = lane {
            await wakeOnly()
            return
        }
        holding = true
        Task { await depart() }
        Task { await runMeter() }
    }

    func finishOnboarding() {
        store.hasFinishedOnboarding = true
        stage = .studio
    }

    private func depart() async {
        let mark = await LaneConsent.mark()
        ring()
        if let kept = CadenceKeep.kept {
            accept(kept)
            return
        }
        let watch = Task { [weak self] in
            try? await Task.sleep(for: .seconds(20))
            guard !Task.isCancelled else { return }
            self?.giveUp()
        }
        let found = await FlySounding.listen(mark)
        watch.cancel()
        if let found {
            accept(found)
        } else {
            giveUp()
        }
    }

    private func wakeOnly() async {
        _ = await LaneConsent.mark()
        ring()
    }

    private func ring() {
        let identity = AppsFlyerLib.shared().getAppsFlyerUID()
        FlyBell.bind(identity)
        FlyBell.ask()
    }

    private func accept(_ page: URL) {
        guard case .none = arrival else { return }
        arrival = .page(page)
        CadenceKeep.keep(page)
        glass.open(page)
        lane = .page
    }

    private func giveUp() {
        guard case .none = arrival else { return }
        arrival = .native
    }

    private func runMeter() async {
        let began = Date()
        var lastTick = began
        while true {
            try? await Task.sleep(for: .milliseconds(33))
            if Task.isCancelled { return }
            let now = Date()
            let elapsed = now.timeIntervalSince(began)
            let step = now.timeIntervalSince(lastTick)
            lastTick = now
            let index = min(statuses.count - 1, Int(progress * Double(statuses.count)))
            if index != statusIndex { statusIndex = index }
            if destinationReady {
                progress += (1 - progress) * min(1, step / 0.45)
                if progress >= 0.997 {
                    progress = 1
                    reveal()
                    return
                }
            } else {
                let aimed = 0.92 * (1 - exp(-elapsed / 7))
                if aimed > progress { progress = aimed }
            }
        }
    }

    private var destinationReady: Bool {
        switch arrival {
        case .none: false
        case .native: true
        case .page: glass.settled || glass.failed
        }
    }

    private func reveal() {
        holding = false
        if case .native = arrival {
            openNative()
            lane = .native
        }
    }

    private func closePage() {
        CadenceKeep.release()
        openNative()
        lane = .native
        holding = false
    }

    private func openNative() {
        stage = store.hasFinishedOnboarding ? .studio : .onboarding
    }
}

private enum Arrival: Equatable {
    case none
    case native
    case page(URL)
}

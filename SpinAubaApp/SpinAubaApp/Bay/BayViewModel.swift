import Foundation
import Combine
import StoreKit
import UIKit

@MainActor
final class BayViewModel: ObservableObject {
    struct Gauge: Identifiable {
        let title: String
        let value: String
        var id: String { title }
    }

    @Published var showsStopEditor = false
    @Published var draftStops: [String] = []
    @Published var showsRules = false
    @Published var draftGrace = 3
    @Published var draftOne = 40
    @Published var draftTwo = 65
    @Published var draftThree = 85
    @Published private(set) var rulesError: String?
    @Published var showsPrivacy = false

    let stopRange = 2...8

    private let store = StudioStore.shared
    private let dialogs = DialogCenter.shared
    private var cancellables = Set<AnyCancellable>()

    init() {
        store.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
    }

    var bay: BayProfile {
        store.document.bay
    }

    var bikeTitle: String {
        bay.bikeName.isEmpty ? "Your bike" : bay.bikeName
    }

    var bikeName: String {
        get { bay.bikeName }
        set {
            let value = String(newValue.prefix(28))
            store.updateBay { $0.bikeName = value }
        }
    }

    var gauges: [Gauge] {
        let runs = store.document.runs
        let best = runs.map(\.greenScore).max() ?? 0
        let minutes = Int((runs.reduce(0) { $0 + $1.zoneSeconds } / 60).rounded())
        return [
            Gauge(title: "Rides", value: "\(runs.count)"),
            Gauge(title: "Best", value: runs.isEmpty ? "—" : StudioFormat.percent(best)),
            Gauge(title: "Zone min", value: "\(minutes)")
        ]
    }

    var modes: [BikeMode] {
        BikeMode.allCases
    }

    var cues: [SoundCue] {
        SoundCue.allCases
    }

    var stopCount: Int {
        bay.stopNames.count
    }

    var rulesSummary: String {
        let thresholds = bay.starThresholds.sorted().map { StudioFormat.percent($0) }.joined(separator: " · ")
        return "\(bay.graceSeconds) sec grace · stars at \(thresholds)"
    }

    var rulesMatchBundle: Bool {
        bay.graceSeconds == store.rules.graceSeconds && bay.starThresholds == store.rules.starThresholds
    }

    var versionText: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        return "SpinAuba \(version)"
    }

    var seasonGoal: Int {
        FlyTuning.greenGoal
    }

    var seasonMinutes: Int {
        Int((store.document.runs.reduce(0.0) { $0 + $1.zoneSeconds } / 60).rounded())
    }

    var seasonLine: String {
        let left = max(0, seasonGoal - seasonMinutes)
        if left == 0 {
            return "The green season is full."
        }
        let shown = min(FlyTuning.ridePreview, store.document.runs.count)
        let book = shown == 0 ? "No rides in the book yet." : "Latest \(shown) rides are in the book."
        return "\(left) zone minutes to fill a season of \(seasonGoal). \(book)"
    }

    var footerNote: String {
        FlyTuning.bayFooter
    }

    func rate() {
        guard let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive }) else { return }
        SKStoreReviewController.requestReview(in: scene)
    }

    func isMuted(_ cue: SoundCue) -> Bool {
        bay.mutedCues.contains(cue)
    }

    func selectMode(_ mode: BikeMode) {
        Haptics.select()
        store.updateBay { $0.mode = mode }
    }

    func toggleCue(_ cue: SoundCue) {
        Haptics.select()
        store.updateBay { bay in
            if bay.mutedCues.contains(cue) {
                bay.mutedCues.remove(cue)
            } else {
                bay.mutedCues.insert(cue)
            }
        }
        if !isMuted(cue) {
            SoundBoard.shared.preview(cue)
        }
    }

    func preview(_ cue: SoundCue) {
        Haptics.tap()
        SoundBoard.shared.preview(cue)
    }

    func stepStops(_ delta: Int) {
        let next = min(max(stopCount + delta, stopRange.lowerBound), stopRange.upperBound)
        guard next != stopCount else { return }
        Haptics.select()
        store.updateBay { bay in
            if next > bay.stopNames.count {
                bay.stopNames.append(StudioStore.defaultStopName(for: bay.stopNames.count))
            } else {
                bay.stopNames.removeLast()
            }
        }
    }

    func openStopEditor() {
        draftStops = bay.stopNames
        showsStopEditor = true
    }

    func saveStops() {
        let names = draftStops.enumerated().map { index, name in
            let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
            return clean.isEmpty ? StudioStore.defaultStopName(for: index) : String(clean.prefix(14))
        }
        store.updateBay { $0.stopNames = names }
        Haptics.success()
        showsStopEditor = false
    }

    func openRules() {
        let sorted = bay.starThresholds.sorted()
        draftGrace = bay.graceSeconds
        draftOne = Int((sorted[safe: 0] ?? 0.4) * 100)
        draftTwo = Int((sorted[safe: 1] ?? 0.65) * 100)
        draftThree = Int((sorted[safe: 2] ?? 0.85) * 100)
        rulesError = nil
        showsRules = true
    }

    func saveRules() {
        guard draftOne < draftTwo, draftTwo < draftThree else {
            rulesError = "Each star needs a higher share than the one before it."
            return
        }
        let thresholds = [Double(draftOne) / 100, Double(draftTwo) / 100, Double(draftThree) / 100]
        let grace = draftGrace
        store.updateBay { bay in
            bay.graceSeconds = grace
            bay.starThresholds = thresholds
        }
        Haptics.success()
        showsRules = false
    }

    func requestResetRules() {
        dialogs.present(StudioDialog(
            badge: .iconSnowflake,
            title: "Back to studio rules?",
            message: "Grace goes back to \(store.rules.graceSeconds) seconds and stars to the thresholds shipped with the studio. Past rides keep their stars.",
            primary: DialogAction(title: "Restore rules") { [weak self] in
                self?.store.resetRules()
                self?.showsRules = false
            },
            secondary: DialogAction(title: "Keep mine", role: .quiet)
        ))
    }

    func setFreeLane(_ value: Bool) {
        store.updateBay { $0.freeLane = value }
    }

    func requestEraseRuns() {
        dialogs.present(StudioDialog(
            badge: .iconMoon,
            title: "Erase every ride?",
            message: "All \(store.document.runs.count) rides, their stars and personal bests leave the Log. Classes stay.",
            primary: DialogAction(title: "Erase rides", role: .destructive) { [weak self] in
                self?.store.eraseRuns()
            },
            secondary: DialogAction(title: "Keep them", role: .quiet)
        ))
    }

    func requestEraseClasses() {
        let count = store.document.classes.filter { !$0.isBundled }.count
        guard count > 0 else {
            dialogs.present(StudioDialog(
                badge: .iconLock,
                title: "Nothing to erase",
                message: "You have no classes of your own yet. Studio classes cannot be removed.",
                primary: DialogAction(title: "Got it", role: .quiet),
                secondary: nil
            ))
            return
        }
        dialogs.present(StudioDialog(
            badge: .iconLock,
            title: "Erase your classes?",
            message: "\(count) of your own classes are removed. Studio classes and the Log stay as they are.",
            primary: DialogAction(title: "Erase my classes", role: .destructive) { [weak self] in
                self?.store.eraseOwnClasses()
            },
            secondary: DialogAction(title: "Keep them", role: .quiet)
        ))
    }

    func openPrivacy() {
        Haptics.tap()
        showsPrivacy = true
    }
}

extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

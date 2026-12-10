import Foundation
import Combine

@MainActor
final class OnboardingViewModel: ObservableObject {
    enum Art {
        case flywheel
        case zone
        case stars
        case night
    }

    struct Page: Identifiable {
        let id: Int
        let kicker: String
        let title: String
        let body: String
        let art: Art
    }

    let pages: [Page] = [
        Page(id: 0, kicker: "Studio at night", title: "Spin up the night", body: "Tap the pedal to drive the flywheel. Turn the resistance and watch your cadence climb in real time.", art: .flywheel),
        Page(id: 1, kicker: "One simple rule", title: "Hold the green zone", body: "Every block sets a target and a green band on the scale. Keep the marker inside it until the block runs out.", art: .zone),
        Page(id: 2, kicker: "Earn the shine", title: "Collect the stars", body: "Time inside the band becomes your score. Finish classes, earn up to three stars and climb the Lane to midnight.", art: .stars),
        Page(id: 3, kicker: "Make it yours", title: "Set your night", body: "Pick how many minutes you promise yourself tonight, how your bike feels and the night you are riding towards.", art: .night)
    ]

    let pledgeOptions = [10, 20, 30, 45]

    @Published var index = 0
    @Published private(set) var pledgeMinutes: Int
    @Published private(set) var bikeMode: BikeMode
    @Published private(set) var nightDate: Date

    private let store = StudioStore.shared

    init() {
        pledgeMinutes = store.document.tonight.pledgeMinutes
        bikeMode = store.document.bay.mode
        nightDate = store.document.tonight.nightDate
    }

    var isLast: Bool {
        index == pages.count - 1
    }

    var primaryTitle: String {
        isLast ? "Enter the studio" : "Next"
    }

    var stepText: String {
        "\(index + 1) / \(pages.count)"
    }

    var daysToNight: Int {
        max(Date().days(until: nightDate), 0)
    }

    var nightText: String {
        StudioFormat.longDay(nightDate)
    }

    func next(finish: () -> Void) {
        if isLast {
            commit()
            finish()
        } else {
            index += 1
        }
    }

    func skip(finish: () -> Void) {
        commit()
        finish()
    }

    func selectPledge(_ minutes: Int) {
        pledgeMinutes = minutes
    }

    func selectMode(_ mode: BikeMode) {
        bikeMode = mode
    }

    func shiftNight(by days: Int) {
        let candidate = nightDate.adding(days: days)
        guard candidate.startOfDay >= Date().startOfDay else { return }
        Haptics.select()
        nightDate = candidate
    }

    private func commit() {
        store.updateTonight { plan in
            plan.pledgeMinutes = pledgeMinutes
            plan.nightDate = nightDate
        }
        store.updateBay { bay in
            bay.mode = bikeMode
        }
    }
}

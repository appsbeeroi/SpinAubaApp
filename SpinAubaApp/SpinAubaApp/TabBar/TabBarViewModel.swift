import SwiftUI
import Combine

@MainActor
final class TabBarViewModel: ObservableObject {
    @Published private(set) var selected: StudioTab = .floor
    @Published private(set) var revealOrigin: UnitPoint = UnitPoint(x: 0.1, y: 0.95)
    @Published private(set) var travel: Int = 0
    @Published var ride: RideRequest?

    let tabs = StudioTab.allCases
    let floor: FloorViewModel
    let roster: RosterViewModel
    let log: LogViewModel
    let lane: LaneViewModel
    let bay: BayViewModel

    init() {
        floor = FloorViewModel()
        roster = RosterViewModel()
        log = LogViewModel()
        lane = LaneViewModel()
        bay = BayViewModel()
        floor.onStartRide = { [weak self] in self?.ride = $0 }
        roster.onStartRide = { [weak self] in self?.ride = $0 }
        lane.onStartRide = { [weak self] in self?.ride = $0 }
    }

    func select(_ tab: StudioTab) {
        guard tab != selected else { return }
        Haptics.select()
        SoundBoard.shared.play(.tap)
        travel = tab.rawValue - selected.rawValue
        revealOrigin = UnitPoint(x: (Double(tab.rawValue) + 0.5) / Double(tabs.count), y: 0.96)
        selected = tab
    }

    func closeRide() {
        ride = nil
    }
}

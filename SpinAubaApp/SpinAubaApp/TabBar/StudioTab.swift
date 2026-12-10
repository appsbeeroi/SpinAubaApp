import SwiftUI

enum StudioTab: Int, CaseIterable, Identifiable {
    case floor
    case roster
    case log
    case lane
    case bay

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .floor: "Floor"
        case .roster: "Roster"
        case .log: "Log"
        case .lane: "Lane"
        case .bay: "Bay"
        }
    }

    var icon: ImageResource {
        switch self {
        case .floor: .tabFloor
        case .roster: .tabRoster
        case .log: .tabLog
        case .lane: .tabLane
        case .bay: .tabBay
        }
    }

    var selectedIcon: ImageResource {
        switch self {
        case .floor: .tabFloorFill
        case .roster: .tabRosterFill
        case .log: .tabLogFill
        case .lane: .tabLaneFill
        case .bay: .tabBayFill
        }
    }

    var backdrop: ImageResource {
        switch self {
        case .floor: .backgroundFloor
        case .roster: .backgroundRoster
        case .log: .backgroundLog
        case .lane: .backgroundLane
        case .bay: .backgroundBay
        }
    }
}

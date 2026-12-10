import Foundation

enum SeasonGoalKind: String, Codable, CaseIterable, Identifiable {
    case stars
    case classes
    case minutes

    var id: String { rawValue }

    var title: String {
        switch self {
        case .stars: "Stars"
        case .classes: "Classes"
        case .minutes: "Zone minutes"
        }
    }

    var unit: String {
        switch self {
        case .stars: "stars"
        case .classes: "classes"
        case .minutes: "minutes in the band"
        }
    }

    var range: ClosedRange<Int> {
        switch self {
        case .stars: 3...120
        case .classes: 1...60
        case .minutes: 10...900
        }
    }

    var step: Int {
        switch self {
        case .stars: 3
        case .classes: 1
        case .minutes: 10
        }
    }
}

struct SeasonGoal: Codable, Hashable {
    var kind: SeasonGoalKind
    var target: Int
    var startedAt: Date
}

struct SideTask: Identifiable, Codable, Hashable {
    var id: UUID
    var text: String
    var isDone: Bool
    var createdAt: Date
}

struct SeasonState: Codable, Hashable {
    var goal: SeasonGoal
    var tasks: [SideTask]
    var frostPasses: [Date]
}

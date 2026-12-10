import Foundation

enum StudioLight: String, Codable, CaseIterable, Identifiable {
    case dim
    case frost
    case spark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dim: "Dim"
        case .frost: "Frost"
        case .spark: "Spark"
        }
    }
}

struct MidnightBlock: Codable, Hashable {
    var block: ZoneBlock
    var day: Date
}

struct TonightPlan: Codable, Hashable {
    var classId: UUID?
    var pledgeMinutes: Int
    var nightDate: Date
    var light: StudioLight
    var midnight: MidnightBlock?
}

struct RideSnapshot: Codable, Hashable {
    var classId: UUID
    var includesMidnight: Bool
    var blockIndex: Int
    var elapsedInBlock: Double
    var blockCredit: [Double]
    var blockElapsed: [Double]
    var bandShift: Int
    var bandShiftUsed: Bool
    var stopIndex: Int
    var savedAt: Date
}

import Foundation

enum LegFeel: String, Codable, CaseIterable, Identifiable {
    case easy
    case solid
    case heavy

    var id: String { rawValue }

    var title: String {
        switch self {
        case .easy: "Easy"
        case .solid: "Solid"
        case .heavy: "Heavy"
        }
    }
}

struct StudioRun: Identifiable, Codable, Hashable {
    var id: UUID
    var classId: UUID
    var finishedAt: Date
    var greenScore: Double
    var stars: Int
    var classTitle: String
    var totalSec: Int
    var blockScores: [Double]
    var note: String
    var legs: LegFeel?
    var bandShift: Int
    var isManual: Bool
    var isBest: Bool
    var hadHills: Bool

    init(id: UUID = UUID(), classId: UUID, finishedAt: Date, greenScore: Double, stars: Int, classTitle: String, totalSec: Int, blockScores: [Double], note: String = "", legs: LegFeel? = nil, bandShift: Int = 0, isManual: Bool = false, isBest: Bool = false, hadHills: Bool = false) {
        self.id = id
        self.classId = classId
        self.finishedAt = finishedAt
        self.greenScore = greenScore
        self.stars = stars
        self.classTitle = classTitle
        self.totalSec = totalSec
        self.blockScores = blockScores
        self.note = note
        self.legs = legs
        self.bandShift = bandShift
        self.isManual = isManual
        self.isBest = isBest
        self.hadHills = hadHills
    }

    var zoneSeconds: Double {
        Double(totalSec) * greenScore
    }
}

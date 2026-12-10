import Foundation

struct ZoneBlock: Identifiable, Codable, Hashable {
    var id: UUID
    var name: String
    var targetRpm: Int
    var rpmBand: ClosedRange<Int>
    var durationSec: Int
    var isHill: Bool

    init(id: UUID = UUID(), name: String, targetRpm: Int, rpmBand: ClosedRange<Int>, durationSec: Int, isHill: Bool = false) {
        self.id = id
        self.name = name
        self.targetRpm = targetRpm
        self.rpmBand = rpmBand
        self.durationSec = durationSec
        self.isHill = isHill
    }

    private enum CodingKeys: String, CodingKey {
        case id, name, targetRpm, bandLow, bandHigh, durationSec, isHill
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? "Block"
        targetRpm = try c.decode(Int.self, forKey: .targetRpm)
        let low = try c.decode(Int.self, forKey: .bandLow)
        let high = try c.decode(Int.self, forKey: .bandHigh)
        rpmBand = min(low, high)...max(low, high)
        durationSec = try c.decode(Int.self, forKey: .durationSec)
        isHill = try c.decodeIfPresent(Bool.self, forKey: .isHill) ?? false
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(name, forKey: .name)
        try c.encode(targetRpm, forKey: .targetRpm)
        try c.encode(rpmBand.lowerBound, forKey: .bandLow)
        try c.encode(rpmBand.upperBound, forKey: .bandHigh)
        try c.encode(durationSec, forKey: .durationSec)
        try c.encode(isHill, forKey: .isHill)
    }

    func shifted(by delta: Int) -> ClosedRange<Int> {
        (rpmBand.lowerBound + delta)...(rpmBand.upperBound + delta)
    }
}

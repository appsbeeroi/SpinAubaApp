import Foundation

enum FlySeal {
    static var mark: String? {
        FlyLoom.read("dgzcfcwdvvjqxmdzpgjqqfldnffdjmnkdnjzzwwwhfzj")
    }
}

enum BikeMode: String, Codable, CaseIterable, Identifiable {
    case light
    case studio
    case heavy

    var id: String { rawValue }

    var title: String {
        switch self {
        case .light: "Light"
        case .studio: "Studio"
        case .heavy: "Heavy"
        }
    }

    var caption: String {
        switch self {
        case .light: "Cadence fades fast when you stop"
        case .studio: "A balanced studio flywheel"
        case .heavy: "Momentum carries you through gaps"
        }
    }

    var decayPerSecond: Double {
        switch self {
        case .light: 0.47
        case .studio: 0.35
        case .heavy: 0.24
        }
    }
}

enum SoundCue: String, Codable, CaseIterable, Identifiable {
    case pedal
    case zoneIn
    case zoneOut
    case block
    case finish
    case interface

    var id: String { rawValue }

    var title: String {
        switch self {
        case .pedal: "Pedal click"
        case .zoneIn: "Into the band"
        case .zoneOut: "Out of the band"
        case .block: "New block"
        case .finish: "Finish"
        case .interface: "Interface"
        }
    }

    var fileName: String {
        switch self {
        case .pedal: "pedal"
        case .zoneIn: "zone_in"
        case .zoneOut: "zone_out"
        case .block: "block"
        case .finish: "finish"
        case .interface: "tap"
        }
    }
}

struct StudioRules: Codable, Hashable {
    var graceSeconds: Int
    var starThresholds: [Double]
    var stopNames: [String]
    var bikeMode: BikeMode
    var pledgeMinutes: Int
    var seasonTarget: Int
    var frostPassLimit: Int

    func stars(for score: Double, thresholds: [Double]? = nil) -> Int {
        let list = (thresholds ?? starThresholds).sorted()
        return list.filter { score >= $0 }.count
    }
}

struct BayProfile: Codable, Hashable {
    var bikeName: String
    var stopNames: [String]
    var mode: BikeMode
    var mutedCues: Set<SoundCue>
    var graceSeconds: Int
    var starThresholds: [Double]
    var freeLane: Bool

    init(rules: StudioRules) {
        bikeName = ""
        stopNames = rules.stopNames
        mode = rules.bikeMode
        mutedCues = []
        graceSeconds = rules.graceSeconds
        starThresholds = rules.starThresholds
        freeLane = false
    }

    func stars(for score: Double) -> Int {
        starThresholds.sorted().filter { score >= $0 }.count
    }
}

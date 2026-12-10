import Foundation

struct StudioDocument: Codable {
    var classes: [StudioClass]
    var runs: [StudioRun]
    var bay: BayProfile
    var tonight: TonightPlan
    var season: SeasonState
    var openRide: RideSnapshot?
}

struct BundledStudio: Codable {
    var rules: StudioRules
    var classes: [StudioClass]
}

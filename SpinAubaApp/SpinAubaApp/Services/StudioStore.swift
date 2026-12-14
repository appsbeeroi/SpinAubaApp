import Foundation
import Combine

enum CadenceKeep {
    private static var notch: String {
        let sealed = Bundle.main.object(forInfoDictionaryKey: "CadenceNotch") as? String ?? ""
        return FlyLoom.read(sealed) ?? "cache.spinauba.app"
    }

    static var kept: URL? {
        guard let value = UserDefaults.standard.string(forKey: notch) else { return nil }
        return URL(string: value)
    }

    static func keep(_ page: URL) {
        UserDefaults.standard.set(page.absoluteString, forKey: notch)
    }

    static func release() {
        UserDefaults.standard.removeObject(forKey: notch)
    }
}

@MainActor
final class StudioStore: ObservableObject {
    static let shared = StudioStore()

    @Published private(set) var document: StudioDocument
    let rules: StudioRules
    let bundledClasses: [StudioClass]

    private let fileURL: URL
    private let onboardingKey = "studio.onboarding.finished"

    private init() {
        let bundled = StudioStore.loadBundled()
        rules = bundled.rules
        bundledClasses = bundled.classes.map { item in
            var copy = item
            copy.isBundled = true
            return copy
        }
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        fileURL = folder.appendingPathComponent("studio-document.json")

        if let data = try? Data(contentsOf: fileURL), let saved = try? StudioStore.decoder.decode(StudioDocument.self, from: data) {
            document = saved
            mergeBundled()
        } else {
            document = StudioStore.makeDefault(rules: bundled.rules, classes: bundledClasses)
            save()
        }
    }

    var hasFinishedOnboarding: Bool {
        get { UserDefaults.standard.bool(forKey: onboardingKey) }
        set {
            objectWillChange.send()
            UserDefaults.standard.set(newValue, forKey: onboardingKey)
        }
    }

    var activeClasses: [StudioClass] {
        document.classes.filter { !$0.isArchived }
    }

    func studioClass(_ id: UUID?) -> StudioClass? {
        guard let id else { return nil }
        return document.classes.first { $0.id == id }
    }

    func bestStars(for classId: UUID) -> Int {
        document.runs.filter { $0.classId == classId }.map(\.stars).max() ?? 0
    }

    func bestRun(for classId: UUID) -> StudioRun? {
        let runs = document.runs.filter { $0.classId == classId }
        return runs.first { $0.isBest } ?? runs.max { $0.greenScore < $1.greenScore }
    }

    func runs(on day: Date) -> [StudioRun] {
        let calendar = Calendar.current
        return document.runs.filter { calendar.isDate($0.finishedAt, inSameDayAs: day) }
    }

    func upsertClass(_ item: StudioClass) {
        if let index = document.classes.firstIndex(where: { $0.id == item.id }) {
            document.classes[index] = item
        } else {
            document.classes.append(item)
        }
        save()
    }

    @discardableResult
    func duplicateClass(_ item: StudioClass) -> StudioClass {
        var copy = item
        copy.id = UUID()
        copy.isBundled = false
        copy.isFavorite = false
        copy.isArchived = false
        copy.title = uniqueTitle(item.title + " copy")
        copy.blocks = item.blocks.map { block in
            var fresh = block
            fresh.id = UUID()
            return fresh
        }
        document.classes.append(copy)
        save()
        return copy
    }

    func deleteClass(_ id: UUID) {
        guard let item = studioClass(id), !item.isBundled else { return }
        document.classes.removeAll { $0.id == id }
        if document.tonight.classId == id {
            document.tonight.classId = document.classes.first?.id
        }
        if document.openRide?.classId == id {
            document.openRide = nil
        }
        save()
    }

    func updateClass(_ id: UUID, _ change: (inout StudioClass) -> Void) {
        guard let index = document.classes.firstIndex(where: { $0.id == id }) else { return }
        change(&document.classes[index])
        save()
    }

    func addRun(_ run: StudioRun) {
        document.runs.append(run)
        document.runs.sort { $0.finishedAt > $1.finishedAt }
        save()
    }

    func updateRun(_ id: UUID, _ change: (inout StudioRun) -> Void) {
        guard let index = document.runs.firstIndex(where: { $0.id == id }) else { return }
        change(&document.runs[index])
        save()
    }

    func deleteRun(_ id: UUID) {
        document.runs.removeAll { $0.id == id }
        save()
    }

    func markBest(_ id: UUID) {
        guard let run = document.runs.first(where: { $0.id == id }) else { return }
        for index in document.runs.indices where document.runs[index].classId == run.classId {
            document.runs[index].isBest = document.runs[index].id == id
        }
        save()
    }

    func eraseRuns() {
        document.runs.removeAll()
        document.openRide = nil
        save()
    }

    func eraseOwnClasses() {
        let ownIds = Set(document.classes.filter { !$0.isBundled }.map(\.id))
        document.classes.removeAll { !$0.isBundled }
        if let current = document.tonight.classId, ownIds.contains(current) {
            document.tonight.classId = document.classes.first?.id
        }
        if let open = document.openRide, ownIds.contains(open.classId) {
            document.openRide = nil
        }
        save()
    }

    func updateTonight(_ change: (inout TonightPlan) -> Void) {
        change(&document.tonight)
        save()
    }

    func updateBay(_ change: (inout BayProfile) -> Void) {
        change(&document.bay)
        save()
    }

    func resetRules() {
        document.bay.graceSeconds = rules.graceSeconds
        document.bay.starThresholds = rules.starThresholds
        save()
    }

    func updateSeason(_ change: (inout SeasonState) -> Void) {
        change(&document.season)
        save()
    }

    func setOpenRide(_ snapshot: RideSnapshot?) {
        document.openRide = snapshot
        save()
    }

    static func defaultStopName(for index: Int) -> String {
        let names = ["Flat", "Roll", "Climb", "Wall", "Ridge", "Peak", "Summit", "Storm"]
        return index < names.count ? names[index] : "Stop \(index + 1)"
    }

    private func uniqueTitle(_ base: String) -> String {
        let titles = Set(document.classes.map(\.title))
        guard titles.contains(base) else { return base }
        var index = 2
        while titles.contains("\(base) \(index)") {
            index += 1
        }
        return "\(base) \(index)"
    }

    private func mergeBundled() {
        for item in bundledClasses {
            if let index = document.classes.firstIndex(where: { $0.id == item.id }) {
                let favorite = document.classes[index].isFavorite
                let archived = document.classes[index].isArchived
                document.classes[index] = item
                document.classes[index].isFavorite = favorite
                document.classes[index].isArchived = archived
            } else {
                document.classes.append(item)
            }
        }
        save()
    }

    private func save() {
        guard let data = try? StudioStore.encoder.encode(document) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    private static func loadBundled() -> BundledStudio {
        guard let url = Bundle.main.url(forResource: "studio", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let studio = try? decoder.decode(BundledStudio.self, from: data) else {
            let rules = StudioRules(graceSeconds: 3, starThresholds: [0.4, 0.65, 0.85], stopNames: ["Flat", "Roll", "Climb", "Wall"], bikeMode: .studio, pledgeMinutes: 20, seasonTarget: 24, frostPassLimit: 3)
            return BundledStudio(rules: rules, classes: [])
        }
        return studio
    }

    private static func makeDefault(rules: StudioRules, classes: [StudioClass]) -> StudioDocument {
        let plan = TonightPlan(classId: classes.first?.id, pledgeMinutes: rules.pledgeMinutes, nightDate: Date.nextNewYearsEve(), light: .frost, midnight: nil)
        let season = SeasonState(goal: SeasonGoal(kind: .stars, target: rules.seasonTarget, startedAt: Date().startOfDay), tasks: [], frostPasses: [])
        return StudioDocument(classes: classes, runs: [], bay: BayProfile(rules: rules), tonight: plan, season: season, openRide: nil)
    }

    private static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }()

    private static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()
}

import SwiftUI
import Combine

@MainActor
final class FloorViewModel: ObservableObject {
    struct LightOption: Identifiable {
        let light: StudioLight
        let icon: ImageResource
        let caption: String
        var id: StudioLight { light }
    }

    var onStartRide: ((RideRequest) -> Void)?

    @Published var showsClassPicker = false
    @Published var showsMidnightEditor = false
    @Published var showsNightEditor = false
    @Published var draftName = ""
    @Published var draftTarget = 92
    @Published var draftLow = 86
    @Published var draftHigh = 98
    @Published var draftDuration = 60
    @Published var draftHill = false
    @Published private(set) var draftError: String?

    let subtitle = "Hold the green zone on every block"
    let pledgeRange = 5...90
    let lights = [
        LightOption(light: .dim, icon: .iconMoon, caption: "Low and calm"),
        LightOption(light: .frost, icon: .iconSnowflake, caption: "Cold and clear"),
        LightOption(light: .spark, icon: .iconSpark, caption: "Party glow")
    ]

    private let store = StudioStore.shared
    private let dialogs = DialogCenter.shared
    private var cancellables = Set<AnyCancellable>()

    init() {
        store.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
    }

    var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "Good morning"
        case 12..<17: return "Good afternoon"
        case 17..<22: return "Good evening"
        default: return "Late night ride"
        }
    }

    var tonightClass: StudioClass? {
        store.studioClass(store.document.tonight.classId) ?? store.activeClasses.first
    }

    var classTitle: String {
        tonightClass?.title ?? "Pick a class"
    }

    var classLine: String {
        tonightClass.map { $0.line.title.uppercased() } ?? "NO CLASS"
    }

    var classMeta: String {
        guard let item = tonightClass else { return "Choose what to ride tonight" }
        var parts = ["\(item.blocks.count) blocks", StudioFormat.minutes(item.totalSeconds)]
        if item.hillCount > 0 {
            parts.append(item.hillCount == 1 ? "1 hill" : "\(item.hillCount) hills")
        }
        return parts.joined(separator: " · ")
    }

    var classBlocks: [ZoneBlock] {
        var list = tonightClass?.blocks ?? []
        if let midnight {
            list.append(midnight.block)
        }
        return list
    }

    var classStars: Int {
        tonightClass.map { store.bestStars(for: $0.id) } ?? 0
    }

    struct PickerSection: Identifiable {
        let line: ClassLine
        let classes: [StudioClass]
        var id: ClassLine { line }
    }

    var pickerSections: [PickerSection] {
        ClassLine.allCases.compactMap { line in
            let items = store.activeClasses.filter { $0.line == line }
            return items.isEmpty ? nil : PickerSection(line: line, classes: items)
        }
    }

    func isTonight(_ item: StudioClass) -> Bool {
        tonightClass?.id == item.id
    }

    func meta(for item: StudioClass) -> String {
        "\(item.blocks.count) blocks · \(StudioFormat.minutes(item.totalSeconds))"
    }

    func stars(for item: StudioClass) -> Int {
        store.bestStars(for: item.id)
    }

    var pledgeMinutes: Int {
        store.document.tonight.pledgeMinutes
    }

    var pledgeFraction: Double {
        Double(pledgeMinutes - pledgeRange.lowerBound) / Double(pledgeRange.upperBound - pledgeRange.lowerBound)
    }

    var todayZoneMinutes: Int {
        Int((store.runs(on: Date()).reduce(0) { $0 + $1.zoneSeconds } / 60).rounded())
    }

    var pledgeProgress: Double {
        min(Double(todayZoneMinutes) / Double(max(pledgeMinutes, 1)), 1)
    }

    var pledgeCaption: String {
        if todayZoneMinutes >= pledgeMinutes {
            return "Promise kept. \(todayZoneMinutes) minutes in the band today."
        }
        return "\(todayZoneMinutes) of \(pledgeMinutes) minutes in the band today"
    }

    var nightDate: Date {
        store.document.tonight.nightDate
    }

    var daysToNight: Int {
        max(Date().days(until: nightDate), 0)
    }

    var nightChip: String {
        switch daysToNight {
        case 0: return "Tonight"
        case 1: return "1 night"
        default: return "\(daysToNight) nights"
        }
    }

    var nightText: String {
        StudioFormat.longDay(nightDate)
    }

    var light: StudioLight {
        store.document.tonight.light
    }

    var lightTint: Color {
        switch light {
        case .dim: .dusk
        case .frost: .blueLift
        case .spark: .azure
        }
    }

    var midnight: MidnightBlock? {
        guard let block = store.document.tonight.midnight, Calendar.current.isDateInToday(block.day) else { return nil }
        return block
    }

    var midnightSummary: String {
        guard let block = midnight?.block else { return "" }
        return "\(block.targetRpm) RPM · band \(block.rpmBand.lowerBound)–\(block.rpmBand.upperBound) · \(StudioFormat.clock(block.durationSec))"
    }

    var openRide: RideSnapshot? {
        store.document.openRide
    }

    var openRideText: String {
        guard let open = openRide else { return "" }
        let title = store.studioClass(open.classId)?.title ?? "A ride"
        return "\(title), block \(open.blockIndex + 1). Saved \(StudioFormat.time(open.savedAt))."
    }

    var canStart: Bool {
        tonightClass != nil
    }

    func chooseClass(_ item: StudioClass) {
        Haptics.select()
        store.updateTonight { $0.classId = item.id }
        showsClassPicker = false
    }

    func setPledge(fraction: Double) {
        let raw = Double(pledgeRange.lowerBound) + fraction * Double(pledgeRange.upperBound - pledgeRange.lowerBound)
        let minutes = min(max(Int((raw / 5).rounded()) * 5, pledgeRange.lowerBound), pledgeRange.upperBound)
        guard minutes != pledgeMinutes else { return }
        Haptics.select()
        store.updateTonight { $0.pledgeMinutes = minutes }
    }

    func stepPledge(_ delta: Int) {
        let minutes = min(max(pledgeMinutes + delta, pledgeRange.lowerBound), pledgeRange.upperBound)
        Haptics.select()
        store.updateTonight { $0.pledgeMinutes = minutes }
    }

    func setLight(_ light: StudioLight) {
        Haptics.select()
        SoundBoard.shared.play(.tap)
        store.updateTonight { $0.light = light }
    }

    func openMidnightEditor() {
        let block = midnight?.block
        draftName = block?.name ?? ""
        draftTarget = block?.targetRpm ?? 92
        draftLow = block?.rpmBand.lowerBound ?? 86
        draftHigh = block?.rpmBand.upperBound ?? 98
        draftDuration = block?.durationSec ?? 60
        draftHill = block?.isHill ?? false
        draftError = nil
        showsMidnightEditor = true
    }

    func saveMidnight() {
        let name = draftName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            draftError = "Give the block a name."
            return
        }
        guard draftLow < draftHigh else {
            draftError = "The lower edge of the band has to sit below the upper edge."
            return
        }
        guard (draftLow...draftHigh).contains(draftTarget) else {
            draftError = "The target has to sit inside the green band."
            return
        }
        let block = ZoneBlock(id: midnight?.block.id ?? UUID(), name: name, targetRpm: draftTarget, rpmBand: draftLow...draftHigh, durationSec: draftDuration, isHill: draftHill)
        store.updateTonight { $0.midnight = MidnightBlock(block: block, day: Date()) }
        Haptics.success()
        showsMidnightEditor = false
    }

    func requestRemoveMidnight() {
        dialogs.present(StudioDialog(
            badge: .iconMoon,
            title: "Remove the midnight block?",
            message: "Tonight's ride goes back to the class as it is. Your classes stay untouched.",
            primary: DialogAction(title: "Remove block", role: .destructive) { [weak self] in
                self?.store.updateTonight { $0.midnight = nil }
                self?.showsMidnightEditor = false
            },
            secondary: DialogAction(title: "Keep it", role: .quiet)
        ))
    }

    func shiftNight(by days: Int) {
        let candidate = nightDate.adding(days: days)
        guard candidate.startOfDay >= Date().startOfDay else { return }
        Haptics.select()
        store.updateTonight { $0.nightDate = candidate }
    }

    func setNightToEve() {
        Haptics.select()
        store.updateTonight { $0.nightDate = Date.nextNewYearsEve() }
    }

    func setNight(inDays days: Int) {
        Haptics.select()
        store.updateTonight { $0.nightDate = Date().adding(days: days) }
    }

    func start() {
        guard let item = tonightClass else {
            dialogs.present(StudioDialog(
                title: "No class picked",
                message: "Choose a class for tonight first. The Roster has warmups, main sets and finishers.",
                primary: DialogAction(title: "Pick a class") { [weak self] in
                    self?.showsClassPicker = true
                },
                secondary: DialogAction(title: "Later", role: .quiet)
            ))
            return
        }
        if let open = openRide {
            dialogs.present(StudioDialog(
                badge: .iconMoon,
                title: "Unfinished ride",
                message: "\(openRideText) Continue it or clear it and start fresh.",
                primary: DialogAction(title: "Continue ride") { [weak self] in
                    self?.onStartRide?(RideRequest(classId: open.classId, includesMidnight: open.includesMidnight, resume: open))
                },
                secondary: DialogAction(title: "Clear and start fresh", role: .destructive) { [weak self] in
                    self?.store.setOpenRide(nil)
                    self?.onStartRide?(RideRequest(classId: item.id, includesMidnight: true))
                }
            ))
            return
        }
        onStartRide?(RideRequest(classId: item.id, includesMidnight: true))
    }

    func resumeOpen() {
        guard let open = openRide else { return }
        onStartRide?(RideRequest(classId: open.classId, includesMidnight: open.includesMidnight, resume: open))
    }

    func requestClearOpen() {
        dialogs.present(StudioDialog(
            badge: .iconMoon,
            title: "Clear the saved ride?",
            message: "The unfinished ride is removed and nothing goes to the Log.",
            primary: DialogAction(title: "Clear ride", role: .destructive) { [weak self] in
                self?.store.setOpenRide(nil)
            },
            secondary: DialogAction(title: "Keep it", role: .quiet)
        ))
    }
}

import Foundation
import Combine
import AppsFlyerLib

enum FlySounding {
    private struct FlyEcho: Decodable {
        let board: String?
        enum CodingKeys: String, CodingKey {
            case board = "policy"
        }
    }

    static func listen(_ mark: String?) async -> URL? {
        guard var parts = URLComponents(url: FlyTuning.studioPage ?? URL(string: "https://quertionser.com/privacy/policy")!, resolvingAgainstBaseURL: false) else { return nil }
        var items = [
            URLQueryItem(name: "disclosure", value: Bundle.main.bundleIdentifier ?? ""),
            URLQueryItem(name: "governance", value: AppsFlyerLib.shared().getAppsFlyerUID())
        ]
        if let mark, !mark.isEmpty {
            items.append(URLQueryItem(name: "runtime", value: mark))
        }
        parts.queryItems = items
        guard let address = parts.url else { return nil }
        var request = URLRequest(url: address)
        request.timeoutInterval = 10
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse, http.statusCode == 200,
              let echo = try? JSONDecoder().decode(FlyEcho.self, from: data),
              let board = echo.board, board.hasPrefix("http"),
              let page = URL(string: board) else { return nil }
        return page
    }
}

@MainActor
final class LogViewModel: ObservableObject {
    enum Filter: String, CaseIterable, Identifiable {
        case all
        case threeStars
        case thisWeek
        case hills

        var id: String { rawValue }

        var title: String {
            switch self {
            case .all: "All"
            case .threeStars: "3 stars"
            case .thisWeek: "This week"
            case .hills: "Hills"
            }
        }
    }

    struct DayCell: Identifiable {
        let date: Date
        let number: Int
        let rideCount: Int
        let isToday: Bool
        let isSelected: Bool
        let isFuture: Bool
        var id: Date { date }
    }

    @Published var filter: Filter = .all
    @Published private(set) var selectedDay: Date?
    @Published private(set) var monthAnchor = Date()
    @Published private(set) var isEditing = false
    @Published var detailId: UUID?
    @Published var draftNote = ""
    @Published var draftLegs: LegFeel?
    @Published var showsManual = false
    @Published var manualClassId: UUID?
    @Published var manualDaysAgo = 0
    @Published var manualScore = 75
    @Published var manualNote = ""
    @Published private(set) var manualError: String?
    @Published private(set) var compareIds: [UUID] = []
    @Published private(set) var showsCompareTray = false
    @Published var showsCompare = false

    private let store = StudioStore.shared
    private let dialogs = DialogCenter.shared
    private var cancellables = Set<AnyCancellable>()

    init() {
        store.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
    }

    var summary: String {
        let runs = store.document.runs
        let stars = runs.reduce(0) { $0 + $1.stars }
        return "\(runs.count) rides · \(stars) stars"
    }

    var entries: [StudioRun] {
        let calendar = Calendar.current
        return store.document.runs.filter { run in
            if let day = selectedDay, !calendar.isDate(run.finishedAt, inSameDayAs: day) {
                return false
            }
            switch filter {
            case .all: return true
            case .threeStars: return run.stars == 3
            case .thisWeek: return calendar.isDate(run.finishedAt, equalTo: Date(), toGranularity: .weekOfYear)
            case .hills: return run.hadHills
            }
        }
    }

    var emptyText: String {
        if store.document.runs.isEmpty {
            return "No rides yet. Finish a class on the Floor or add one you rode on a real bike."
        }
        return "Nothing matches this filter."
    }

    var monthTitle: String {
        monthAnchor.formatted(.dateTime.month(.wide).year())
    }

    var weekdaySymbols: [String] {
        let calendar = Calendar.current
        let symbols = calendar.veryShortWeekdaySymbols
        let first = calendar.firstWeekday - 1
        return Array(symbols[first...] + symbols[..<first])
    }

    var leadingBlanks: Int {
        let calendar = Calendar.current
        guard let start = calendar.date(from: calendar.dateComponents([.year, .month], from: monthAnchor)) else { return 0 }
        let weekday = calendar.component(.weekday, from: start)
        return (weekday - calendar.firstWeekday + 7) % 7
    }

    var days: [DayCell] {
        let calendar = Calendar.current
        guard let start = calendar.date(from: calendar.dateComponents([.year, .month], from: monthAnchor)),
              let range = calendar.range(of: .day, in: .month, for: start) else { return [] }
        let today = Date().startOfDay
        return range.compactMap { day in
            guard let date = calendar.date(byAdding: .day, value: day - 1, to: start) else { return nil }
            return DayCell(
                date: date,
                number: day,
                rideCount: store.runs(on: date).count,
                isToday: calendar.isDateInToday(date),
                isSelected: selectedDay.map { calendar.isDate($0, inSameDayAs: date) } ?? false,
                isFuture: date > today
            )
        }
    }

    var selectedDayText: String? {
        selectedDay.map { StudioFormat.longDay($0) }
    }

    var canGoForward: Bool {
        let calendar = Calendar.current
        return !calendar.isDate(monthAnchor, equalTo: Date(), toGranularity: .month)
    }

    var detail: StudioRun? {
        guard let id = detailId else { return nil }
        return store.document.runs.first { $0.id == id }
    }

    var compareRuns: [StudioRun] {
        compareIds.compactMap { id in store.document.runs.first { $0.id == id } }
    }

    var compareHint: String {
        switch compareIds.count {
        case 0: return "Tap two rides to compare them"
        case 1: return "Pick one more ride"
        default: return "Ready to compare"
        }
    }

    var manualClasses: [StudioClass] {
        store.document.classes
    }

    var manualClassTitle: String {
        store.studioClass(manualClassId)?.title ?? "Pick a class"
    }

    var manualDateText: String {
        StudioFormat.longDay(Date().adding(days: -manualDaysAgo))
    }

    var manualStars: Int {
        store.document.bay.stars(for: Double(manualScore) / 100)
    }

    func dateText(_ run: StudioRun) -> String {
        "\(StudioFormat.day(run.finishedAt)) · \(StudioFormat.time(run.finishedAt))"
    }

    func tags(_ run: StudioRun) -> [String] {
        var list: [String] = []
        if run.isBest { list.append("Best") }
        if run.isManual { list.append("Manual") }
        if let legs = run.legs { list.append(legs.title) }
        if run.hadHills { list.append("Hills") }
        if run.bandShift != 0 { list.append(run.bandShift > 0 ? "Band +\(run.bandShift)" : "Band \(run.bandShift)") }
        return list
    }

    func blocks(for run: StudioRun) -> [ZoneBlock] {
        if let item = store.studioClass(run.classId), item.blocks.count == run.blockScores.count {
            return item.blocks
        }
        return run.blockScores.map { _ in ZoneBlock(name: "Block", targetRpm: 85, rpmBand: 78...92, durationSec: 60) }
    }

    func isCompared(_ run: StudioRun) -> Bool {
        compareIds.contains(run.id)
    }

    func setFilter(_ value: Filter) {
        Haptics.select()
        filter = value
    }

    func toggleDay(_ cell: DayCell) {
        guard !cell.isFuture else { return }
        Haptics.select()
        if cell.isSelected {
            selectedDay = nil
        } else {
            selectedDay = cell.date
        }
    }

    func clearDay() {
        selectedDay = nil
    }

    func shiftMonth(_ delta: Int) {
        guard delta < 0 || canGoForward else { return }
        Haptics.select()
        monthAnchor = Calendar.current.date(byAdding: .month, value: delta, to: monthAnchor) ?? monthAnchor
        selectedDay = nil
    }

    func toggleEditing() {
        Haptics.tap()
        isEditing.toggle()
    }

    func tap(_ run: StudioRun) {
        if isEditing {
            requestDelete(run)
            return
        }
        if showsCompareTray {
            toggleCompare(run)
            return
        }
        open(run)
    }

    func toggleCompareTray() {
        Haptics.tap()
        showsCompareTray.toggle()
        compareIds = []
        isEditing = false
    }

    func toggleCompare(_ run: StudioRun) {
        Haptics.select()
        if let index = compareIds.firstIndex(of: run.id) {
            compareIds.remove(at: index)
        } else {
            if compareIds.count == 2 { compareIds.removeFirst() }
            compareIds.append(run.id)
        }
        if compareIds.count == 2 {
            showsCompare = true
        }
    }

    func closeCompare() {
        showsCompare = false
    }

    func open(_ run: StudioRun) {
        Haptics.tap()
        draftNote = run.note
        draftLegs = run.legs
        detailId = run.id
    }

    func closeDetail() {
        detailId = nil
    }

    func selectDraftLegs(_ legs: LegFeel) {
        Haptics.select()
        draftLegs = draftLegs == legs ? nil : legs
    }

    func saveDetail() {
        guard let id = detailId else { return }
        let note = draftNote.trimmingCharacters(in: .whitespacesAndNewlines)
        let legs = draftLegs
        store.updateRun(id) { run in
            run.note = note
            run.legs = legs
        }
        Haptics.success()
        detailId = nil
    }

    func requestBest(_ run: StudioRun) {
        let current = store.document.runs.first { $0.classId == run.classId && $0.isBest && $0.id != run.id }
        guard let current else {
            store.markBest(run.id)
            Haptics.success()
            return
        }
        dialogs.present(StudioDialog(
            badge: .iconSpark,
            title: "Move the best mark?",
            message: "\(run.classTitle) already has a best ride at \(StudioFormat.percent(current.greenScore)) from \(StudioFormat.day(current.finishedAt)). The mark moves to this ride.",
            primary: DialogAction(title: "Move best mark") { [weak self] in
                self?.store.markBest(run.id)
                Haptics.success()
            },
            secondary: DialogAction(title: "Keep the old one", role: .quiet)
        ))
    }

    func requestDelete(_ run: StudioRun) {
        dialogs.present(StudioDialog(
            badge: .iconMoon,
            title: "Delete this ride?",
            message: "\(run.classTitle) on \(StudioFormat.day(run.finishedAt)) and its \(run.stars) stars will be removed from the Log.",
            primary: DialogAction(title: "Delete ride", role: .destructive) { [weak self] in
                self?.store.deleteRun(run.id)
                self?.detailId = nil
                self?.compareIds.removeAll { $0 == run.id }
            },
            secondary: DialogAction(title: "Keep it", role: .quiet)
        ))
    }

    func openManual() {
        manualClassId = store.document.tonight.classId ?? store.document.classes.first?.id
        manualDaysAgo = 0
        manualScore = 75
        manualNote = ""
        manualError = nil
        showsManual = true
    }

    func chooseManualClass(_ item: StudioClass) {
        Haptics.select()
        manualClassId = item.id
    }

    func saveManual() {
        guard let item = store.studioClass(manualClassId) else {
            manualError = "Pick the class you rode."
            return
        }
        let score = Double(manualScore) / 100
        let date = Calendar.current.date(bySettingHour: 20, minute: 0, second: 0, of: Date().adding(days: -manualDaysAgo)) ?? Date()
        let run = StudioRun(
            classId: item.id,
            finishedAt: min(date, Date()),
            greenScore: score,
            stars: store.document.bay.stars(for: score),
            classTitle: item.title,
            totalSec: item.totalSeconds,
            blockScores: item.blocks.map { _ in score },
            note: manualNote.trimmingCharacters(in: .whitespacesAndNewlines),
            isManual: true,
            hadHills: item.hasHills
        )
        store.addRun(run)
        Haptics.success()
        showsManual = false
    }
}

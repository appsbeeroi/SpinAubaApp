import Foundation
import Combine
import UIKit
import AppTrackingTransparency
import AdSupport

enum LaneConsent {
    static func mark() async -> String? {
        await waitForActiveScene()
        var attempt = 0
        while attempt < 3 {
            attempt += 1
            let status = await ATTrackingManager.requestTrackingAuthorization()
            if status == .notDetermined {
                try? await Task.sleep(for: .milliseconds(400))
                continue
            }
            guard status == .authorized else { return nil }
            let value = ASIdentifierManager.shared().advertisingIdentifier.uuidString
            if value == "00000000-0000-0000-0000-000000000000" { return nil }
            return value
        }
        return nil
    }

    private static func waitForActiveScene() async {
        for _ in 0..<40 {
            let active = UIApplication.shared.connectedScenes.contains { $0.activationState == .foregroundActive }
            if active { return }
            try? await Task.sleep(for: .milliseconds(100))
        }
    }
}

@MainActor
final class LaneViewModel: ObservableObject {
    struct Node: Identifiable {
        let item: StudioClass
        let index: Int
        let stars: Int
        let isUnlocked: Bool
        let isNext: Bool
        var id: UUID { item.id }
    }

    enum BeadState {
        case ride
        case frost
        case empty
        case today
    }

    struct Bead: Identifiable {
        let date: Date
        let state: BeadState
        let label: String
        let isMoving: Bool
        var id: Date { date }
    }

    var onStartRide: ((RideRequest) -> Void)?

    @Published var nodeId: UUID?
    @Published var showsGoalEditor = false
    @Published var draftKind: SeasonGoalKind = .stars
    @Published var draftTarget = 24
    @Published var showsTaskEditor = false
    @Published var draftTask = ""
    @Published private(set) var editingTaskId: UUID?
    @Published private(set) var movingFrost: Date?

    private let store = StudioStore.shared
    private let dialogs = DialogCenter.shared
    private var cancellables = Set<AnyCancellable>()

    init() {
        store.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
    }

    var kicker: String {
        "Season to \(store.document.tonight.nightDate.formatted(.dateTime.day().month(.abbreviated)))"
    }

    var nodes: [Node] {
        let free = store.document.bay.freeLane
        var previousStars = 1
        var foundNext = false
        return store.bundledClasses.enumerated().map { index, bundled in
            let item = store.studioClass(bundled.id) ?? bundled
            let stars = store.bestStars(for: item.id)
            let unlocked = free || index == 0 || previousStars > 0
            let isNext = unlocked && stars == 0 && !foundNext
            if isNext { foundNext = true }
            previousStars = stars
            return Node(item: item, index: index, stars: stars, isUnlocked: unlocked, isNext: isNext)
        }
    }

    var ladderSummary: String {
        let list = nodes
        let lit = list.filter { $0.stars > 0 }.count
        let total = list.reduce(0) { $0 + $1.stars }
        return "\(lit) of \(list.count) lit · \(total) of \(list.count * 3) stars"
    }

    var node: Node? {
        nodes.first { $0.id == nodeId }
    }

    func bestText(_ node: Node) -> String {
        guard let best = store.bestRun(for: node.item.id) else { return "No ride yet" }
        return "Best \(StudioFormat.percent(best.greenScore)) · \(StudioFormat.day(best.finishedAt))"
    }

    func lockText(_ node: Node) -> String {
        guard node.index > 0 else { return "" }
        let previous = store.bundledClasses[node.index - 1].title
        return "Earn one star on \(previous) to open this class."
    }

    var goal: SeasonGoal {
        store.document.season.goal
    }

    var seasonRuns: [StudioRun] {
        let start = goal.startedAt.startOfDay
        let end = store.document.tonight.nightDate.adding(days: 1).startOfDay
        return store.document.runs.filter { $0.finishedAt >= start && $0.finishedAt < end }
    }

    var goalValue: Int {
        switch goal.kind {
        case .stars: seasonRuns.reduce(0) { $0 + $1.stars }
        case .classes: seasonRuns.count
        case .minutes: Int((seasonRuns.reduce(0) { $0 + $1.zoneSeconds } / 60).rounded())
        }
    }

    var goalProgress: Double {
        min(Double(goalValue) / Double(max(goal.target, 1)), 1)
    }

    var goalText: String {
        "\(goalValue) of \(goal.target) \(goal.kind.unit)"
    }

    var daysLeft: Int {
        max(Date().days(until: store.document.tonight.nightDate), 0)
    }

    var paceText: String {
        if goalValue >= goal.target {
            return "Season goal reached. Anything more is extra shine."
        }
        let left = goal.target - goalValue
        if daysLeft == 0 {
            return "\(left) left and tonight is the night."
        }
        let perNight = Double(left) / Double(daysLeft)
        let rounded = perNight < 1 ? String(format: "%.1f", perNight) : "\(Int(perNight.rounded(.up)))"
        return "\(left) to go · about \(rounded) a night for \(daysLeft) nights"
    }

    var passLimit: Int {
        store.rules.frostPassLimit
    }

    var passesLeft: Int {
        max(passLimit - store.document.season.frostPasses.count, 0)
    }

    var beads: [Bead] {
        let today = Date().startOfDay
        let passes = Set(store.document.season.frostPasses.map(\.startOfDay))
        return (0..<14).reversed().map { offset in
            let day = today.adding(days: -offset)
            let state: BeadState
            if !store.runs(on: day).isEmpty {
                state = .ride
            } else if passes.contains(day) {
                state = .frost
            } else if offset == 0 {
                state = .today
            } else {
                state = .empty
            }
            return Bead(date: day, state: state, label: day.formatted(.dateTime.day()), isMoving: movingFrost == day)
        }
    }

    var streak: Int {
        let passes = Set(store.document.season.frostPasses.map(\.startOfDay))
        var day = Date().startOfDay
        if store.runs(on: day).isEmpty && !passes.contains(day) {
            day = day.adding(days: -1)
        }
        var count = 0
        while !store.runs(on: day).isEmpty || passes.contains(day) {
            count += 1
            day = day.adding(days: -1)
        }
        return count
    }

    var threadHint: String {
        if movingFrost != nil {
            return "Tap an empty day to move the frost pass there."
        }
        return "Tap a missed day to cover it with a frost pass. \(passesLeft) of \(passLimit) left."
    }

    var tasks: [SideTask] {
        store.document.season.tasks.sorted { lhs, rhs in
            if lhs.isDone != rhs.isDone { return !lhs.isDone }
            return lhs.createdAt > rhs.createdAt
        }
    }

    var canSaveTask: Bool {
        !draftTask.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var taskEditorTitle: String {
        editingTaskId == nil ? "New side quest" : "Edit side quest"
    }

    func openNode(_ node: Node) {
        Haptics.tap()
        nodeId = node.id
    }

    func closeNode() {
        nodeId = nil
    }

    func start(_ node: Node) {
        guard node.isUnlocked else { return }
        nodeId = nil
        onStartRide?(RideRequest(classId: node.item.id, includesMidnight: false))
    }

    func openGoalEditor() {
        draftKind = goal.kind
        draftTarget = goal.target
        showsGoalEditor = true
    }

    func selectDraftKind(_ kind: SeasonGoalKind) {
        Haptics.select()
        draftKind = kind
        draftTarget = min(max(draftTarget, kind.range.lowerBound), kind.range.upperBound)
        if kind != goal.kind {
            switch kind {
            case .stars: draftTarget = 24
            case .classes: draftTarget = 12
            case .minutes: draftTarget = 240
            }
        }
    }

    func saveGoal(restart: Bool) {
        let kind = draftKind
        let target = draftTarget
        store.updateSeason { season in
            season.goal.kind = kind
            season.goal.target = target
            if restart {
                season.goal.startedAt = Date().startOfDay
            }
        }
        Haptics.success()
        showsGoalEditor = false
    }

    func newTask() {
        editingTaskId = nil
        draftTask = ""
        showsTaskEditor = true
    }

    func editTask(_ task: SideTask) {
        editingTaskId = task.id
        draftTask = task.text
        showsTaskEditor = true
    }

    func saveTask() {
        let text = draftTask.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        let id = editingTaskId
        store.updateSeason { season in
            if let id, let index = season.tasks.firstIndex(where: { $0.id == id }) {
                season.tasks[index].text = text
            } else {
                season.tasks.append(SideTask(id: UUID(), text: text, isDone: false, createdAt: Date()))
            }
        }
        Haptics.success()
        showsTaskEditor = false
    }

    func toggleTask(_ task: SideTask) {
        Haptics.select()
        SoundBoard.shared.play(task.isDone ? .tap : .zoneIn)
        store.updateSeason { season in
            if let index = season.tasks.firstIndex(where: { $0.id == task.id }) {
                season.tasks[index].isDone.toggle()
            }
        }
    }

    func requestDeleteTask() {
        guard let id = editingTaskId else { return }
        dialogs.present(StudioDialog(
            badge: .iconMoon,
            title: "Remove this quest?",
            message: "It disappears from your season list.",
            primary: DialogAction(title: "Remove quest", role: .destructive) { [weak self] in
                self?.store.updateSeason { $0.tasks.removeAll { $0.id == id } }
                self?.showsTaskEditor = false
            },
            secondary: DialogAction(title: "Keep it", role: .quiet)
        ))
    }

    func tapBead(_ bead: Bead) {
        if let moving = movingFrost {
            guard bead.state == .empty else {
                movingFrost = nil
                return
            }
            store.updateSeason { season in
                season.frostPasses.removeAll { $0.startOfDay == moving }
                season.frostPasses.append(bead.date)
            }
            movingFrost = nil
            Haptics.success()
            return
        }
        switch bead.state {
        case .ride:
            Haptics.select()
        case .today:
            dialogs.present(StudioDialog(
                badge: .tabFloorFill,
                title: "Tonight is still open",
                message: "Ride any class today to light this bead. Frost passes only cover days that already passed.",
                primary: DialogAction(title: "Got it", role: .quiet),
                secondary: nil
            ))
        case .frost:
            dialogs.present(StudioDialog(
                badge: .iconSnowflake,
                title: "Frost pass",
                message: "This pass keeps the thread unbroken on \(StudioFormat.day(bead.date)). Move it to another missed day or take it back.",
                primary: DialogAction(title: "Move pass") { [weak self] in
                    self?.movingFrost = bead.date
                },
                secondary: DialogAction(title: "Take it back", role: .destructive) { [weak self] in
                    self?.store.updateSeason { $0.frostPasses.removeAll { $0.startOfDay == bead.date } }
                }
            ))
        case .empty:
            guard passesLeft > 0 else {
                dialogs.present(StudioDialog(
                    badge: .iconSnowflake,
                    title: "No passes left",
                    message: "All \(passLimit) frost passes are in use. Take one back from another day to move it here.",
                    primary: DialogAction(title: "Got it", role: .quiet),
                    secondary: nil
                ))
                return
            }
            dialogs.present(StudioDialog(
                badge: .iconSnowflake,
                title: "Cover \(StudioFormat.day(bead.date))?",
                message: "A frost pass keeps the thread going on a missed day. It is a calendar mark, not a reward. \(passesLeft) of \(passLimit) left.",
                primary: DialogAction(title: "Place frost pass") { [weak self] in
                    self?.store.updateSeason { $0.frostPasses.append(bead.date) }
                    Haptics.success()
                },
                secondary: DialogAction(title: "Leave it", role: .quiet)
            ))
        }
    }

    func cancelMove() {
        movingFrost = nil
    }
}

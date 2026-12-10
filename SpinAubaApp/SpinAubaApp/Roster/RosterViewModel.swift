import Foundation
import Combine

@MainActor
final class RosterViewModel: ObservableObject {
    enum Filter: String, CaseIterable, Identifiable {
        case all
        case favorites
        case mine

        var id: String { rawValue }

        var title: String {
            switch self {
            case .all: "All"
            case .favorites: "Favorites"
            case .mine: "Mine"
            }
        }
    }

    struct Reel: Identifiable {
        let line: ClassLine
        let classes: [StudioClass]
        var id: ClassLine { line }
    }

    var onStartRide: ((RideRequest) -> Void)?

    @Published var filter: Filter = .all
    @Published var detailId: UUID?
    @Published var editor: ClassEditorViewModel?
    @Published var showsArchive = false

    private let store = StudioStore.shared
    private let dialogs = DialogCenter.shared
    private var cancellables = Set<AnyCancellable>()

    init() {
        store.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
    }

    var reels: [Reel] {
        ClassLine.allCases.compactMap { line in
            let items = store.activeClasses
                .filter { $0.line == line }
                .filter(matchesFilter)
                .sorted { lhs, rhs in
                    if lhs.isFavorite != rhs.isFavorite { return lhs.isFavorite }
                    return false
                }
            return items.isEmpty ? nil : Reel(line: line, classes: items)
        }
    }

    var archived: [StudioClass] {
        store.document.classes.filter(\.isArchived)
    }

    var summary: String {
        let all = store.activeClasses
        let own = all.filter { !$0.isBundled }.count
        return "\(all.count) classes · \(own) of your own"
    }

    var emptyText: String {
        switch filter {
        case .all: "No classes yet."
        case .favorites: "Mark a class with the star notch to keep it here."
        case .mine: "Copy a studio class or build one from scratch."
        }
    }

    var detail: StudioClass? {
        store.studioClass(detailId)
    }

    func meta(for item: StudioClass) -> String {
        var parts = ["\(item.blocks.count) blocks", StudioFormat.minutes(item.totalSeconds)]
        if item.hillCount > 0 {
            parts.append(item.hillCount == 1 ? "1 hill" : "\(item.hillCount) hills")
        }
        return parts.joined(separator: " · ")
    }

    func stars(for item: StudioClass) -> Int {
        store.bestStars(for: item.id)
    }

    func runCount(for item: StudioClass) -> Int {
        store.document.runs.filter { $0.classId == item.id }.count
    }

    func bestText(for item: StudioClass) -> String {
        guard let best = store.bestRun(for: item.id) else { return "Not ridden yet" }
        return "Best \(StudioFormat.percent(best.greenScore)) on \(StudioFormat.day(best.finishedAt))"
    }

    func isTonight(_ item: StudioClass) -> Bool {
        store.document.tonight.classId == item.id
    }

    func setFilter(_ value: Filter) {
        Haptics.select()
        filter = value
    }

    func open(_ item: StudioClass) {
        Haptics.tap()
        detailId = item.id
    }

    func closeDetail() {
        detailId = nil
    }

    func setTonight(_ item: StudioClass) {
        store.updateTonight { $0.classId = item.id }
        Haptics.success()
    }

    func ride(_ item: StudioClass) {
        detailId = nil
        onStartRide?(RideRequest(classId: item.id, includesMidnight: false))
    }

    func toggleFavorite(_ item: StudioClass) {
        Haptics.select()
        store.updateClass(item.id) { $0.isFavorite.toggle() }
    }

    func duplicate(_ item: StudioClass) {
        let copy = store.duplicateClass(item)
        Haptics.success()
        detailId = copy.id
    }

    func toggleArchive(_ item: StudioClass) {
        Haptics.tap()
        store.updateClass(item.id) { $0.isArchived.toggle() }
        if !item.isArchived {
            detailId = nil
        }
    }

    func toggleArchiveList() {
        Haptics.select()
        showsArchive.toggle()
    }

    func requestDelete(_ item: StudioClass) {
        dialogs.present(StudioDialog(
            badge: .iconLock,
            title: "Delete \(item.title)?",
            message: "The class is removed from the Roster. Rides already in the Log keep their results.",
            primary: DialogAction(title: "Delete class", role: .destructive) { [weak self] in
                self?.detailId = nil
                self?.store.deleteClass(item.id)
            },
            secondary: DialogAction(title: "Keep it", role: .quiet)
        ))
    }

    func newClass() {
        editor = ClassEditorViewModel(existing: nil) { [weak self] saved in
            self?.editor = nil
            if let saved {
                self?.reopenDetail(saved.id)
            }
        }
    }

    func edit(_ item: StudioClass) {
        guard !item.isBundled else { return }
        detailId = nil
        let next = ClassEditorViewModel(existing: item) { [weak self] saved in
            self?.editor = nil
            if let saved {
                self?.reopenDetail(saved.id)
            }
        }
        Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(450))
            self?.editor = next
        }
    }

    private func reopenDetail(_ id: UUID) {
        Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(450))
            self?.detailId = id
        }
    }

    private func matchesFilter(_ item: StudioClass) -> Bool {
        switch filter {
        case .all: true
        case .favorites: item.isFavorite
        case .mine: !item.isBundled
        }
    }
}

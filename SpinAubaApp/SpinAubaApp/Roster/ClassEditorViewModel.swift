import Foundation
import Combine

@MainActor
final class ClassEditorViewModel: ObservableObject, Identifiable {
    let id = UUID()

    @Published var title: String
    @Published var line: ClassLine
    @Published var note: String
    @Published private(set) var blocks: [ZoneBlock]
    @Published private(set) var error: String?
    @Published var editingIndex: Int?
    @Published var draftName = ""
    @Published var draftTarget = 85
    @Published var draftLow = 78
    @Published var draftHigh = 92
    @Published var draftDuration = 60
    @Published var draftHill = false
    @Published private(set) var draftError: String?

    let isNew: Bool
    private let classId: UUID
    private let store = StudioStore.shared
    private let dialogs = DialogCenter.shared
    private let onDone: (StudioClass?) -> Void

    init(existing: StudioClass?, onDone: @escaping (StudioClass?) -> Void) {
        isNew = existing == nil
        classId = existing?.id ?? UUID()
        title = existing?.title ?? ""
        line = existing?.line ?? .main
        note = existing?.note ?? ""
        blocks = existing?.blocks ?? [
            ZoneBlock(name: "Spin up", targetRpm: 80, rpmBand: 72...88, durationSec: 60),
            ZoneBlock(name: "Cruise", targetRpm: 88, rpmBand: 80...96, durationSec: 90),
            ZoneBlock(name: "Spin out", targetRpm: 74, rpmBand: 66...82, durationSec: 60)
        ]
        self.onDone = onDone
    }

    var heading: String {
        isNew ? "New class" : "Edit class"
    }

    var totalText: String {
        let seconds = blocks.reduce(0) { $0 + $1.durationSec }
        return "\(blocks.count) blocks · \(StudioFormat.clock(seconds))"
    }

    var editingTitle: String {
        guard let index = editingIndex else { return "Block" }
        return index < blocks.count ? "Block \(index + 1)" : "New block"
    }

    var isEditingExisting: Bool {
        guard let index = editingIndex else { return false }
        return index < blocks.count
    }

    var showsBlockEditor: Bool {
        get { editingIndex != nil }
        set { if !newValue { editingIndex = nil } }
    }

    func blockLine(_ block: ZoneBlock) -> String {
        "\(block.targetRpm) RPM · \(block.rpmBand.lowerBound)–\(block.rpmBand.upperBound) · \(StudioFormat.clock(block.durationSec))"
    }

    func setLine(_ value: ClassLine) {
        Haptics.select()
        line = value
    }

    func addBlock() {
        let last = blocks.last
        draftName = "Block \(blocks.count + 1)"
        draftTarget = last?.targetRpm ?? 85
        draftLow = last?.rpmBand.lowerBound ?? 78
        draftHigh = last?.rpmBand.upperBound ?? 92
        draftDuration = 60
        draftHill = false
        draftError = nil
        editingIndex = blocks.count
    }

    func editBlock(_ index: Int) {
        guard blocks.indices.contains(index) else { return }
        let block = blocks[index]
        draftName = block.name
        draftTarget = block.targetRpm
        draftLow = block.rpmBand.lowerBound
        draftHigh = block.rpmBand.upperBound
        draftDuration = block.durationSec
        draftHill = block.isHill
        draftError = nil
        editingIndex = index
    }

    func saveBlock() {
        guard let index = editingIndex else { return }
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
        let id = index < blocks.count ? blocks[index].id : UUID()
        let block = ZoneBlock(id: id, name: name, targetRpm: draftTarget, rpmBand: draftLow...draftHigh, durationSec: draftDuration, isHill: draftHill)
        if index < blocks.count {
            blocks[index] = block
        } else {
            blocks.append(block)
        }
        Haptics.success()
        editingIndex = nil
    }

    func move(_ index: Int, by delta: Int) {
        let target = index + delta
        guard blocks.indices.contains(index), blocks.indices.contains(target) else { return }
        Haptics.select()
        blocks.swapAt(index, target)
    }

    func removeBlock(_ index: Int) {
        guard blocks.indices.contains(index) else { return }
        guard blocks.count > 1 else {
            error = "A class needs at least one block."
            return
        }
        Haptics.tap()
        blocks.remove(at: index)
        if editingIndex != nil {
            editingIndex = nil
        }
    }

    func twinHill(_ index: Int) {
        guard blocks.indices.contains(index) else { return }
        var first = blocks[index]
        first.isHill = true
        blocks[index] = first
        var twin = first
        twin.id = UUID()
        twin.name = first.name.hasSuffix(" two") ? first.name : first.name + " two"
        twin.targetRpm = max(first.targetRpm - 4, 40)
        twin.rpmBand = max(first.rpmBand.lowerBound - 4, 30)...max(first.rpmBand.upperBound - 4, 40)
        blocks.insert(twin, at: index + 1)
        Haptics.success()
        editingIndex = nil
    }

    func save() {
        let name = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            error = "Give the class a title."
            return
        }
        guard !blocks.isEmpty else {
            error = "A class needs at least one block."
            return
        }
        let existing = store.studioClass(classId)
        let item = StudioClass(
            id: classId,
            title: name,
            blocks: blocks,
            isBundled: false,
            line: line,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines),
            isFavorite: existing?.isFavorite ?? false,
            isArchived: existing?.isArchived ?? false
        )
        store.upsertClass(item)
        Haptics.success()
        onDone(item)
    }

    func cancel() {
        dialogs.present(StudioDialog(
            badge: .iconMoon,
            title: "Leave without saving?",
            message: "Changes to this class will be lost.",
            primary: DialogAction(title: "Discard changes", role: .destructive) { [weak self] in
                self?.onDone(nil)
            },
            secondary: DialogAction(title: "Keep editing", role: .quiet)
        ))
    }
}

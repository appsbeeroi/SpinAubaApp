import SwiftUI
import Combine

@MainActor
final class RideViewModel: ObservableObject {
    enum Phase: Equatable {
        case countdown(Int)
        case riding
        case paused
        case finished
    }

    enum Zone: Equatable {
        case low
        case inBand
        case high
    }

    @Published private(set) var phase: Phase = .countdown(3)
    @Published private(set) var rpm: Double = 0
    @Published private(set) var zone: Zone = .low
    @Published private(set) var blockIndex = 0
    @Published private(set) var elapsedInBlock: Double = 0
    @Published private(set) var blockCredit: [Double]
    @Published private(set) var blockElapsed: [Double]
    @Published private(set) var stopIndex = 0
    @Published private(set) var bandShift = 0
    @Published private(set) var bandShiftUsed = false
    @Published private(set) var wheelAngle: Double = 0
    @Published private(set) var pedalPulse = 0
    @Published var peekIndex: Int?
    @Published var finishNote = ""
    @Published var finishLegs: LegFeel?

    let studioClass: StudioClass
    let blocks: [ZoneBlock]
    let includesMidnight: Bool
    let stopNames: [String]
    let shiftOptions = [-5, 0, 5]

    private let store = StudioStore.shared
    private let dialogs = DialogCenter.shared
    private let decay: Double
    private let grace: Double
    private let onClose: () -> Void
    private var loop: Task<Void, Never>?
    private var lastTick = Date()
    private var outStreak = Double.infinity
    private var warnedOut = true

    init(request: RideRequest, onClose: @escaping () -> Void) {
        let store = StudioStore.shared
        let item = store.studioClass(request.classId) ?? store.document.classes.first ?? StudioClass(title: "Free Ride", blocks: [ZoneBlock(name: "Free", targetRpm: 85, rpmBand: 78...92, durationSec: 120)])
        var list = item.blocks
        let midnight = store.document.tonight.midnight
        let wantsMidnight = request.includesMidnight && midnight.map { Calendar.current.isDateInToday($0.day) } == true
        if wantsMidnight, let midnight {
            list.append(midnight.block)
        }
        if list.isEmpty {
            list = [ZoneBlock(name: "Free", targetRpm: 85, rpmBand: 78...92, durationSec: 120)]
        }
        studioClass = item
        blocks = list
        includesMidnight = wantsMidnight
        stopNames = store.document.bay.stopNames.isEmpty ? ["Flat"] : store.document.bay.stopNames
        decay = store.document.bay.mode.decayPerSecond
        grace = Double(store.document.bay.graceSeconds)
        self.onClose = onClose
        blockCredit = Array(repeating: 0, count: list.count)
        blockElapsed = Array(repeating: 0, count: list.count)

        if let snapshot = request.resume, snapshot.blockCredit.count == list.count {
            blockIndex = min(snapshot.blockIndex, list.count - 1)
            elapsedInBlock = snapshot.elapsedInBlock
            blockCredit = snapshot.blockCredit
            blockElapsed = snapshot.blockElapsed
            bandShift = snapshot.bandShift
            bandShiftUsed = snapshot.bandShiftUsed
            stopIndex = min(snapshot.stopIndex, stopNames.count - 1)
        }
    }

    var block: ZoneBlock {
        blocks[min(blockIndex, blocks.count - 1)]
    }

    var band: ClosedRange<Int> {
        block.shifted(by: bandShift)
    }

    var remainingInBlock: Int {
        max(Int(ceil(Double(block.durationSec) - elapsedInBlock)), 0)
    }

    var blockProgress: Double {
        min(elapsedInBlock / Double(max(block.durationSec, 1)), 1)
    }

    var rpmText: String {
        "\(Int(rpm.rounded()))"
    }

    var remainingText: String {
        StudioFormat.clock(remainingInBlock)
    }

    var blockTitle: String {
        if includesMidnight && blockIndex == blocks.count - 1 {
            return "Midnight · \(block.name)"
        }
        return block.name
    }

    var blockCounter: String {
        "Block \(blockIndex + 1) of \(blocks.count)"
    }

    var targetText: String {
        "Target \(block.targetRpm) · band \(band.lowerBound)–\(band.upperBound)"
    }

    var zoneTitle: String {
        switch zone {
        case .inBand: "In the green"
        case .low: rpm < 5 ? "Start pedalling" : "Push a little"
        case .high: "Ease off"
        }
    }

    var zoneColor: Color {
        switch zone {
        case .inBand: .zone
        case .low: .blueLift
        case .high: .hot
        }
    }

    var glowColor: Color {
        switch store.document.tonight.light {
        case .dim: .dusk
        case .frost: .blueLift
        case .spark: .azure
        }
    }

    var stopName: String {
        stopNames[min(stopIndex, stopNames.count - 1)]
    }

    var stopAngle: Double {
        guard stopNames.count > 1 else { return 0 }
        return -120 + 240 * Double(stopIndex) / Double(stopNames.count - 1)
    }

    var liveScore: Double {
        let spent = blockElapsed.reduce(0, +)
        guard spent > 0 else { return 0 }
        return min(blockCredit.reduce(0, +) / spent, 1)
    }

    var liveScoreText: String {
        StudioFormat.percent(liveScore)
    }

    var finalScore: Double {
        let total = Double(blocks.reduce(0) { $0 + $1.durationSec })
        guard total > 0 else { return 0 }
        return min(blockCredit.reduce(0, +) / total, 1)
    }

    var finalStars: Int {
        store.document.bay.stars(for: finalScore)
    }

    var blockScores: [Double] {
        blocks.enumerated().map { index, block in
            min(blockCredit[index] / Double(max(block.durationSec, 1)), 1)
        }
    }

    struct Fact: Identifiable {
        let title: String
        let value: String
        var id: String { title }
    }

    var finishSummary: [Fact] {
        let total = blocks.reduce(0) { $0 + $1.durationSec }
        let zoneSeconds = Int(blockCredit.reduce(0, +))
        return [
            Fact(title: "Ride time", value: StudioFormat.minutes(total)),
            Fact(title: "In the band", value: StudioFormat.minutes(zoneSeconds)),
            Fact(title: "Band shift", value: bandShift == 0 ? "None" : (bandShift > 0 ? "+\(bandShift)" : "\(bandShift)"))
        ]
    }

    var finishHeadline: String {
        switch finalStars {
        case 3: "Midnight bright"
        case 2: "Solid glow"
        case 1: "First spark"
        default: "Cold night"
        }
    }

    func scalePosition(for value: Double) -> Double {
        let low = Double(band.lowerBound - 30)
        let high = Double(band.upperBound + 30)
        return min(max((value - low) / (high - low), 0), 1)
    }

    var bandSpan: (low: Double, high: Double) {
        (scalePosition(for: Double(band.lowerBound)), scalePosition(for: Double(band.upperBound)))
    }

    var peekBlock: ZoneBlock? {
        peekIndex.map { blocks[$0] }
    }

    func start() {
        guard loop == nil else { return }
        loop = Task { [weak self] in
            await self?.runCountdown()
            guard let self else { return }
            self.lastTick = Date()
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(50))
                self.tick()
            }
        }
    }

    func stop() {
        loop?.cancel()
        loop = nil
    }

    func pedal() {
        guard phase == .riding || phase == .paused || isCountingDown else { return }
        let factor = 1 + 0.16 * Double(stopIndex)
        rpm = min(rpm + 8 / factor, 140)
        pedalPulse += 1
        Haptics.pedal()
        SoundBoard.shared.play(.pedal)
    }

    func dialMoved(angle: Double) {
        guard stopNames.count > 1 else { return }
        let clamped = min(max(angle, -120), 120)
        let index = Int(((clamped + 120) / 240 * Double(stopNames.count - 1)).rounded())
        if index != stopIndex {
            Haptics.select()
            stopIndex = index
        }
    }

    func stepStop(_ delta: Int) {
        let next = min(max(stopIndex + delta, 0), stopNames.count - 1)
        guard next != stopIndex else { return }
        Haptics.select()
        stopIndex = next
    }

    func togglePause() {
        switch phase {
        case .riding:
            phase = .paused
            Haptics.tap()
        case .paused:
            phase = .riding
            lastTick = Date()
            Haptics.tap()
        default:
            break
        }
    }

    func peek(_ index: Int) {
        guard index > blockIndex else { return }
        Haptics.select()
        peekIndex = index
    }

    func closePeek() {
        peekIndex = nil
    }

    func requestShift(_ delta: Int) {
        guard !bandShiftUsed, phase != .finished else { return }
        let label = delta > 0 ? "+\(delta)" : "\(delta)"
        dialogs.present(StudioDialog(
            badge: .iconSpark,
            title: delta == 0 ? "Keep the band?" : "Shift by \(label)?",
            message: delta == 0 ? "You can adjust the band once per ride. Locking it at zero means this ride keeps the original band." : "The green band moves by \(label) RPM for the rest of this ride. You can do this once per ride and it stays in the record.",
            primary: DialogAction(title: delta == 0 ? "Lock as is" : "Shift the band") { [weak self] in
                self?.applyShift(delta)
            }
        ))
    }

    func requestSkip() {
        guard phase != .finished else { return }
        dialogs.present(StudioDialog(
            badge: .iconMoon,
            title: "Skip this block?",
            message: "The seconds left in \(block.name) count as time outside the band.",
            primary: DialogAction(title: "Skip block", role: .destructive) { [weak self] in
                self?.skipBlock()
            },
            secondary: DialogAction(title: "Keep riding", role: .quiet)
        ))
    }

    func requestLeave() {
        guard phase != .finished else {
            requestDiscardFinish()
            return
        }
        let wasRiding = phase == .riding
        if wasRiding {
            phase = .paused
        }
        dialogs.present(StudioDialog(
            badge: .iconMoon,
            title: "Leave the ride?",
            message: "Keep it on the Floor and pick it up later, or let it go. Tap outside to keep riding.",
            primary: DialogAction(title: "Save for later") { [weak self] in
                self?.saveForLater()
            },
            secondary: DialogAction(title: "Discard ride", role: .destructive) { [weak self] in
                self?.discard()
            }
        ))
    }

    func requestDiscardFinish() {
        dialogs.present(StudioDialog(
            badge: .iconMoon,
            title: "Drop this result?",
            message: "This ride will not be written to the Log and its stars will not count.",
            primary: DialogAction(title: "Drop result", role: .destructive) { [weak self] in
                self?.discard()
            },
            secondary: DialogAction(title: "Go back", role: .quiet)
        ))
    }

    func selectLegs(_ legs: LegFeel) {
        Haptics.select()
        finishLegs = finishLegs == legs ? nil : legs
    }

    func saveRun() {
        let run = StudioRun(
            classId: studioClass.id,
            finishedAt: Date(),
            greenScore: finalScore,
            stars: finalStars,
            classTitle: studioClass.title,
            totalSec: blocks.reduce(0) { $0 + $1.durationSec },
            blockScores: blockScores,
            note: finishNote.trimmingCharacters(in: .whitespacesAndNewlines),
            legs: finishLegs,
            bandShift: bandShift,
            isManual: false,
            isBest: false,
            hadHills: blocks.contains { $0.isHill }
        )
        store.addRun(run)
        store.setOpenRide(nil)
        Haptics.success()
        close()
    }

    func handleBackground() {
        if phase == .riding {
            phase = .paused
        }
        if phase != .finished {
            store.setOpenRide(snapshot())
        }
    }

    private var isCountingDown: Bool {
        if case .countdown = phase { return true }
        return false
    }

    private func runCountdown() async {
        for value in stride(from: 3, through: 1, by: -1) {
            phase = .countdown(value)
            SoundBoard.shared.play(.count)
            try? await Task.sleep(for: .milliseconds(800))
            if Task.isCancelled { return }
        }
        SoundBoard.shared.play(.go)
        phase = .riding
    }

    private func tick() {
        let now = Date()
        let dt = min(now.timeIntervalSince(lastTick), 0.25)
        lastTick = now
        rpm = max(rpm * exp(-decay * dt), 0)
        if rpm < 0.5 { rpm = 0 }
        wheelAngle = (wheelAngle + rpm * 6 * dt).truncatingRemainder(dividingBy: 360)
        guard phase == .riding else { return }
        advance(dt)
    }

    private func advance(_ dt: Double) {
        let value = Int(rpm.rounded())
        let newZone: Zone = band.contains(value) ? .inBand : (value > band.upperBound ? .high : .low)
        if newZone == .inBand {
            if zone != .inBand {
                SoundBoard.shared.play(.zoneIn)
            }
            outStreak = 0
            warnedOut = false
            blockCredit[blockIndex] += dt
        } else {
            outStreak += dt
            if outStreak <= grace {
                blockCredit[blockIndex] += dt
            } else if !warnedOut {
                warnedOut = true
                SoundBoard.shared.play(.zoneOut)
            }
        }
        zone = newZone
        elapsedInBlock += dt
        blockElapsed[blockIndex] += dt
        if elapsedInBlock >= Double(block.durationSec) {
            blockCredit[blockIndex] = min(blockCredit[blockIndex], Double(block.durationSec))
            nextBlock()
        }
    }

    private func nextBlock() {
        if blockIndex >= blocks.count - 1 {
            finish()
            return
        }
        blockIndex += 1
        elapsedInBlock = 0
        if zone == .inBand {
            outStreak = 0
            warnedOut = false
        }
        SoundBoard.shared.play(.block)
        Haptics.tap()
    }

    private func skipBlock() {
        let left = max(Double(block.durationSec) - elapsedInBlock, 0)
        blockElapsed[blockIndex] += left
        nextBlock()
    }

    private func applyShift(_ delta: Int) {
        bandShift = delta
        bandShiftUsed = true
        Haptics.success()
    }

    private func finish() {
        phase = .finished
        elapsedInBlock = Double(block.durationSec)
        store.setOpenRide(nil)
        SoundBoard.shared.play(.finish)
        Haptics.success()
    }

    private func saveForLater() {
        store.setOpenRide(snapshot())
        close()
    }

    private func discard() {
        store.setOpenRide(nil)
        close()
    }

    private func close() {
        stop()
        onClose()
    }

    private func snapshot() -> RideSnapshot {
        RideSnapshot(
            classId: studioClass.id,
            includesMidnight: includesMidnight,
            blockIndex: blockIndex,
            elapsedInBlock: elapsedInBlock,
            blockCredit: blockCredit,
            blockElapsed: blockElapsed,
            bandShift: bandShift,
            bandShiftUsed: bandShiftUsed,
            stopIndex: stopIndex,
            savedAt: Date()
        )
    }
}

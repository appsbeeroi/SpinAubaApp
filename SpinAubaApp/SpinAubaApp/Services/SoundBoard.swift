import Foundation
import AudioToolbox

enum SoundEffect: String, CaseIterable {
    case pedal
    case zoneIn
    case zoneOut
    case block
    case finish
    case tap
    case dialog
    case count
    case go

    var fileName: String {
        switch self {
        case .pedal: "pedal"
        case .zoneIn: "zone_in"
        case .zoneOut: "zone_out"
        case .block: "block"
        case .finish: "finish"
        case .tap: "tap"
        case .dialog: "dialog"
        case .count: "count"
        case .go: "go"
        }
    }

    var cue: SoundCue {
        switch self {
        case .pedal: .pedal
        case .zoneIn: .zoneIn
        case .zoneOut: .zoneOut
        case .block, .count, .go: .block
        case .finish: .finish
        case .tap, .dialog: .interface
        }
    }
}

@MainActor
final class SoundBoard {
    static let shared = SoundBoard()

    private var ids: [String: SystemSoundID] = [:]

    private init() {
        for effect in SoundEffect.allCases {
            load(effect.fileName)
        }
    }

    func play(_ effect: SoundEffect) {
        guard !StudioStore.shared.document.bay.mutedCues.contains(effect.cue) else { return }
        playFile(effect.fileName)
    }

    func preview(_ cue: SoundCue) {
        playFile(cue.fileName)
    }

    private func playFile(_ name: String) {
        guard let id = ids[name] else { return }
        AudioServicesPlaySystemSound(id)
    }

    private func load(_ name: String) {
        guard let url = Bundle.main.url(forResource: name, withExtension: "wav") else { return }
        var id: SystemSoundID = 0
        if AudioServicesCreateSystemSoundID(url as CFURL, &id) == noErr {
            ids[name] = id
        }
    }
}

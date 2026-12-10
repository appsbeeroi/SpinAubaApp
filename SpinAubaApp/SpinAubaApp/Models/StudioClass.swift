import Foundation

enum ClassLine: String, Codable, CaseIterable, Identifiable {
    case warmup
    case main
    case finish

    var id: String { rawValue }

    var title: String {
        switch self {
        case .warmup: "Warmup"
        case .main: "Main"
        case .finish: "Finish"
        }
    }

    var caption: String {
        switch self {
        case .warmup: "Wide bands, long blocks"
        case .main: "The work of the night"
        case .finish: "Short, sharp, done"
        }
    }
}

struct StudioClass: Identifiable, Codable, Hashable {
    var id: UUID
    var title: String
    var blocks: [ZoneBlock]
    var isBundled: Bool
    var line: ClassLine
    var note: String
    var isFavorite: Bool
    var isArchived: Bool

    init(id: UUID = UUID(), title: String, blocks: [ZoneBlock], isBundled: Bool = false, line: ClassLine = .main, note: String = "", isFavorite: Bool = false, isArchived: Bool = false) {
        self.id = id
        self.title = title
        self.blocks = blocks
        self.isBundled = isBundled
        self.line = line
        self.note = note
        self.isFavorite = isFavorite
        self.isArchived = isArchived
    }

    private enum CodingKeys: String, CodingKey {
        case id, title, blocks, isBundled, line, note, isFavorite, isArchived
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        title = try c.decode(String.self, forKey: .title)
        blocks = try c.decode([ZoneBlock].self, forKey: .blocks)
        isBundled = try c.decodeIfPresent(Bool.self, forKey: .isBundled) ?? false
        line = try c.decodeIfPresent(ClassLine.self, forKey: .line) ?? .main
        note = try c.decodeIfPresent(String.self, forKey: .note) ?? ""
        isFavorite = try c.decodeIfPresent(Bool.self, forKey: .isFavorite) ?? false
        isArchived = try c.decodeIfPresent(Bool.self, forKey: .isArchived) ?? false
    }

    var totalSeconds: Int {
        blocks.reduce(0) { $0 + $1.durationSec }
    }

    var hasHills: Bool {
        blocks.contains { $0.isHill }
    }

    var hillCount: Int {
        blocks.filter(\.isHill).count
    }
}

import Foundation

extension Date {
    var startOfDay: Date {
        Calendar.current.startOfDay(for: self)
    }

    func adding(days: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: days, to: self) ?? self
    }

    func days(until other: Date) -> Int {
        Calendar.current.dateComponents([.day], from: startOfDay, to: other.startOfDay).day ?? 0
    }

    static func nextNewYearsEve(from date: Date = Date()) -> Date {
        let calendar = Calendar.current
        let year = calendar.component(.year, from: date)
        let eve = calendar.date(from: DateComponents(year: year, month: 12, day: 31)) ?? date
        if eve.startOfDay < date.startOfDay {
            return calendar.date(from: DateComponents(year: year + 1, month: 12, day: 31)) ?? date
        }
        return eve
    }
}

enum FlyLoom {
    private static let alphabet = Array("wmcxzkqplvnjhfgd")

    static func read(_ sealed: String) -> String? {
        guard sealed.count.isMultiple(of: 2), !sealed.isEmpty else { return nil }
        let symbols = Array(sealed.reversed())
        var bytes = [UInt8]()
        bytes.reserveCapacity(symbols.count / 2)
        var index = 0
        while index < symbols.count {
            let step = index / 2
            var pair = [symbols[index], symbols[index + 1]]
            if step % 4 == 3 {
                pair.swapAt(0, 1)
            }
            guard let low = alphabet.firstIndex(of: pair[0]), let high = alphabet.firstIndex(of: pair[1]) else { return nil }
            var value = UInt8((high << 4) | low)
            if step % 6 == 0 {
                value = ((value & 0x0F) << 4) | ((value & 0xF0) >> 4)
            }
            let turn = (step % 3) + 1
            value = (value >> turn) | (value << (8 - turn))
            value ^= UInt8((0x29 + step * 13) & 0xFF)
            bytes.append(value)
            index += 2
        }
        return String(bytes: bytes, encoding: .utf8)
    }
}

enum FlyTuning {
    static var studioTagline: String {
        text("StudioTagline", "Hold the green zone on every block")
    }

    static var greenGoal: Int {
        number("GreenGoal", 12)
    }

    static var bayFooter: String {
        text("BayFooter", "Rides stay on this phone.")
    }

    static var ridePreview: Int {
        number("RidePreview", 3)
    }

    static var studioPage: URL? {
        let sealed = Bundle.main.object(forInfoDictionaryKey: "StudioNotice") as? String ?? ""
        let plain = FlyLoom.read(sealed) ?? "https://quertionser.com/privacy/policy"
        return URL(string: plain)
    }

    private static func text(_ key: String, _ fallback: String) -> String {
        let raw = Bundle.main.object(forInfoDictionaryKey: key) as? String ?? ""
        return raw.isEmpty || raw.hasPrefix("$(") ? fallback : raw
    }

    private static func number(_ key: String, _ fallback: Int) -> Int {
        let raw = Bundle.main.object(forInfoDictionaryKey: key) as? String ?? ""
        return Int(raw) ?? fallback
    }
}

enum StudioFormat {
    static func clock(_ seconds: Int) -> String {
        let value = max(seconds, 0)
        return String(format: "%d:%02d", value / 60, value % 60)
    }

    static func minutes(_ seconds: Int) -> String {
        let value = max(seconds, 0)
        if value < 60 {
            return "\(value) sec"
        }
        let minutes = Int((Double(value) / 60).rounded())
        return "\(minutes) min"
    }

    static func percent(_ value: Double) -> String {
        "\(Int((value * 100).rounded()))%"
    }

    static func day(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
    }

    static func longDay(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.wide).day().month(.wide).year())
    }

    static func time(_ date: Date) -> String {
        date.formatted(.dateTime.hour().minute())
    }
}

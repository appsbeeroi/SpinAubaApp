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

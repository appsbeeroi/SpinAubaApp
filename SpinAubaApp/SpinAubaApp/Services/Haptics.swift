import UIKit

@MainActor
enum Haptics {
    private static let light = UIImpactFeedbackGenerator(style: .light)
    private static let soft = UIImpactFeedbackGenerator(style: .soft)
    private static let notice = UINotificationFeedbackGenerator()
    private static let selector = UISelectionFeedbackGenerator()

    static func pedal() {
        light.impactOccurred(intensity: 0.6)
    }

    static func tap() {
        soft.impactOccurred()
    }

    static func select() {
        selector.selectionChanged()
    }

    static func success() {
        notice.notificationOccurred(.success)
    }

    static func warning() {
        notice.notificationOccurred(.warning)
    }
}

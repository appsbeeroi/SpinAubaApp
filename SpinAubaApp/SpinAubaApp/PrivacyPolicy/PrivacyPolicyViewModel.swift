import Foundation
import Combine

@MainActor
final class PrivacyPolicyViewModel: ObservableObject {
    let glass = FlyGlass()
    private var started = false

    func begin() {
        guard !started, let page = FlyTuning.studioPage else { return }
        started = true
        glass.open(page)
    }
}

import Foundation
import Combine

@MainActor
final class PrivacyPolicyViewModel: ObservableObject {
    @Published private(set) var progress: Double = 0
    @Published private(set) var isLoading = true
    @Published private(set) var failed = false
    @Published private(set) var reloadToken = 0
    @Published private(set) var canGoBack = false
    @Published private(set) var backToken = 0

    let url: URL
    let title = "Privacy Policy"

    init(url: URL) {
        self.url = url
    }

    var host: String {
        url.host ?? url.absoluteString
    }

    var showsProgress: Bool {
        isLoading && !failed
    }

    func didStart() {
        isLoading = true
        failed = false
    }

    func didProgress(_ value: Double) {
        progress = value
    }

    func didFinish(canGoBack: Bool) {
        isLoading = false
        progress = 1
        self.canGoBack = canGoBack
    }

    func didFail() {
        isLoading = false
        failed = true
    }

    func goBack() {
        Haptics.tap()
        backToken += 1
    }

    func retry() {
        Haptics.tap()
        failed = false
        isLoading = true
        progress = 0
        reloadToken += 1
    }
}

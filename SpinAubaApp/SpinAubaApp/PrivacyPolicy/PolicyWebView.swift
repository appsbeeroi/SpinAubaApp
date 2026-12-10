import SwiftUI
import WebKit

struct PolicyWebView: UIViewRepresentable {
    let url: URL
    let reloadToken: Int
    let backToken: Int
    let viewModel: PrivacyPolicyViewModel

    func makeCoordinator() -> Coordinator {
        Coordinator(viewModel: viewModel)
    }

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView(frame: .zero, configuration: WKWebViewConfiguration())
        webView.navigationDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = UIColor(red: 7 / 255, green: 7 / 255, blue: 28 / 255, alpha: 1)
        webView.scrollView.backgroundColor = webView.backgroundColor
        webView.scrollView.showsVerticalScrollIndicator = false
        webView.scrollView.showsHorizontalScrollIndicator = false
        webView.allowsBackForwardNavigationGestures = true
        context.coordinator.observe(webView)
        context.coordinator.reloadToken = reloadToken
        context.coordinator.backToken = backToken
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        if context.coordinator.reloadToken != reloadToken {
            context.coordinator.reloadToken = reloadToken
            if webView.url == nil {
                webView.load(URLRequest(url: url))
            } else {
                webView.reload()
            }
        }
        if context.coordinator.backToken != backToken {
            context.coordinator.backToken = backToken
            if webView.canGoBack {
                webView.goBack()
            }
        }
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        let viewModel: PrivacyPolicyViewModel
        var reloadToken = 0
        var backToken = 0
        private var progressObservation: NSKeyValueObservation?

        init(viewModel: PrivacyPolicyViewModel) {
            self.viewModel = viewModel
        }

        func observe(_ webView: WKWebView) {
            let model = viewModel
            progressObservation = webView.observe(\.estimatedProgress, options: [.new]) { view, _ in
                let value = view.estimatedProgress
                Task { @MainActor in
                    model.didProgress(value)
                }
            }
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            viewModel.didStart()
        }

        func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse, decisionHandler: @escaping @MainActor @Sendable (WKNavigationResponsePolicy) -> Void) {
            if navigationResponse.isForMainFrame, let response = navigationResponse.response as? HTTPURLResponse, response.statusCode >= 400 {
                decisionHandler(.cancel)
                viewModel.didFail()
                return
            }
            decisionHandler(.allow)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            viewModel.didFinish(canGoBack: webView.canGoBack)
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            handle(error)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            handle(error)
        }

        private func handle(_ error: Error) {
            if (error as NSError).code == NSURLErrorCancelled { return }
            viewModel.didFail()
        }
    }
}

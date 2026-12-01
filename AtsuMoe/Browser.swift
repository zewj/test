import Observation
import UIKit
import WebKit

/// Owns the `WKWebView` and exposes its state to SwiftUI.
@Observable
final class Browser: NSObject {
    let webView: WKWebView

    private(set) var isLoading = false
    private(set) var progress = 0.0
    private(set) var canGoBack = false
    private(set) var canGoForward = false
    private(set) var loadError: Error?

    @ObservationIgnored private var observations: [NSKeyValueObservation] = []
    @ObservationIgnored private let refreshControl = UIRefreshControl()

    override init() {
        let configuration = WKWebViewConfiguration()
        // The default data store is persistent, so logins and cookies survive relaunches.
        configuration.websiteDataStore = .default()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.applicationNameForUserAgent = AppConfig.userAgentSuffix
        configuration.defaultWebpagePreferences.preferredContentMode = .mobile

        webView = WKWebView(frame: .zero, configuration: configuration)
        super.init()

        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        webView.allowsLinkPreview = true
        webView.isOpaque = false
        webView.backgroundColor = .systemBackground
        webView.scrollView.backgroundColor = .systemBackground
        #if DEBUG
        webView.isInspectable = true
        #endif

        refreshControl.addTarget(self, action: #selector(pullToRefresh), for: .valueChanged)
        webView.scrollView.refreshControl = refreshControl

        observe()
        webView.load(URLRequest(url: Self.startURL))
    }

    // MARK: - Actions

    func goBack() { webView.goBack() }
    func goForward() { webView.goForward() }
    func goHome() { webView.load(URLRequest(url: AppConfig.homeURL)) }

    func reload() {
        loadError = nil
        if webView.url == nil {
            webView.load(URLRequest(url: Self.startURL))
        } else {
            webView.reload()
        }
    }

    @objc private func pullToRefresh() {
        reload()
    }

    // MARK: - State

    private static var startURL: URL {
        if let saved = UserDefaults.standard.url(forKey: AppConfig.lastURLKey),
           AppConfig.isInternal(saved) {
            return saved
        }
        return AppConfig.homeURL
    }

    private func observe() {
        observations = [
            webView.observe(\.estimatedProgress, options: [.initial, .new]) { [weak self] webView, _ in
                MainActor.assumeIsolated { self?.progress = webView.estimatedProgress }
            },
            webView.observe(\.isLoading, options: [.initial, .new]) { [weak self] webView, _ in
                MainActor.assumeIsolated {
                    self?.isLoading = webView.isLoading
                    if !webView.isLoading { self?.refreshControl.endRefreshing() }
                }
            },
            webView.observe(\.canGoBack, options: [.initial, .new]) { [weak self] webView, _ in
                MainActor.assumeIsolated { self?.canGoBack = webView.canGoBack }
            },
            webView.observe(\.canGoForward, options: [.initial, .new]) { [weak self] webView, _ in
                MainActor.assumeIsolated { self?.canGoForward = webView.canGoForward }
            },
            webView.observe(\.url, options: [.new]) { webView, _ in
                MainActor.assumeIsolated {
                    if let url = webView.url, AppConfig.isInternal(url) {
                        UserDefaults.standard.set(url, forKey: AppConfig.lastURLKey)
                    }
                }
            },
        ]
    }

    private func handleFailure(_ error: Error) {
        refreshControl.endRefreshing()
        let nsError = error as NSError
        // Cancelled loads (e.g. tapping a second link quickly) and loads we
        // intentionally handed off to Safari are not real failures.
        if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled { return }
        if nsError.domain == WKError.errorDomain && nsError.code == 102 { return } // frame load interrupted
        loadError = error
    }

    private func openExternally(_ url: URL) {
        UIApplication.shared.open(url)
    }
}

// MARK: - WKNavigationDelegate

extension Browser: WKNavigationDelegate {
    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction
    ) async -> WKNavigationActionPolicy {
        guard let url = navigationAction.request.url else { return .cancel }

        switch url.scheme?.lowercased() {
        case "http", "https", "about", "blob", "data":
            break
        default:
            // mailto:, tel:, app deep links, etc.
            openExternally(url)
            return .cancel
        }

        // Only links the user taps to other sites go to Safari. Redirects and
        // form posts stay in the app so sign-in flows can complete and return.
        let isMainFrame = navigationAction.targetFrame?.isMainFrame ?? true
        if isMainFrame,
           navigationAction.navigationType == .linkActivated,
           !AppConfig.isInternal(url) {
            openExternally(url)
            return .cancel
        }
        return .allow
    }

    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        loadError = nil
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        handleFailure(error)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        handleFailure(error)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        // iOS can kill the web content process in the background; recover silently.
        webView.reload()
    }
}

// MARK: - WKUIDelegate

extension Browser: WKUIDelegate {
    /// Handles `target="_blank"` links and `window.open`.
    func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        if let url = navigationAction.request.url {
            if AppConfig.isInternal(url) {
                webView.load(navigationAction.request)
            } else {
                openExternally(url)
            }
        }
        return nil
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptAlertPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo
    ) async {
        _ = await presentDialog(message: message, actions: [("OK", .default, true)])
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptConfirmPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo
    ) async -> Bool {
        await presentDialog(message: message, actions: [("Cancel", .cancel, false), ("OK", .default, true)]) ?? false
    }

    /// Shows a plain UIKit alert over the current window and waits for a choice.
    private func presentDialog<T: Sendable>(
        message: String,
        actions: [(String, UIAlertAction.Style, T)]
    ) async -> T? {
        guard let presenter = webView.window?.rootViewController?.topmostPresented else { return nil }
        return await withCheckedContinuation { continuation in
            let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            for (title, style, value) in actions {
                alert.addAction(UIAlertAction(title: title, style: style) { _ in
                    continuation.resume(returning: value)
                })
            }
            presenter.present(alert, animated: true)
        }
    }
}

private extension UIViewController {
    var topmostPresented: UIViewController {
        presentedViewController?.topmostPresented ?? self
    }
}

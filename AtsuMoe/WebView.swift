import SwiftUI
import WebKit

/// Puts the browser's existing `WKWebView` into the SwiftUI hierarchy.
struct WebView: UIViewRepresentable {
    let webView: WKWebView

    func makeUIView(context: Context) -> WKWebView { webView }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

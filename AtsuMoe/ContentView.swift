import SwiftUI

struct ContentView: View {
    @State private var browser = Browser()

    var body: some View {
        WebView(webView: browser.webView)
            .ignoresSafeArea(.container, edges: .bottom)
            .overlay(alignment: .top) {
                if browser.isLoading {
                    ProgressView(value: browser.progress)
                        .progressViewStyle(.linear)
                        .tint(.accentColor)
                        .transition(.opacity)
                }
            }
            .overlay {
                if let error = browser.loadError {
                    OfflineView(message: error.localizedDescription, retry: browser.reload)
                }
            }
            .overlay(alignment: .bottomTrailing) {
                NavigationControls(browser: browser)
                    .padding()
            }
            .animation(.easeInOut(duration: 0.2), value: browser.isLoading)
            .animation(.easeInOut(duration: 0.2), value: browser.loadError != nil)
            .animation(.easeInOut(duration: 0.2), value: browser.canGoBack)
    }
}

/// A small floating button group. Swiping from the screen edge also goes back and forward.
private struct NavigationControls: View {
    let browser: Browser

    var body: some View {
        if browser.canGoBack {
            HStack(spacing: 4) {
                Button("Back", systemImage: "chevron.backward", action: browser.goBack)
                Button("Home", systemImage: "house", action: browser.goHome)
            }
            .labelStyle(.iconOnly)
            .font(.body.weight(.semibold))
            .buttonStyle(.glass)
            .transition(.scale.combined(with: .opacity))
        }
    }
}

private struct OfflineView: View {
    let message: String
    let retry: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label("Can't Load Page", systemImage: "wifi.exclamationmark")
        } description: {
            Text(message)
        } actions: {
            Button("Try Again", action: retry)
                .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.background)
    }
}

#Preview {
    ContentView()
}

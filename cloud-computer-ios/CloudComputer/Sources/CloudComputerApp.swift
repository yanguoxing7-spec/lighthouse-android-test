import SwiftUI
import WebKit

private let homeURL = URL(string: "https://app.qinxiu365.cn/desktop/")!

@main
struct CloudComputerApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

final class WebController: NSObject, ObservableObject, WKNavigationDelegate {
    @Published var canGoBack = false
    @Published var isLoading = true
    @Published var loadFailed = false

    let webView: WKWebView

    override init() {
        let config = WKWebViewConfiguration()
        // Persistent store: keeps the pairing-login cookie across launches.
        config.websiteDataStore = WKWebsiteDataStore.default()
        config.allowsInlineMediaPlayback = true
        webView = WKWebView(frame: .zero, configuration: config)
        super.init()
        webView.navigationDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.bounces = false
        loadHome()
    }

    func loadHome() {
        loadFailed = false
        isLoading = true
        webView.load(URLRequest(url: homeURL))
    }

    func reload() {
        loadFailed = false
        if webView.url == nil {
            loadHome()
        } else {
            webView.reload()
        }
    }

    func goBack() {
        if webView.canGoBack { webView.goBack() }
    }

    func dismissKeyboard() {
        webView.endEditing(true)
    }

    // MARK: WKNavigationDelegate

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        isLoading = true
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        isLoading = false
        loadFailed = false
        canGoBack = webView.canGoBack
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        handleFailure(error)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        handleFailure(error)
    }

    private func handleFailure(_ error: Error) {
        isLoading = false
        canGoBack = webView.canGoBack
        // Ignore cancellations (e.g. a newer navigation superseding this one).
        if (error as NSError).code == NSURLErrorCancelled { return }
        loadFailed = true
    }
}

struct WebViewContainer: UIViewRepresentable {
    let webView: WKWebView

    func makeUIView(context: Context) -> WKWebView { webView }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

struct ContentView: View {
    @StateObject private var controller = WebController()

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                WebViewContainer(webView: controller.webView)

                if controller.isLoading && !controller.loadFailed {
                    ProgressView()
                        .scaleEffect(1.4)
                }

                if controller.loadFailed {
                    VStack(spacing: 16) {
                        Text("连接不上云电脑")
                            .font(.title3).bold()
                        Text("请检查网络，或稍后再试。")
                            .foregroundColor(.secondary)
                        Button("重新连接") { controller.reload() }
                            .buttonStyle(.borderedProminent)
                    }
                    .padding(24)
                    .background(Color(.systemBackground).opacity(0.95))
                    .cornerRadius(16)
                    .shadow(radius: 8)
                    .padding(24)
                }
            }

            Divider()

            HStack(spacing: 8) {
                toolbarButton(title: "后退", systemImage: "chevron.left",
                              enabled: controller.canGoBack) { controller.goBack() }
                toolbarButton(title: "刷新", systemImage: "arrow.clockwise") { controller.reload() }
                toolbarButton(title: "收键盘", systemImage: "keyboard.chevron.compact.down") { controller.dismissKeyboard() }
                toolbarButton(title: "重连", systemImage: "house") { controller.loadHome() }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color(.systemBackground))
        }
    }

    private func toolbarButton(title: String, systemImage: String,
                               enabled: Bool = true,
                               action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Image(systemName: systemImage)
                Text(title).font(.caption2)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
        }
        .disabled(!enabled)
    }
}

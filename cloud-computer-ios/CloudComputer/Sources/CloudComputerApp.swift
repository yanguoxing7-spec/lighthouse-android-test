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
    @Published var isLoading = true
    @Published var loadFailed = false

    let webView: WKWebView

    override init() {
        let config = WKWebViewConfiguration()
        // Persistent store: keeps the pairing-login cookie across launches.
        config.websiteDataStore = WKWebsiteDataStore.default()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        webView = WKWebView(frame: .zero, configuration: config)
        super.init()
        webView.navigationDelegate = self
        webView.allowsBackForwardNavigationGestures = false
        webView.allowsLinkPreview = false
        webView.scrollView.bounces = false
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.isOpaque = false
        webView.backgroundColor = UIColor(red: 0.06, green: 0.14, blue: 0.10, alpha: 1)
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

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        isLoading = true
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        isLoading = false
        loadFailed = false
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        handleFailure(error)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        handleFailure(error)
    }

    private func handleFailure(_ error: Error) {
        isLoading = false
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
    private let bg = Color(red: 0.06, green: 0.14, blue: 0.10)

    var body: some View {
        ZStack {
            bg.ignoresSafeArea()
            WebViewContainer(webView: controller.webView)
                .ignoresSafeArea(.container, edges: [.bottom, .leading, .trailing])

            if controller.isLoading && !controller.loadFailed {
                VStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 18)
                            .fill(Color(red: 0.44, green: 0.59, blue: 0.28))
                            .frame(width: 72, height: 72)
                        Text("云")
                            .font(.system(size: 36, weight: .semibold))
                            .foregroundColor(.white)
                    }
                    Text("我的云电脑")
                        .font(.title3).bold()
                        .foregroundColor(.white)
                    ProgressView()
                        .tint(.white)
                    Text("正在连接美国云桌面…")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.75))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(bg)
            }

            if controller.loadFailed {
                VStack(spacing: 14) {
                    Text("连接不上云电脑")
                        .font(.title3).bold()
                    Text("请检查网络，或稍后再试。")
                        .foregroundColor(.secondary)
                    Button("重新连接") { controller.reload() }
                        .buttonStyle(.borderedProminent)
                }
                .padding(24)
                .background(Color(.systemBackground).opacity(0.97))
                .cornerRadius(16)
                .shadow(radius: 8)
                .padding(24)
            }
        }
        .statusBarHidden(false)
    }
}

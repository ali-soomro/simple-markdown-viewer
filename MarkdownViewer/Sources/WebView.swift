import SwiftUI
import WebKit

struct WebView: NSViewRepresentable {
    let markdown: String
    let baseDirectory: URL?

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        let userContent = WKUserContentController()
        userContent.add(context.coordinator, name: "ready")
        config.userContentController = userContent
        config.defaultWebpagePreferences.allowsContentJavaScript = true

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.setValue(false, forKey: "drawsBackground")
        webView.navigationDelegate = context.coordinator
        context.coordinator.webView = webView

        let html = Self.renderedTemplate
        let base = baseDirectory ?? Bundle.main.bundleURL
        webView.loadHTMLString(html, baseURL: base)
        return webView
    }

    func updateNSView(_ webView: WKWebView, context: Context) {
        context.coordinator.pendingMarkdown = markdown
        if context.coordinator.bridgeReady {
            context.coordinator.flush()
        }
    }

    private static let renderedTemplate: String = {
        let bundle = Bundle.main
        guard let folder = bundle.url(forResource: "Resources", withExtension: nil),
              let templateData = try? Data(contentsOf: folder.appendingPathComponent("template.html")),
              var html = String(data: templateData, encoding: .utf8)
        else { return "<html><body>Failed to load template.</body></html>" }

        func read(_ name: String) -> String {
            (try? String(contentsOf: folder.appendingPathComponent(name), encoding: .utf8)) ?? ""
        }

        let scripts = ["markdown-it.min.js", "markdown-it-task-lists.min.js",
                       "markdown-it-anchor.min.js", "highlight.min.js",
                       "mermaid.min.js", "bridge.js"]
        for s in scripts {
            html = html.replacingOccurrences(
                of: "<script src=\"\(s)\"></script>",
                with: "<script>\n\(read(s))\n</script>"
            )
        }

        html = html.replacingOccurrences(
            of: "<link rel=\"stylesheet\" href=\"github-markdown.css\">",
            with: "<style>\n\(read("github-markdown.css"))\n</style>"
        )
        html = html.replacingOccurrences(
            of: "<link rel=\"stylesheet\" href=\"highlight-github.css\" media=\"(prefers-color-scheme: light)\">",
            with: "<style media=\"(prefers-color-scheme: light)\">\n\(read("highlight-github.css"))\n</style>"
        )
        html = html.replacingOccurrences(
            of: "<link rel=\"stylesheet\" href=\"highlight-github-dark.css\" media=\"(prefers-color-scheme: dark)\">",
            with: "<style media=\"(prefers-color-scheme: dark)\">\n\(read("highlight-github-dark.css"))\n</style>"
        )
        return html
    }()

    final class Coordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
        weak var webView: WKWebView?
        var bridgeReady = false
        var pendingMarkdown: String?

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            bridgeReady = true
            flush()
        }

        func userContentController(_ uc: WKUserContentController, didReceive message: WKScriptMessage) {
            if message.name == "ready" {
                bridgeReady = true
                flush()
            }
        }

        func flush() {
            guard let webView, let md = pendingMarkdown else { return }
            guard let data = try? JSONSerialization.data(withJSONObject: [md], options: []),
                  let jsonArray = String(data: data, encoding: .utf8) else { return }
            let arg = String(jsonArray.dropFirst().dropLast())
            webView.evaluateJavaScript("window.render(\(arg))", completionHandler: nil)
        }

        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if navigationAction.navigationType == .linkActivated, let url = navigationAction.request.url {
                NSWorkspace.shared.open(url)
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }
    }
}

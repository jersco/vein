import AuthenticationServices
import SafariServices
import WebKit

final class WebModule: Module, SFSafariViewControllerDelegate, ASWebAuthenticationPresentationContextProviding {
    private var open: [ObjectIdentifier: Call] = [:]
    private var session: ASWebAuthenticationSession?

    override func view(_ kind: String) -> NativeView? { kind == "page" ? PageView() : nil }

    override func setup() {
        on("open") { [unowned self] call in
            let link = call.args.text()
            guard let url = URL(string: link), ["http", "https"].contains(url.scheme) else { throw Failure(.failed, "\"\(link)\" is not a web address.") }
            guard let screen else { throw Failure(.unavailable, "The app is not on screen.") }
            let page = SFSafariViewController(url: url)
            page.delegate = self
            open[ObjectIdentifier(page)] = call
            screen.present(page, animated: true)
        }
        on("sign_in") { [unowned self] call in
            let link = call.args.text(), scheme = call.args.text()
            guard let url = URL(string: link) else { throw Failure(.failed, "\"\(link)\" is not a web address.") }
            let session = ASWebAuthenticationSession(url: url, callbackURLScheme: scheme) { back, error in
                DispatchQueue.main.async {
                    if let back { call.reply("back") { $0.text(back.absoluteString) } }
                    else if (error as? ASWebAuthenticationSessionError)?.code == .canceledLogin { call.fail(.cancelled, "Cancelled.") }
                    else { call.fail(error ?? Failure(.failed, "The page did not answer.")) }
                }
            }
            session.prefersEphemeralWebBrowserSession = call.args.flag()
            session.presentationContextProvider = self
            self.session = session
            if !session.start() { throw Failure(.unavailable, "The sign-in page did not open.") }
        }
    }
    func safariViewControllerDidFinish(_ page: SFSafariViewController) { open.removeValue(forKey: ObjectIdentifier(page))?.reply("closed") }
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor { screen?.view.window ?? ASPresentationAnchor() }
}

private final class PageView: NativeView, WKNavigationDelegate, WKScriptMessageHandler {
    private let page = WKWebView()
    private var source = ""
    override init(frame: CGRect) {
        super.init(frame: frame)
        page.navigationDelegate = self
        page.allowsBackForwardNavigationGestures = true
        addSubview(page)
    }
    required init?(coder: NSCoder) { fatalError() }
    override func layoutSubviews() { super.layoutSubviews(); page.frame = bounds }
    override func willMove(toWindow window: UIWindow?) {
        super.willMove(toWindow: window)
        // The controller holds its handlers, so they come and go with the screen.
        page.configuration.userContentController.removeScriptMessageHandler(forName: "app")
        if window != nil { page.configuration.userContentController.add(self, name: "app") }
    }
    override func update(_ r: PacketReader) {
        let next = r.text()
        guard next != source else { return }
        source = next
        if next.hasPrefix("<") { page.loadHTMLString(next, baseURL: nil) }
        else if let url = URL(string: next) { page.load(URLRequest(url: url)) }
        else { say("problem") { $0.text("\"\(next)\" is not a web address.") } }
    }
    func webView(_ web: WKWebView, didFinish navigation: WKNavigation!) { say("loaded") { $0.text(web.url?.absoluteString ?? ""); $0.text(web.title ?? "") } }
    func webView(_ web: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { say("problem") { $0.text(error.localizedDescription) } }
    func webView(_ web: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { say("problem") { $0.text(error.localizedDescription) } }
    func userContentController(_ c: WKUserContentController, didReceive message: WKScriptMessage) { say("said") { $0.text(message.body as? String ?? String(describing: message.body)) } }
}

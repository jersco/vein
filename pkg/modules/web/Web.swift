import AuthenticationServices
import SafariServices
import WebKit

final class WebPlugin: Plugin, WebCalls, WebViews, SFSafariViewControllerDelegate, ASWebAuthenticationPresentationContextProviding {
    private var sheets: [ObjectIdentifier: CheckedContinuation<WebEvent, Never>] = [:]
    private var session: ASWebAuthenticationSession?
    /// The pages on screen, by the name the app tells them things by.
    fileprivate var pages: [String: Held] = [:]

    func page() -> any WebPageView { PageView(of: self) }

    func open(url: String) async throws -> WebEvent {
        guard let link = URL(string: url), isWeb(link) else { throw Failure(.failed, "\"\(url)\" is not a web address.") }
        guard let screen else { throw Failure(.unavailable, "The app is not on screen.") }
        let sheet = SFSafariViewController(url: link)
        sheet.delegate = self
        return await withCheckedContinuation { done in
            sheets[ObjectIdentifier(sheet)] = done
            screen.present(sheet, animated: true)
        }
    }

    func signIn(url: String, scheme: String, `private`: Bool) async throws -> WebEvent {
        guard let link = URL(string: url) else { throw Failure(.failed, "\"\(url)\" is not a web address.") }
        return try await withCheckedThrowingContinuation { done in
            let session = ASWebAuthenticationSession(url: link, callbackURLScheme: scheme) { @Sendable back, error in
                DispatchQueue.main.async {
                    if let back { done.resume(returning: .back(back.absoluteString)) }
                    else if (error as? ASWebAuthenticationSessionError)?.code == .canceledLogin { done.resume(throwing: Failure(.cancelled, "Cancelled.")) }
                    else { done.resume(throwing: error ?? Failure(.failed, "The page did not answer.")) }
                }
            }
            session.prefersEphemeralWebBrowserSession = `private`
            session.presentationContextProvider = self
            self.session = session
            if !session.start() { done.resume(throwing: Failure(.unavailable, "The sign-in page did not open.")) }
        }
    }

    func tell(page: String, what: WebDo) async throws { pages[page]?.view?.told(what) }

    func outside(url: String) async throws {
        guard let link = URL(string: url), verdict(link, []) != .refused else { throw Failure(.failed, "\"\(url)\" cannot be opened.") }
        _ = await UIApplication.shared.open(link)
    }

    func safariViewControllerDidFinish(_ sheet: SFSafariViewController) { sheets.removeValue(forKey: ObjectIdentifier(sheet))?.resume(returning: .closed) }
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor { screen?.view.window ?? ASPresentationAnchor() }
}

private struct Held { weak var view: PageView? }

private enum Verdict { case here, out, refused }

private func isWeb(_ url: URL) -> Bool { ["http", "https"].contains(url.scheme?.lowercased() ?? "") }

/// What `web.judge` says in Blood, for the links Blood never sees. `hosts` come from it in the form compared here.
private func verdict(_ url: URL, _ hosts: [String]) -> Verdict {
    let kind = url.scheme?.lowercased() ?? ""
    if ["", "javascript", "data", "file", "blob", "vbscript", "about", "content", "intent"].contains(kind) { return .refused }
    if kind != "http" && kind != "https" { return .out }
    if hosts.isEmpty { return .here }
    var host = url.host?.lowercased() ?? ""
    while host.hasSuffix(".") { host.removeLast() }
    return hosts.contains { host == $0 || host.hasSuffix("." + $0) } ? .here : .out
}

private func sameOrigin(_ a: URL, _ b: URL) -> Bool { a.scheme == b.scheme && a.host == b.host && a.port == b.port }

/// The content controller holds its handlers, so the view is held by one that does not.
private final class Relay: NSObject, WKScriptMessageHandler {
    weak var view: PageView?
    init(_ view: PageView) { self.view = view }
    func userContentController(_ c: WKUserContentController, didReceive message: WKScriptMessage) {
        // Only the page itself is heard, not what it has in frames.
        guard message.frameInfo.isMainFrame else { return }
        view?.say(WebEvent.said(message.body as? String ?? String(describing: message.body)))
    }
}

private final class PageView: NativeView, WebPageView, WKNavigationDelegate, WKUIDelegate {
    private weak var owner: WebPlugin?
    private var web: WKWebView?
    private var name = ""
    private var source = ""
    private var rules = WebRules(hosts: [], private: false, camera: false, location: false, swipes: false)
    private var watching: [NSKeyValueObservation] = []
    /// The address of the page that is there, which is not yet the one being loaded.
    private var committed: URL?
    private var last: WebPage?
    private var slow = false
    private var waiting: Task<Void, Never>?
    private var tucked = false
    private var anchor: CGFloat = 0

    init(of owner: WebPlugin) {
        self.owner = owner
        super.init(frame: .zero)
        backgroundColor = .systemBackground
    }
    required init?(coder: NSCoder) { fatalError() }
    override func layoutSubviews() { super.layoutSubviews(); web?.frame = bounds }

    func update(name: String, url: String, rules: WebRules) {
        self.rules = rules
        let web = web ?? make()
        if name != self.name {
            self.name = name
            owner?.pages = (owner?.pages ?? [:]).filter { $0.value.view != nil }
            owner?.pages[name] = Held(view: self)
        }
        web.allowsBackForwardNavigationGestures = rules.swipes
        guard url != source else { return }
        source = url
        load(url)
    }

    private func make() -> WKWebView {
        let config = WKWebViewConfiguration()
        if rules.private { config.websiteDataStore = .nonPersistent() }
        config.userContentController.add(Relay(self), name: "app")
        if !rules.location {
            // There is no delegate that refuses a place, so the page is not given the means to ask.
            let none = "try { Object.defineProperty(navigator, 'geolocation', { value: undefined, configurable: false }) } catch (e) {}"
            config.userContentController.addUserScript(WKUserScript(source: none, injectionTime: .atDocumentStart, forMainFrameOnly: false))
        }
        let web = WKWebView(frame: bounds, configuration: config)
        web.navigationDelegate = self
        web.uiDelegate = self
        // Nothing of it shows before there is a page, so that there is no white flash in the dark.
        web.alpha = 0
        addSubview(web)
        self.web = web
        watching = [
            web.observe(\.estimatedProgress) { [weak self] _, _ in MainActor.assumeIsolated { self?.tellState() } },
            web.observe(\.isLoading) { [weak self] _, _ in MainActor.assumeIsolated { self?.tellState() } },
            web.observe(\.canGoBack) { [weak self] _, _ in MainActor.assumeIsolated { self?.tellState() } },
            web.observe(\.canGoForward) { [weak self] _, _ in MainActor.assumeIsolated { self?.tellState() } },
            web.observe(\.title) { [weak self] _, _ in MainActor.assumeIsolated { self?.tellState() } },
            web.observe(\.url) { [weak self] _, _ in MainActor.assumeIsolated { self?.tellState() } },
            web.observe(\.hasOnlySecureContent) { [weak self] _, _ in MainActor.assumeIsolated { self?.tellState() } },
            web.scrollView.observe(\.contentOffset) { [weak self] _, _ in MainActor.assumeIsolated { self?.scrolled() } },
        ]
        return web
    }

    private func load(_ text: String) {
        guard let web else { return }
        if text.hasPrefix("<") { web.loadHTMLString(text, baseURL: nil); return }
        guard let url = URL(string: text) else { return broke(.refused, "", text) }
        switch verdict(url, rules.hosts) {
        case .here: web.load(URLRequest(url: url))
        case .out: leave(url)
        case .refused: broke(.refused, "", text)
        }
    }

    func told(_ what: WebDo) {
        guard let web else { return }
        switch what {
        case .back: web.goBack()
        case .forward: web.goForward()
        case .reload: if committed == nil { load(source) } else { web.reload() }
        case .stop: web.stopLoading(); tellState()
        case .go(let url): load(url)
        case .find(let words): web.find(words, configuration: WKFindConfiguration()) { _ in }
        // WebKit takes its mark off when a search finds nothing, here for a character no page has.
        case .unfind: web.find("\u{E000}", configuration: WKFindConfiguration()) { _ in web.evaluateJavaScript("window.getSelection().removeAllRanges()", completionHandler: nil) }
        }
    }

    private func leave(_ url: URL) {
        UIApplication.shared.open(url)
        say(WebEvent.left(url.absoluteString))
    }

    private func broke(_ cause: WebCause, _ words: String, _ url: String) {
        say(WebEvent.broke(WebTrouble(cause: cause, words: words, url: url)))
    }

    private func tellState() {
        guard let web else { return }
        // A page that moves about by itself changes its address with nothing loaded; it cannot leave its own site so.
        if let at = committed, let now = web.url, now != at, sameOrigin(now, at) { committed = now }
        let now = WebPage(url: committed?.absoluteString ?? "", title: web.title ?? "", progress: (web.estimatedProgress * 10).rounded(.down) / 10,
                          loading: web.isLoading, back: web.canGoBack, forward: web.canGoForward,
                          secure: committed?.scheme == "https" && web.hasOnlySecureContent, slow: slow && web.isLoading, browser: "Safari")
        if let last, last.url == now.url, last.title == now.title, last.progress == now.progress, last.loading == now.loading,
           last.back == now.back, last.forward == now.forward, last.secure == now.secure, last.slow == now.slow { return }
        last = now
        say(WebEvent.changed(now))
    }

    /// Told only when the direction turns, after enough of a scroll that it is meant.
    private func scrolled() {
        guard let s = web?.scrollView, s.isDragging || s.isDecelerating else { return }
        let y = s.contentOffset.y + s.adjustedContentInset.top
        let end = s.contentSize.height - s.bounds.height
        var down = tucked
        if y <= 0 { down = false; anchor = 0 }
        else if end < 200 || y > end - 80 { return }
        else if tucked { anchor = max(anchor, y); if anchor - y > 40 { down = false } }
        else { anchor = min(anchor, y); if y - anchor > 40 { down = true } }
        guard down != tucked else { return }
        tucked = down
        anchor = y
        say(WebEvent.scrolled(down))
    }

    func webView(_ web: WKWebView, decidePolicyFor action: WKNavigationAction) async -> WKNavigationActionPolicy {
        guard let url = action.request.url else { return .cancel }
        let kind = url.scheme?.lowercased() ?? ""
        // A frame inside the page is the page's own business: the header says who the page is, not the frame.
        if action.targetFrame?.isMainFrame == false { return kind == "file" || kind == "javascript" ? .cancel : .allow }
        if source.hasPrefix("<") && kind == "about" { return .allow }
        if action.shouldPerformDownload { if isWeb(url) { leave(url) }; return .cancel }
        switch verdict(url, rules.hosts) {
        case .here: return .allow
        case .out:
            // Another app is opened only by a tap; a page does not send the person to one by itself.
            if isWeb(url) || action.navigationType == .linkActivated { leave(url) }
            return .cancel
        case .refused: return .cancel
        }
    }

    func webView(_ web: WKWebView, decidePolicyFor response: WKNavigationResponse) async -> WKNavigationResponsePolicy {
        let attached = (response.response as? HTTPURLResponse)?.value(forHTTPHeaderField: "Content-Disposition")?.lowercased().hasPrefix("attachment") == true
        if response.canShowMIMEType && !attached { return .allow }
        // A download is the system browser's to do.
        if response.isForMainFrame, let url = response.response.url, isWeb(url) { leave(url) }
        return .cancel
    }

    func webView(_ web: WKWebView, createWebViewWith config: WKWebViewConfiguration, for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        // A new window is this one, and the rules are asked again.
        if action.targetFrame == nil { web.load(action.request) }
        return nil
    }

    func webView(_ web: WKWebView, decideMediaCapturePermissionsFor origin: WKSecurityOrigin, initiatedBy frame: WKFrameInfo, type: WKMediaCaptureType) async -> WKPermissionDecision {
        rules.camera ? .prompt : .deny
    }

    func webView(_ web: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        slow = false
        waiting?.cancel()
        waiting = Task { [weak self] in
            try? await Task.sleep(for: .seconds(10))
            guard !Task.isCancelled, let self, let web = self.web, web.isLoading, web.estimatedProgress < 0.5 else { return }
            self.slow = true
            self.tellState()
        }
    }
    func webView(_ web: WKWebView, didCommit navigation: WKNavigation!) {
        committed = web.url
        web.alpha = 1
        anchor = 0
        if tucked { tucked = false; say(WebEvent.scrolled(false)) }
        tellState()
    }
    func webView(_ web: WKWebView, didFinish navigation: WKNavigation!) { waiting?.cancel(); tellState() }
    func webView(_ web: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { failed(error) }
    func webView(_ web: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { failed(error) }
    func webViewWebContentProcessDidTerminate(_ web: WKWebView) { web.reload() }

    private func failed(_ error: Error) {
        waiting?.cancel()
        tellState()
        let e = error as NSError
        // Stopped, or given to another to deal with.
        if e.domain == NSURLErrorDomain && e.code == NSURLErrorCancelled { return }
        if e.domain == "WebKitErrorDomain" && (e.code == 102 || e.code == 204) { return }
        // A certificate that is wrong is never passed over: there is no answer here to a challenge.
        let cause: WebCause = switch e.code {
        case NSURLErrorNotConnectedToInternet, NSURLErrorNetworkConnectionLost, NSURLErrorTimedOut, NSURLErrorCannotConnectToHost, NSURLErrorDataNotAllowed, NSURLErrorInternationalRoamingOff: .offline
        case NSURLErrorCannotFindHost, NSURLErrorDNSLookupFailed: .notFound
        case (NSURLErrorClientCertificateRequired)...(NSURLErrorSecureConnectionFailed): .certificate
        default: .other
        }
        broke(cause, e.localizedDescription, (e.userInfo[NSURLErrorFailingURLErrorKey] as? URL)?.absoluteString ?? source)
    }
}

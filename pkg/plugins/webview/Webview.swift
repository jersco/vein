import WebKit

final class WebviewPlugin: Plugin, WebviewCalls, WebviewViews {
    /// The pages on screen, by the name the app tells them things by.
    fileprivate var pages: [String: Held] = [:]
    /// What reads a page, as Blood sends it ahead of each call that needs it.
    private var reader = ""

    func page() -> any WebviewPageView { PageView(of: self) }

    func tell(page: String, what: WebviewDo) async throws { pages[page]?.view?.told(what) }

    func script(text: String) async throws { reader = text }

    func perform(page: String, steps: [String], seconds: Double) async throws -> WebviewEvent {
        try await answers({ self.pages[page]?.view }, reader, steps, until: .now + .seconds(seconds))
    }

    func read(url: String, steps: [String], rules: WebviewRules, refused: [String], seconds: Double) async throws -> WebviewEvent {
        let end = ContinuousClock.now + .seconds(seconds), script = reader
        guard let window = screen?.view.window else { throw Failure(.unavailable, "The app is not on screen.") }
        // Under the app, where nothing of it is seen or touched, and at a phone's size: WebKit holds back a page that is
        // in no window.
        let view = PageView(of: self, unseen: true)
        view.frame = CGRect(x: 0, y: 0, width: 390, height: 844)
        view.isUserInteractionEnabled = false
        view.accessibilityElementsHidden = true
        window.insertSubview(view, at: 0)
        defer { view.end() }
        // Nobody is there to be asked for the camera or the place.
        view.update(name: "", url: url, rules: WebviewRules(hosts: rules.hosts, private: rules.private, camera: false, location: false, swipes: false), refused: refused)
        return try await answers({ view }, script, steps, until: end)
    }

    /// What the page answers to `script`, once it is there, may be asked, and has an answer. Asked again a tenth of a
    /// second on until the time is up, which also carries a step over a page that was left for another.
    private func asked(_ page: () -> PageView?, _ script: String, late: String, until end: ContinuousClock.Instant) async throws -> String {
        while true {
            let over = ContinuousClock.now >= end
            if let view = page(), try view.answerable() {
                do {
                    if let said = try await view.evaluate(over ? late : script, within: max(end - .now, .zero) + .seconds(2)) {
                        // A page that has taken over the script's own tools may answer anything.
                        guard said.utf16.count <= 50_000_000 else { throw Failure(.failed, "The page's answer is too large.") }
                        return said
                    }
                    if over { throw Failure(.failed, "The page gave no answer.") }
                } catch let error as Failure {
                    throw error
                } catch {
                    // The script catches its own faults, so what WebKit throws is that its text cannot be read.
                    let thrown = (error as NSError).userInfo["WKJavaScriptExceptionMessage"] as? String
                    if thrown != nil || over { throw Failure(.failed, thrown ?? error.localizedDescription) }
                }
            } else if over {
                throw Failure(.missing, page() == nil ? "There is no such page." : "The page did not load in time.")
            }
            try await Task.sleep(for: .milliseconds(100))
        }
    }

    private func answers(_ page: () -> PageView?, _ script: String, _ steps: [String], until end: ContinuousClock.Instant) async throws -> WebviewEvent {
        var all = WebviewFound(url: "", title: "", steps: [], cut: false)
        for step in steps {
            let said = try await asked(page, "(\(script))(\(step), false)", late: "(\(script))(\(step), true)", until: end)
            // An answer may be millions of letters: it is taken apart off the screen's thread.
            guard let one = await Task.detached(operation: { taken(said) }).value else { throw Failure(.failed, "The page's answer could not be read.") }
            if let error = one.error { throw Failure(.failed, error) }
            all.url = one.url
            all.title = one.title
            all.cut = all.cut || one.cut
            all.steps.append(one.found)
        }
        return .found(all)
    }
}

/// What the script said of one step.
private struct Said: Sendable { var error: String?, url: String, title: String, cut: Bool, found: [WebviewElement] }

private func taken(_ said: String) -> Said? {
    guard let o = try? JSONSerialization.jsonObject(with: Data(said.utf8)) as? [String: Any] else { return nil }
    let found = (o["found"] as? [[String: Any]] ?? []).map(element)
    return Said(error: o["error"] as? String, url: o["url"] as? String ?? "", title: o["title"] as? String ?? "", cut: o["cut"] as? Bool == true, found: found)
}

private func element(_ o: [String: Any]) -> WebviewElement {
    // Made Swift's own here: a string still Foundation's is copied into the answer a letter at a time, on the screen's thread.
    func text(_ key: String) -> String { var s = o[key] as? String ?? ""; s.makeContiguousUTF8(); return s }
    func number(_ key: String) -> Double { (o[key] as? NSNumber)?.doubleValue ?? 0 }
    let attributes = (o["attributes"] as? [[String: String]] ?? []).map { WebviewAttribute(name: $0["name"] ?? "", value: $0["value"] ?? "") }
    return WebviewElement(words: text("words"), value: text("value"), attributes: attributes, x: number("x"), y: number("y"), width: number("width"), height: number("height"), seen: o["seen"] as? Bool == true)
}

private struct Held { weak var view: PageView? }

private enum Verdict { case here, out, refused }

private func isWeb(_ url: URL) -> Bool { ["http", "https"].contains(url.scheme?.lowercased() ?? "") }

/// What `webview.judge` says in Blood, for the links Blood never sees. `hosts` come from it in the form compared here.
private func verdict(_ url: URL, _ hosts: [String], _ refused: [String]) -> Verdict {
    let kind = url.scheme?.lowercased() ?? ""
    if refused.contains(kind) { return .refused }
    if kind != "http" && kind != "https" { return .out }
    if hosts.isEmpty { return .here }
    var host = url.host?.lowercased() ?? ""
    while host.hasSuffix(".") { host.removeLast() }
    return hosts.contains { host == $0 || host.hasSuffix("." + $0) } ? .here : .out
}

private func sameOrigin(_ a: URL, _ b: URL) -> Bool { a.scheme == b.scheme && a.host == b.host && a.port == b.port }

// Brings what a search selected into view and marks it: in a page without the keyboard WebKit does neither. The mark is
// the CSS Custom Highlight API's (Safari 17.2), which touches nothing in the page, and its style is a sheet made in
// script, which no content policy of a page refuses.
private let showFound = """
(() => {
    const at = getSelection().getRangeAt(0)
    at.startContainer.parentElement.scrollIntoView({ block: 'center', inline: 'nearest' })
    const box = at.getBoundingClientRect()
    if (box.top < 0 || box.bottom > innerHeight) scrollBy(0, box.top - innerHeight / 2)
    if (!globalThis.Highlight) return
    let mark = CSS.highlights.get('vein-find')
    if (!mark) {
        CSS.highlights.set('vein-find', mark = new Highlight())
        const sheet = new CSSStyleSheet()
        sheet.replaceSync('::highlight(vein-find) { background-color: #ff9632; color: #000 }')
        document.adoptedStyleSheets = [...document.adoptedStyleSheets, sheet]
    }
    mark.clear()
    mark.add(at.cloneRange())
    // Only our mark stays: the system's selection would show its handles, and leave them behind after `.Unfind`. The
    // next search goes on from where this one ended.
    getSelection().collapseToEnd()
})()
"""
private let clearFound = "globalThis.CSS?.highlights?.get('vein-find')?.clear(); getSelection().removeAllRanges()"

/// The content controller holds its handlers, so the view is held by one that does not.
private final class Relay: NSObject, WKScriptMessageHandler {
    weak var view: PageView?
    init(_ view: PageView) { self.view = view }
    func userContentController(_ c: WKUserContentController, didReceive message: WKScriptMessage) {
        // Only the page itself is heard, not what it has in frames.
        guard message.frameInfo.isMainFrame else { return }
        view?.tellApp(.said(message.body as? String ?? String(describing: message.body)))
    }
}

private final class PageView: NativeView, WebviewPageView, WKNavigationDelegate, WKUIDelegate {
    private weak var owner: WebviewPlugin?
    private var web: WKWebView?
    private var name = ""
    private var source = ""
    private var refused: [String] = []
    private var rules = WebviewRules(hosts: [], private: false, camera: false, location: false, swipes: false)
    private var watching: [NSKeyValueObservation] = []
    /// The address of the page that is there, which is not yet the one being loaded.
    private var committed: URL?
    private var last: WebviewPage?
    private var slow = false
    private var waiting: Task<Void, Never>?
    private var tucked = false
    private var anchor: CGFloat = 0
    /// A page of `webview.read`: nobody sees it, so it tells the app nothing and opens nothing.
    private let unseen: Bool
    /// Why there will be no page, of one that is not seen.
    private var lost: Failure?

    init(of owner: WebviewPlugin, unseen: Bool = false) {
        self.owner = owner
        self.unseen = unseen
        super.init(frame: .zero)
        backgroundColor = .systemBackground
    }
    required init?(coder: NSCoder) { fatalError() }
    override func layoutSubviews() { super.layoutSubviews(); web?.frame = bounds }

    func update(name: String, url: String, rules: WebviewRules, refused: [String]) {
        self.rules = rules
        self.refused = refused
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
        if unseen { config.mediaTypesRequiringUserActionForPlayback = .all }
        #if BLOOD_GUEST
        // Cookies and storage of a project's own, which "Forget" removes.
        if !rules.private, let project = BloodFiles.guest?.lastPathComponent, #available(iOS 17.0, *) {
            config.websiteDataStore = BloodFiles.webStore(project).map { WKWebsiteDataStore(forIdentifier: $0) } ?? .nonPersistent()
        }
        #endif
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
        switch verdict(url, rules.hosts, refused) {
        case .here: web.load(URLRequest(url: url))
        case .out: leave(url)
        case .refused: broke(.refused, "", text)
        }
    }

    /// Whether there is a page to ask now. It throws where there never will be, or where `rules` let nothing be run.
    func answerable() throws -> Bool {
        guard let at = committed else {
            if let lost { throw lost }
            return false
        }
        if at.scheme != "about" && verdict(at, rules.hosts, refused) != .here { throw Failure(.denied, "The rules do not let this page be shown.") }
        return true
    }

    /// In a world of the app's own: the page sees nothing of it and can change nothing it says of the page's elements.
    /// `__`, as for `find` below.
    func evaluate(_ script: String, within: Duration) async throws -> String? {
        guard let web else { return nil }
        return try await withCheckedThrowingContinuation { done in
            var waiting: CheckedContinuation<String?, Error>? = done
            // A script that never gives way is never answered.
            let give = Task { @MainActor in
                try await Task.sleep(for: within)
                waiting?.resume(returning: nil)
                waiting = nil
            }
            web.__evaluateJavaScript(script, inFrame: nil, in: .defaultClient) { value, error in
                give.cancel()
                if let error { waiting?.resume(throwing: error) } else { waiting?.resume(returning: value as? String) }
                waiting = nil
            }
        }
    }

    /// Lets go of a page that is not seen.
    func end() {
        waiting?.cancel()
        watching = []
        web?.stopLoading()
        removeFromSuperview()
    }

    fileprivate func tellApp(_ event: WebviewEvent) { if !unseen { say(event) } }

    func told(_ what: WebviewDo) {
        guard let web else { return }
        switch what {
        case .outside(let link):
            if let url = URL(string: link), isWeb(url) { UIApplication.shared.open(url) }
        case .back: web.goBack()
        case .forward: web.goForward()
        case .reload: if committed == nil { load(source) } else { web.reload() }
        case .stop: web.stopLoading(); tellState()
        case .go(let url): load(url)
        // `__find`, the call as Objective-C has it: Swift's own lies in a library that iOS 18's simulators do not have, and
        // an app that names it does not start there (WebKit bug 293831).
        case .find(let words):
            web.__find(words, with: WKFindConfiguration()) { found in
                web.__evaluateJavaScript(found.matchFound ? showFound : clearFound, inFrame: nil, in: .defaultClient, completionHandler: nil)
            }
        // WebKit takes its mark off when a search finds nothing, here for a character no page has.
        case .unfind: web.__find("\u{E000}", with: WKFindConfiguration()) { _ in web.__evaluateJavaScript(clearFound, inFrame: nil, in: .defaultClient, completionHandler: nil) }
        }
    }

    private func leave(_ url: URL) {
        if unseen {
            if committed == nil { lost = Failure(.denied, "The rules do not let this page be shown.") }
            return
        }
        UIApplication.shared.open(url)
        say(WebviewEvent.left(url.absoluteString))
    }

    private func broke(_ cause: WebviewCause, _ words: String, _ url: String) {
        if unseen && committed == nil {
            let code: Failure.Code = switch cause { case .offline: .unavailable; case .refused: .denied; case .notFound: .missing; default: .failed }
            lost = Failure(code, words.isEmpty ? "The page could not be loaded." : words)
        }
        tellApp(.broke(WebviewTrouble(cause: cause, words: words, url: url)))
    }

    private func tellState() {
        guard let web else { return }
        // A page that moves about by itself changes its address with nothing loaded; it cannot leave its own site so.
        if let at = committed, let now = web.url, now != at, sameOrigin(now, at) { committed = now }
        let now = WebviewPage(url: committed?.absoluteString ?? "", title: web.title ?? "", progress: (web.estimatedProgress * 10).rounded(.down) / 10,
                          loading: web.isLoading, back: web.canGoBack, forward: web.canGoForward,
                          secure: committed?.scheme == "https" && web.hasOnlySecureContent, slow: slow && web.isLoading, browser: "Safari")
        if let last, last.url == now.url, last.title == now.title, last.progress == now.progress, last.loading == now.loading,
           last.back == now.back, last.forward == now.forward, last.secure == now.secure, last.slow == now.slow { return }
        last = now
        tellApp(.changed(now))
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
        tellApp(.scrolled(down))
    }

    func webView(_ web: WKWebView, decidePolicyFor action: WKNavigationAction) async -> WKNavigationActionPolicy {
        guard let url = action.request.url else { return .cancel }
        let kind = url.scheme?.lowercased() ?? ""
        // A frame inside the page is the page's own business: the header says who the page is, not the frame.
        if action.targetFrame?.isMainFrame == false { return refused.contains(kind) && !["about", "data", "blob"].contains(kind) ? .cancel : .allow }
        if source.hasPrefix("<") && kind == "about" { return .allow }
        if action.shouldPerformDownload { if isWeb(url) { leave(url) }; return .cancel }
        switch verdict(url, rules.hosts, refused) {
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
        if tucked { tucked = false; tellApp(.scrolled(false)) }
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
        let cause: WebviewCause = switch e.code {
        case NSURLErrorNotConnectedToInternet, NSURLErrorNetworkConnectionLost, NSURLErrorTimedOut, NSURLErrorCannotConnectToHost, NSURLErrorDataNotAllowed, NSURLErrorInternationalRoamingOff: .offline
        case NSURLErrorCannotFindHost, NSURLErrorDNSLookupFailed: .notFound
        case (NSURLErrorClientCertificateRequired)...(NSURLErrorSecureConnectionFailed): .certificate
        default: .other
        }
        broke(cause, e.localizedDescription, (e.userInfo[NSURLErrorFailingURLErrorKey] as? URL)?.absoluteString ?? source)
    }
}

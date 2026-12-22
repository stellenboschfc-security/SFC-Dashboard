// SFC Security Dashboard as a Mac app.
// Opens the live dashboard (https://stellenboschfc-security.github.io/SFC-Dashboard/) in its own window
// (WebKit, the same engine as Safari). Changes on the website show up straight away (Cmd+R reloads).
import Cocoa
import WebKit

let HOME = URL(string: "https://stellenboschfc-security.github.io/SFC-Dashboard/")!
let HOST = "stellenboschfc-security.github.io"

func isDashboard(_ u: URL?) -> Bool {
    guard let u = u else { return false }
    if u.scheme == "about" || u.scheme == "blob" || u.scheme == "data" { return true }
    return u.scheme == "https" && u.host == HOST && u.path.hasPrefix("/SFC-Dashboard")
}

class AppDelegate: NSObject, NSApplicationDelegate, WKNavigationDelegate, WKUIDelegate, WKDownloadDelegate {
    var window: NSWindow!
    var web: WKWebView!
    var downloadTargets: [ObjectIdentifier: URL] = [:]

    func applicationDidFinishLaunching(_ n: Notification) {
        let cfg = WKWebViewConfiguration()
        cfg.websiteDataStore = .default()
        cfg.applicationNameForUserAgent = "Version/17.0 Safari/605.1.15 SFCApp/1.0 (Mac)"
        cfg.userContentController.addUserScript(WKUserScript(source: "window.SFCApp='mac';", injectionTime: .atDocumentStart, forMainFrameOnly: true))

        let screen = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let w = min(1500, screen.width * 0.92), h = min(960, screen.height * 0.92)
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: w, height: h),
                          styleMask: [.titled, .closable, .miniaturizable, .resizable],
                          backing: .buffered, defer: false)
        window.title = "SFC Security Dashboard"
        window.minSize = NSSize(width: 420, height: 500)
        window.backgroundColor = NSColor(red: 0.96, green: 0.945, blue: 0.918, alpha: 1)
        window.center()
        window.setFrameAutosaveName("SFCMainWindow")
        window.collectionBehavior = [.fullScreenPrimary]

        web = WKWebView(frame: window.contentView!.bounds, configuration: cfg)
        web.autoresizingMask = [.width, .height]
        web.navigationDelegate = self
        web.uiDelegate = self
        web.allowsMagnification = true
        web.allowsBackForwardNavigationGestures = false
        window.contentView = web
        window.makeKeyAndOrderFront(nil)
        if #available(macOS 13.3, *) { web.isInspectable = true }
        window.makeFirstResponder(web)
        web.load(URLRequest(url: HOME))
        buildMenu()
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ s: NSApplication) -> Bool { true }

    // ---- menu (Edit menu is needed for copy/paste in text fields) ----
    func buildMenu() {
        let main = NSMenu()
        func item(_ title: String, _ sel: Selector?, _ key: String, _ mods: NSEvent.ModifierFlags = [.command]) -> NSMenuItem {
            let i = NSMenuItem(title: title, action: sel, keyEquivalent: key); i.keyEquivalentModifierMask = mods; return i
        }
        let app = NSMenu()
        app.addItem(item("About SFC Security", #selector(NSApplication.orderFrontStandardAboutPanel(_:)), ""))
        app.addItem(.separator())
        app.addItem(item("Hide SFC Security", #selector(NSApplication.hide(_:)), "h"))
        app.addItem(item("Hide Others", #selector(NSApplication.hideOtherApplications(_:)), "h", [.command, .option]))
        app.addItem(item("Show All", #selector(NSApplication.unhideAllApplications(_:)), ""))
        app.addItem(.separator())
        app.addItem(item("Quit SFC Security", #selector(NSApplication.terminate(_:)), "q"))
        let edit = NSMenu(title: "Edit")
        edit.addItem(item("Undo", Selector(("undo:")), "z"))
        edit.addItem(item("Redo", Selector(("redo:")), "z", [.command, .shift]))
        edit.addItem(.separator())
        edit.addItem(item("Cut", #selector(NSText.cut(_:)), "x"))
        edit.addItem(item("Copy", #selector(NSText.copy(_:)), "c"))
        edit.addItem(item("Paste", #selector(NSText.paste(_:)), "v"))
        edit.addItem(item("Select All", #selector(NSText.selectAll(_:)), "a"))
        let view = NSMenu(title: "View")
        view.addItem(item("Reload", #selector(reload), "r"))
        view.addItem(.separator())
        view.addItem(item("Actual Size", #selector(zoomReset), "0"))
        view.addItem(item("Zoom In", #selector(zoomIn), "+"))
        view.addItem(item("Zoom Out", #selector(zoomOut), "-"))
        view.addItem(.separator())
        view.addItem(item("Enter Full Screen", #selector(NSWindow.toggleFullScreen(_:)), "f", [.command, .control]))
        let win = NSMenu(title: "Window")
        win.addItem(item("Minimize", #selector(NSWindow.performMiniaturize(_:)), "m"))
        win.addItem(item("Zoom", #selector(NSWindow.performZoom(_:)), ""))
        win.addItem(item("Close", #selector(NSWindow.performClose(_:)), "w"))
        for (title, sub) in [("SFC Security", app), ("Edit", edit), ("View", view), ("Window", win)] {
            let top = NSMenuItem(title: title, action: nil, keyEquivalent: ""); top.submenu = sub; main.addItem(top)
        }
        NSApp.mainMenu = main
        NSApp.windowsMenu = win
    }
    @objc func reload() { if web.url == nil || web.url?.scheme != "https" { web.load(URLRequest(url: HOME)) } else { web.reload() } }
    @objc func zoomIn() { web.magnification = min(3, web.magnification + 0.1) }
    @objc func zoomOut() { web.magnification = max(0.5, web.magnification - 0.1) }
    @objc func zoomReset() { web.magnification = 1 }

    // ---- links to other websites open in the normal browser ----
    func webView(_ v: WKWebView, decidePolicyFor a: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        if a.shouldPerformDownload { decisionHandler(.download); return }
        if a.targetFrame?.isMainFrame != false, !isDashboard(a.request.url), let u = a.request.url {
            NSWorkspace.shared.open(u); decisionHandler(.cancel); return
        }
        decisionHandler(.allow)
    }
    func webView(_ v: WKWebView, decidePolicyFor r: WKNavigationResponse, decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
        decisionHandler(r.canShowMIMEType ? .allow : .download)
    }
    func webView(_ v: WKWebView, createWebViewWith c: WKWebViewConfiguration, for a: WKNavigationAction, windowFeatures f: WKWindowFeatures) -> WKWebView? {
        if let u = a.request.url { if isDashboard(u) { v.load(a.request) } else { NSWorkspace.shared.open(u) } }
        return nil
    }

    // ---- no internet on the very first start ----
    func webView(_ v: WKWebView, didFailProvisionalNavigation n: WKNavigation!, withError e: Error) {
        let ns = e as NSError
        if ns.code == NSURLErrorCancelled { return }
        let html = """
        <!DOCTYPE html><html><head><meta charset='utf-8'><style>body{margin:0;height:100vh;display:flex;align-items:center;justify-content:center;
        background:#6e0c2c;color:#fff;font-family:-apple-system,sans-serif;text-align:center}h1{letter-spacing:.5px}
        a{display:inline-block;margin-top:14px;background:#c9a13b;color:#2b0a14;padding:12px 22px;border-radius:10px;text-decoration:none;font-weight:600}</style></head>
        <body><div><h1>SFC SECURITY DASHBOARD</h1><p>No internet connection.</p><a href='\(HOME.absoluteString)'>Try again</a></div></body></html>
        """
        v.loadHTMLString(html, baseURL: nil)
    }

    // ---- JavaScript dialogs (confirm before import, password prompt) ----
    func webView(_ v: WKWebView, runJavaScriptAlertPanelWithMessage m: String, initiatedByFrame f: WKFrameInfo, completionHandler: @escaping () -> Void) {
        let a = NSAlert(); a.messageText = m; a.addButton(withTitle: "OK")
        a.beginSheetModal(for: window) { _ in completionHandler() }
    }
    func webView(_ v: WKWebView, runJavaScriptConfirmPanelWithMessage m: String, initiatedByFrame f: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        let a = NSAlert(); a.messageText = m; a.addButton(withTitle: "OK"); a.addButton(withTitle: "Cancel")
        a.beginSheetModal(for: window) { r in completionHandler(r == .alertFirstButtonReturn) }
    }
    func webView(_ v: WKWebView, runJavaScriptTextInputPanelWithPrompt p: String, defaultText d: String?, initiatedByFrame f: WKFrameInfo, completionHandler: @escaping (String?) -> Void) {
        let a = NSAlert(); a.messageText = p; a.addButton(withTitle: "OK"); a.addButton(withTitle: "Cancel")
        let t = NSTextField(frame: NSRect(x: 0, y: 0, width: 300, height: 24)); t.stringValue = d ?? ""; a.accessoryView = t
        a.window.initialFirstResponder = t
        a.beginSheetModal(for: window) { r in completionHandler(r == .alertFirstButtonReturn ? t.stringValue : nil) }
    }

    // ---- Import: choose a file ----
    func webView(_ v: WKWebView, runOpenPanelWith p: WKOpenPanelParameters, initiatedByFrame f: WKFrameInfo, completionHandler: @escaping ([URL]?) -> Void) {
        let o = NSOpenPanel(); o.canChooseFiles = true; o.canChooseDirectories = false; o.allowsMultipleSelection = p.allowsMultipleSelection
        o.beginSheetModal(for: window) { r in completionHandler(r == .OK ? o.urls : nil) }
    }

    // ---- Export / CSV: save in Downloads ----
    func webView(_ v: WKWebView, navigationAction a: WKNavigationAction, didBecome d: WKDownload) { d.delegate = self }
    func webView(_ v: WKWebView, navigationResponse r: WKNavigationResponse, didBecome d: WKDownload) { d.delegate = self }
    func download(_ d: WKDownload, decideDestinationUsing r: URLResponse, suggestedFilename name: String, completionHandler: @escaping (URL?) -> Void) {
        let dir = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first!
        let base = (name as NSString).deletingPathExtension, ext = (name as NSString).pathExtension
        var url = dir.appendingPathComponent(name), i = 1
        while FileManager.default.fileExists(atPath: url.path) {
            i += 1; url = dir.appendingPathComponent(ext.isEmpty ? "\(base) \(i)" : "\(base) \(i).\(ext)")
        }
        downloadTargets[ObjectIdentifier(d)] = url
        completionHandler(url)
    }
    func downloadDidFinish(_ d: WKDownload) {
        if let u = downloadTargets.removeValue(forKey: ObjectIdentifier(d)) {
            NSWorkspace.shared.activateFileViewerSelecting([u])
        }
    }
    func download(_ d: WKDownload, didFailWithError e: Error, resumeData: Data?) {
        downloadTargets.removeValue(forKey: ObjectIdentifier(d))
        let a = NSAlert(); a.messageText = "The file could not be saved."; a.informativeText = e.localizedDescription; a.runModal()
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()

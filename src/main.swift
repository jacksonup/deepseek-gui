import Cocoa
import WebKit

// 目标地址：本机 DeepSeek Harness Web GUI
private let kHomeURL = "http://127.0.0.1:3080"

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var window: NSWindow!
    private var webView: WKWebView!

    func applicationDidFinishLaunching(_ notification: Notification) {
        // 主菜单必须在窗口成为 key 之前建好，否则 WKWebView 收不到键盘事件
        buildMainMenu()

        let frame = NSRect(x: 0, y: 0, width: 1440, height: 900)
        let window = NSWindow(
            contentRect: frame,
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "DeepSeek"
        window.minSize = NSSize(width: 900, height: 600)
        window.center()

        let config = WKWebViewConfiguration()
        config.preferences.javaScriptCanOpenWindowsAutomatically = false

        let webView = WKWebView(frame: frame, configuration: config)
        webView.autoresizingMask = [.width, .height]
        webView.navigationDelegate = self
        window.contentView = webView

        if let url = URL(string: kHomeURL) {
            webView.load(URLRequest(url: url))
        }

        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(webView)
        NSApp.activate(ignoringOtherApps: true)

        self.window = window
        self.webView = webView
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        // 切回应用时重新聚焦，确保输入框能接收键盘
        if let window = window, let webView = webView {
            window.makeKeyAndOrderFront(nil)
            window.makeFirstResponder(webView)
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    @objc func reloadPage(_ sender: Any?) {
        webView?.reload()
    }

    // MARK: - 主菜单（WKWebView 键盘输入与快捷键依赖它）
    private func buildMainMenu() {
        let mainMenu = NSMenu()

        // 应用菜单
        let appItem = NSMenuItem()
        mainMenu.addItem(appItem)
        let appMenu = NSMenu()
        appItem.submenu = appMenu
        appMenu.addItem(withTitle: "关于 DeepSeek",
                        action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)),
                        keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "隐藏 DeepSeek",
                        action: #selector(NSApplication.hide(_:)),
                        keyEquivalent: "h")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "退出 DeepSeek",
                        action: #selector(NSApplication.terminate(_:)),
                        keyEquivalent: "q")

        // 编辑菜单（撤销/重做/剪切/拷贝/粘贴/全选）
        let editItem = NSMenuItem()
        mainMenu.addItem(editItem)
        let editMenu = NSMenu(title: "编辑")
        editItem.submenu = editMenu
        editMenu.addItem(withTitle: "撤销", action: NSSelectorFromString("undo:"), keyEquivalent: "z")
        editMenu.addItem(withTitle: "重做", action: NSSelectorFromString("redo:"), keyEquivalent: "Z")
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "剪切", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "拷贝", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "粘贴", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "全选", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")

        // 显示菜单（重新加载）
        let viewItem = NSMenuItem()
        mainMenu.addItem(viewItem)
        let viewMenu = NSMenu(title: "显示")
        viewItem.submenu = viewMenu
        viewMenu.addItem(withTitle: "重新加载", action: #selector(reloadPage(_:)), keyEquivalent: "r")

        // 窗口菜单
        let windowItem = NSMenuItem()
        mainMenu.addItem(windowItem)
        let windowMenu = NSMenu(title: "窗口")
        windowItem.submenu = windowMenu
        windowMenu.addItem(withTitle: "最小化", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        windowMenu.addItem(withTitle: "缩放", action: #selector(NSWindow.performZoom(_:)), keyEquivalent: "")
        NSApp.windowsMenu = windowMenu

        NSApp.mainMenu = mainMenu
    }
}

extension AppDelegate: WKNavigationDelegate {
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        // 页面加载完成后把焦点交还给 webView
        window?.makeFirstResponder(webView)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        showErrorPage(in: webView, error: error)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        showErrorPage(in: webView, error: error)
    }

    private func showErrorPage(in webView: WKWebView, error: Error) {
        let html = """
        <!doctype html>
        <html lang="zh-CN">
        <head><meta charset="utf-8"><title>DeepSeek</title>
        <style>
          body { font-family: -apple-system, "PingFang SC", sans-serif; display: flex;
                 align-items: center; justify-content: center; height: 100vh; margin: 0;
                 background: #0f1117; color: #e6e8ec; }
          .card { text-align: center; max-width: 480px; padding: 40px; }
          h1 { font-size: 22px; margin-bottom: 12px; }
          p { color: #9aa0a6; line-height: 1.7; }
          code { background: #1b1e27; padding: 2px 8px; border-radius: 6px; color: #7aa2f7; }
        </style></head>
        <body><div class="card">
          <h1>无法连接到 DeepSeek</h1>
          <p>请确认 Harness Web GUI 已在 <code>http://127.0.0.1:3080</code> 启动，<br>然后按 <b>⌘R</b> 重新加载。</p>
          <p style="font-size:12px;color:#6b7280">\(error.localizedDescription)</p>
        </div></body></html>
        """
        webView.loadHTMLString(html, baseURL: nil)
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.regular)
let delegate = AppDelegate()
app.delegate = delegate
app.run()

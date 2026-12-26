import SwiftUI
import Combine

@main
@MainActor final class App: NSObject, NSApplicationDelegate, NSWindowDelegate, ObservableObject {
    @Published var data = Snapshot(apps: [], live: [:], day: Day())
    @Published var busy = false
    @Published var paused = false
    @Published var message = ""
    @Published var language = UserDefaults.standard.string(forKey: "language") ?? "auto" {
        didSet {
            UserDefaults.standard.set(language, forKey: "language")
            rebuildMenus()
        }
    }
    private let engine = Engine()
    private var timer: AnyCancellable?
    private var item: NSStatusItem!
    private var window: NSWindow!
    private var reset = true
    private var interval = 5
    private var wakeObserver: AnyCancellable?
    private let toggle = NSMenuItem()

    static func main() {
        let app = NSApplication.shared
        let delegate = App()
        app.delegate = delegate
        app.setActivationPolicy(.regular)
        withExtendedLifetime(delegate) { app.run() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 940, height: 620),
            styleMask: [.titled,.closable,.miniaturizable,.resizable], backing: .buffered, defer: false)
        window.title = "ElectronDiet"
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.contentView = NSHostingView(rootView: Dashboard(model: self))
        window.setContentSize(NSSize(width: 940, height: 620))
        window.center()
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        rebuildMenus()
        wakeObserver = NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didWakeNotification)
            .receive(on: RunLoop.main).sink { [weak self] _ in self?.reset = true }
        show()
        update(scan: true)
    }
    private func rebuildMenus() {
        let menu = NSMenu()
        menu.addItem(withTitle: tr("打开 ElectronDiet","Open ElectronDiet"), action: #selector(show), keyEquivalent: "").target = self
        toggle.title = paused ? tr("继续","Resume") : tr("暂停","Pause")
        toggle.action = #selector(pause)
        toggle.target = self
        menu.addItem(toggle)
        menu.addItem(.separator())
        menu.addItem(withTitle: tr("退出","Quit"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        item?.menu = menu
        let main = NSMenu()
        let root = main.addItem(withTitle: "ElectronDiet", action: nil, keyEquivalent: "")
        root.submenu = NSMenu()
        root.submenu?.addItem(withTitle: tr("关闭窗口","Close Window"), action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        root.submenu?.addItem(withTitle: tr("退出 ElectronDiet","Quit ElectronDiet"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        NSApp.mainMenu = main
    }
    @objc func show() {
        if window.isMiniaturized { window.deminiaturize(nil) }
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        schedule(5)
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        show()
        return true
    }
    func windowWillClose(_ notification: Notification) { schedule(15) }
    func windowDidMiniaturize(_ notification: Notification) { schedule(15) }
    func windowDidDeminiaturize(_ notification: Notification) { schedule(5) }
    func applicationDidHide(_ notification: Notification) { schedule(15) }
    func applicationDidUnhide(_ notification: Notification) {
        if window.isVisible && !window.isMiniaturized { schedule(5) }
    }

    private func schedule(_ seconds: Int) {
        interval = seconds
        timer = nil
        toggle.title = paused ? tr("继续","Resume") : tr("暂停","Pause")
        if paused { item.button?.title = "ED Ⅱ"; return }
        item.button?.title = "ED " + totalCPU
        timer = Timer.publish(every: Double(seconds), tolerance: 0.5, on: .main, in: .common)
            .autoconnect().sink { [weak self] _ in self?.update() }
    }
    @objc func pause() {
        paused.toggle()
        reset = true
        schedule(interval)
        if !paused { update() }
    }
    var totalCPU: String {
        let values = data.live.values.compactMap(\.cpu)
        return values.isEmpty ? "—" : percent(values.reduce(0,+))
    }
    func update(scan: Bool = false, clear: Bool = false) {
        guard !busy, !paused || clear else { return }
        busy = true
        let baseline = reset
        reset = false
        let front = NSWorkspace.shared.frontmostApplication?.bundleURL.map { physical($0.path) }
        Task {
            if clear {
                do {
                    try await engine.erase()
                    data.day = Day()
                    message = ""
                } catch { message = error.localizedDescription }
                reset = true
                busy = false
                return
            }
            do {
                data = try await engine.poll(front: front, reset: baseline, scan: scan)
                message = data.warning ?? ""
                if !paused { item.button?.title = "ED " + totalCPU }
            } catch { message = error.localizedDescription; reset = true }
            busy = false
        }
    }
    func export() {
        let report = markdown(data.day, live: data.live)
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "ElectronDiet-24h.md"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do { try report.write(to: url, atomically: true, encoding: .utf8) }
        catch { NSAlert(error: error).runModal() }
    }
}

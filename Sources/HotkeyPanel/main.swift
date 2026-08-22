import AppKit

/// Resolves content.md, preferring the live repo copy (so edits there
/// always take effect) and falling back to a copy bundled into the
/// .app's Resources (present after `make app`) if the repo isn't checked
/// out on this machine.
func resolveContentURL() -> URL {
    let home = FileManager.default.homeDirectoryForCurrentUser
    let repoPath = home.appendingPathComponent("code/hotkeypanel/content.md")
    if FileManager.default.fileExists(atPath: repoPath.path) {
        return repoPath
    }
    if let bundled = Bundle.main.resourceURL?.appendingPathComponent("content.md"),
       FileManager.default.fileExists(atPath: bundled.path) {
        return bundled
    }
    return repoPath
}

/// No menu bar icon on purpose - all controls (pin toggle, reload, quit)
/// live in the panel itself: a pin button in its top-right corner, and a
/// right-click context menu for reload/quit.
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var panelWindow: PanelWindow!
    private var store: ContentStore!
    private var state: PanelState!

    func applicationDidFinishLaunching(_ notification: Notification) {
        store = ContentStore(fileURL: resolveContentURL())
        state = PanelState()
        panelWindow = PanelWindow(store: store, state: state)
        panelWindow.orderFront(nil)
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory) // no Dock icon, no app menu bar - a background utility
let delegate = AppDelegate()
app.delegate = delegate
app.run()

import Cocoa
import ApplicationServices

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let iconName = "arrow.up.and.down.and.arrow.left.and.right"
    private static let enabledKey = "enabled"

    private var statusItem: NSStatusItem!
    private let mover = WindowMover()
    private let gestureStore = GestureStore()
    private var settings: SettingsWindowController?

    private var hasPermission = false
    private var permissionTimer: Timer?
    private var enabled: Bool {
        didSet { UserDefaults.standard.set(enabled, forKey: Self.enabledKey) }
    }

    override init() {
        let defaults = UserDefaults.standard
        enabled = (defaults.object(forKey: Self.enabledKey) as? Bool) ?? true
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupMainMenu()
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        // Feed the current gesture config to the mover, and reload it on any change.
        mover.configure(move: gestureStore.move, resize: gestureStore.resize)
        gestureStore.onChange = { [weak self] in
            guard let self else { return }
            self.mover.configure(move: self.gestureStore.move, resize: self.gestureStore.resize)
        }

        // Prompt for Accessibility permission if we don't have it yet.
        hasPermission = AXIsProcessTrustedWithOptions(
            ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        )
        if hasPermission {
            _ = mover.start()
            mover.setEnabled(enabled)
        } else {
            // Wait for the user to grant Accessibility, then relaunch so the tap starts clean.
            permissionTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
                guard AXIsProcessTrusted() else { return }
                self?.permissionTimer?.invalidate()
                self?.relaunch()
            }
        }

        rebuildMenu()
        updateStatusImage()
    }

    private func relaunch() {
        let path = Bundle.main.bundlePath
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/sh")
        task.arguments = ["-c", "sleep 0.4; open \"\(path)\""]
        try? task.run()
        NSApp.terminate(nil)
    }

    // MARK: - Main menu

    /// Menu-bar apps have no main menu by default, so standard shortcuts (⌘W close, ⌘Q quit,
    /// ⌘M minimize) aren't wired. Install a minimal one; it only appears while a window is open.
    private func setupMainMenu() {
        let mainMenu = NSMenu()

        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        let settingsMI = appMenu.addItem(withTitle: "설정…", action: #selector(openSettings), keyEquivalent: ",")
        settingsMI.target = self
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Snatch 종료", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        mainMenu.addItem(appItem)

        let windowItem = NSMenuItem()
        let windowMenu = NSMenu(title: "Window")
        windowMenu.addItem(withTitle: "닫기", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        windowMenu.addItem(withTitle: "최소화", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        windowItem.submenu = windowMenu
        mainMenu.addItem(windowItem)

        NSApp.mainMenu = mainMenu
        NSApp.windowsMenu = windowMenu
    }

    // MARK: - Menu bar

    private func updateStatusImage() {
        let name = hasPermission ? iconName : "exclamationmark.triangle"
        let image = symbol(name)
        image?.isTemplate = true
        statusItem.button?.image = image
        // Dim the icon when disabled to signal inactive state.
        statusItem.button?.appearsDisabled = hasPermission && !enabled
    }

    private func rebuildMenu() {
        let menu = NSMenu()
        menu.autoenablesItems = false

        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.1"
        let titleItem = NSMenuItem(title: "Snatch \(version)", action: nil, keyEquivalent: "")
        titleItem.isEnabled = false
        menu.addItem(titleItem)

        menu.addItem(.separator())

        if hasPermission {
            let enabledItem = NSMenuItem(title: "활성화", action: #selector(toggleEnabled), keyEquivalent: "")
            enabledItem.target = self
            enabledItem.image = symbol(enabled ? "checkmark.circle.fill" : "circle")
            menu.addItem(enabledItem)
        } else {
            let warn = NSMenuItem(title: "손쉬운 사용 권한 필요", action: #selector(openAccessibilitySettings), keyEquivalent: "")
            warn.target = self
            warn.image = symbol("exclamationmark.triangle")
            menu.addItem(warn)
        }

        let settingsItem = NSMenuItem(title: "설정…", action: #selector(openSettings), keyEquivalent: ",")
        settingsItem.target = self
        settingsItem.image = symbol("gearshape")
        menu.addItem(settingsItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "Snatch 종료", action: #selector(quit), keyEquivalent: "q")
        quitItem.target = self
        quitItem.image = symbol("power")
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    private func symbol(_ name: String) -> NSImage? {
        NSImage(systemSymbolName: name, accessibilityDescription: "Snatch")
    }

    // MARK: - Actions

    @objc private func toggleEnabled() {
        enabled.toggle()
        mover.setEnabled(enabled)
        rebuildMenu()
        updateStatusImage()
    }

    @objc private func openSettings() {
        if settings == nil {
            let controller = SettingsWindowController(store: gestureStore)
            controller.onClose = { [weak self] in self?.settings = nil }
            settings = controller
        }
        settings?.show()
    }

    @objc private func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}

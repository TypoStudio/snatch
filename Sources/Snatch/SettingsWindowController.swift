import AppKit
import SwiftUI

/// Preference-style settings window: a fixed-size container swaps child views (shortcuts /
/// about), with a top NSToolbar (.preference style) of icon+label tabs. Mirrors FocusPlay.
final class SettingsWindowController: NSObject, NSToolbarDelegate, NSWindowDelegate {
    private static let shortcutsID = NSToolbarItem.Identifier("shortcuts")
    private static let aboutID = NSToolbarItem.Identifier("about")
    private static let contentSize = NSSize(width: 460, height: 520)

    /// Called after the window closes so the owner can drop its reference and free memory.
    var onClose: (() -> Void)?

    private let window: NSWindow
    private let container = NSView()
    private let shortcutsVC: NSViewController
    private let aboutVC: NSViewController

    init(store: GestureStore) {
        shortcutsVC = NSHostingController(rootView: ShortcutsSettingsView(store: store))
        aboutVC = NSHostingController(rootView: AboutView())

        window = NSWindow(
            contentRect: NSRect(origin: .zero, size: Self.contentSize),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.isReleasedWhenClosed = false
        container.frame = NSRect(origin: .zero, size: Self.contentSize)
        window.contentView = container

        super.init()

        let toolbar = NSToolbar(identifier: "settings")
        toolbar.delegate = self
        toolbar.displayMode = .iconAndLabel
        toolbar.allowsUserCustomization = false
        toolbar.selectedItemIdentifier = Self.shortcutsID
        window.toolbar = toolbar
        window.toolbarStyle = .preference
        window.delegate = self

        switchTo(Self.shortcutsID)
    }

    deinit {
        NSLog("Snatch: settings window controller deinit (memory freed)")
    }

    func show() {
        NSApp.activate(ignoringOtherApps: true)
        if !window.isVisible { window.center() }
        window.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        NSLog("Snatch: settings window closed")
        // Defer so we don't drop our last strong reference while this method is on the stack.
        DispatchQueue.main.async { [onClose] in onClose?() }
    }

    @objc private func selectTab(_ sender: NSToolbarItem) {
        switchTo(sender.itemIdentifier)
    }

    private func switchTo(_ id: NSToolbarItem.Identifier) {
        let isAbout = (id == Self.aboutID)
        let viewController = isAbout ? aboutVC : shortcutsVC

        container.subviews.forEach { $0.removeFromSuperview() }
        viewController.view.frame = container.bounds
        viewController.view.autoresizingMask = [.width, .height]
        container.addSubview(viewController.view)

        window.title = isAbout ? "정보" : "단축키"
        window.toolbar?.selectedItemIdentifier = id
    }

    // MARK: - NSToolbarDelegate

    func toolbar(_ toolbar: NSToolbar,
                 itemForItemIdentifier id: NSToolbarItem.Identifier,
                 willBeInsertedIntoToolbar flag: Bool) -> NSToolbarItem? {
        let item = NSToolbarItem(itemIdentifier: id)
        item.target = self
        item.action = #selector(selectTab(_:))
        if id == Self.aboutID {
            item.label = "정보"
            item.image = NSImage(systemSymbolName: "info.circle", accessibilityDescription: nil)
        } else {
            item.label = "단축키"
            item.image = NSImage(systemSymbolName: "keyboard", accessibilityDescription: nil)
        }
        return item
    }

    func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        [Self.shortcutsID, Self.aboutID]
    }

    func toolbarAllowedItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        [Self.shortcutsID, Self.aboutID]
    }

    func toolbarSelectableItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        [Self.shortcutsID, Self.aboutID]
    }
}

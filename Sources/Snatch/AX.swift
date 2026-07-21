import Cocoa
import ApplicationServices

/// Small Accessibility API helpers used by the window mover.
enum AX {

    /// The window element under the given global (top-left origin) point, or nil.
    static func windowAtPoint(_ point: CGPoint) -> AXUIElement? {
        let systemWide = AXUIElementCreateSystemWide()
        var element: AXUIElement?
        guard AXUIElementCopyElementAtPosition(systemWide, Float(point.x), Float(point.y), &element) == .success,
              let el = element else {
            return nil
        }

        // If we landed directly on a window, use it.
        if let role = copyAttr(el, kAXRoleAttribute) as? String, role == (kAXWindowRole as String) {
            return el
        }
        // Otherwise walk up to the containing window.
        if let win = copyAttr(el, kAXWindowAttribute), CFGetTypeID(win) == AXUIElementGetTypeID() {
            return (win as! AXUIElement)
        }
        return nil
    }

    static func position(_ window: AXUIElement) -> CGPoint? {
        guard let value = copyAttr(window, kAXPositionAttribute) else { return nil }
        var point = CGPoint.zero
        AXValueGetValue(value as! AXValue, .cgPoint, &point)
        return point
    }

    static func size(_ window: AXUIElement) -> CGSize? {
        guard let value = copyAttr(window, kAXSizeAttribute) else { return nil }
        var size = CGSize.zero
        AXValueGetValue(value as! AXValue, .cgSize, &size)
        return size
    }

    static func setPosition(_ window: AXUIElement, _ point: CGPoint) {
        var p = point
        if let value = AXValueCreate(.cgPoint, &p) {
            AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, value)
        }
    }

    static func setSize(_ window: AXUIElement, _ size: CGSize) {
        var s = size
        if let value = AXValueCreate(.cgSize, &s) {
            AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, value)
        }
    }

    /// The application element that owns the given window.
    static func appElement(for window: AXUIElement) -> AXUIElement? {
        var pid: pid_t = 0
        guard AXUIElementGetPid(window, &pid) == .success else { return nil }
        return AXUIElementCreateApplication(pid)
    }

    /// Chrome/Electron apps keep "AXEnhancedUserInterface" on, which makes
    /// position/size writes extremely slow. Toggle it off during a drag.
    static let enhancedUIKey = "AXEnhancedUserInterface"

    static func enhancedUI(_ app: AXUIElement) -> Bool? {
        copyAttr(app, enhancedUIKey) as? Bool
    }

    static func setEnhancedUI(_ app: AXUIElement, _ enabled: Bool) {
        AXUIElementSetAttributeValue(app, enhancedUIKey as CFString,
                                     (enabled ? kCFBooleanTrue : kCFBooleanFalse))
    }

    static func setMessagingTimeout(_ element: AXUIElement, _ seconds: Float) {
        AXUIElementSetMessagingTimeout(element, seconds)
    }

    // MARK: - Private

    private static func copyAttr(_ element: AXUIElement, _ key: String) -> CFTypeRef? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, key as CFString, &value) == .success else {
            return nil
        }
        return value
    }
}

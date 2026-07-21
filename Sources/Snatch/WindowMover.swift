import Cocoa
import ApplicationServices

/// Installs a HID event tap and turns configurable "modifier + mouse" gestures into
/// window move / resize, using the accessibility API. Each action (move, resize) has
/// its own modifier combination and trigger (clickless mouse-move, or button drag).
final class WindowMover {

    enum Action { case move, resize }
    private enum XDir { case left, right, none }
    private enum YDir { case top, bottom, none }

    private var eventTap: CFMachPort?
    private var enabled = true
    private let worker = ApplyWorker()

    // Config snapshots (value types). Updated on the main thread, read from the
    // event-tap callback which also runs on the main run loop — no races.
    private var moveCfg = GestureConfig(modifiers: Modifiers(command: true, control: true), trigger: .move)
    private var resizeCfg = GestureConfig(modifiers: Modifiers(command: true, option: true), trigger: .move)

    // Active session state (event-tap / main thread only).
    private var action: Action?
    private var trigger: GestureTrigger = .move
    private var activeModifiers: CGEventFlags = []
    private var window: AXUIElement?
    private var appElement: AXUIElement?
    private var restoreEnhancedUI = false
    private var wndPosition: CGPoint = .zero
    private var wndSize: CGSize = .zero
    private var xDir: XDir = .none
    private var yDir: YDir = .none

    func configure(move: GestureConfig, resize: GestureConfig) {
        moveCfg = move
        resizeCfg = resize
    }

    /// Enable/disable gesture handling without tearing down the tap.
    func setEnabled(_ on: Bool) {
        enabled = on
        if let tap = eventTap { CGEvent.tapEnable(tap: tap, enable: on) }
        if !on { endSession() }
    }

    @discardableResult
    func start() -> Bool {
        func bit(_ t: CGEventType) -> CGEventMask { CGEventMask(1) << CGEventMask(t.rawValue) }
        let mask = bit(.mouseMoved) | bit(.flagsChanged)
                 | bit(.leftMouseDown) | bit(.leftMouseDragged) | bit(.leftMouseUp)

        guard let tap = CGEvent.tapCreate(
            tap: .cghidEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: { _, type, event, refcon in
                let mover = Unmanaged<WindowMover>.fromOpaque(refcon!).takeUnretainedValue()
                return mover.handle(type: type, event: event)
            },
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else {
            return false
        }

        eventTap = tap
        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        return true
    }

    // MARK: - Event handling

    private func handle(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        let pass = Unmanaged.passUnretained(event)

        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            // Only recover the tap if we still want it on — otherwise disabling it from the
            // menu would immediately re-enable itself (the disable notification lands here).
            if enabled, let tap = eventTap { CGEvent.tapEnable(tap: tap, enable: true) }
            return pass
        }

        switch type {
        case .flagsChanged:
            // Releasing the modifier ends a clickless (move-trigger) gesture.
            if action != nil, trigger == .move, !matches(event.flags, activeModifiers) {
                endSession()
            }

        case .mouseMoved:
            if let active = action, trigger == .move {
                if matches(event.flags, activeModifiers) {
                    applyDelta(active, event)
                } else {
                    endSession()
                }
            } else if action == nil, let a = triggerMatch(event.flags, .move) {
                beginSession(a, trigger: .move, at: event.location)
            }
            // Never consume moves: the cursor must keep moving.

        case .leftMouseDown:
            if action == nil, let a = triggerMatch(event.flags, .drag) {
                beginSession(a, trigger: .drag, at: event.location)
                return nil
            }

        case .leftMouseDragged:
            if let active = action, trigger == .drag { applyDelta(active, event); return nil }

        case .leftMouseUp:
            if action != nil, trigger == .drag { endSession(); return nil }

        default:
            break
        }
        return pass
    }

    /// Which action (if any) a gesture with `wantedTrigger` maps to, for the given flags.
    /// Move takes priority when both configs would match.
    private func triggerMatch(_ flags: CGEventFlags, _ wantedTrigger: GestureTrigger) -> Action? {
        if moveCfg.trigger == wantedTrigger, !moveCfg.modifiers.isEmpty,
           matches(flags, moveCfg.modifiers.cgFlags) {
            return .move
        }
        if resizeCfg.trigger == wantedTrigger, !resizeCfg.modifiers.isEmpty,
           matches(flags, resizeCfg.modifiers.cgFlags) {
            return .resize
        }
        return nil
    }

    /// True only when exactly `mods` is held (no extra modifiers).
    private func matches(_ flags: CGEventFlags, _ mods: CGEventFlags) -> Bool {
        let relevant: CGEventFlags = [.maskShift, .maskControl, .maskAlternate, .maskCommand, .maskSecondaryFn]
        return flags.intersection(relevant) == mods
    }

    // MARK: - Session lifecycle

    private func beginSession(_ a: Action, trigger t: GestureTrigger, at location: CGPoint) {
        guard let win = AX.windowAtPoint(location) else { return }

        window = win
        action = a
        trigger = t
        activeModifiers = (a == .move ? moveCfg : resizeCfg).modifiers.cgFlags
        AX.setMessagingTimeout(win, 0.25)

        var origin = AX.position(win) ?? .zero
        origin.x = origin.x.rounded(.towardZero)
        origin.y = origin.y.rounded(.towardZero)
        wndPosition = origin

        // Disable the slow "enhanced UI" mode for the drag, restore it on release.
        restoreEnhancedUI = false
        appElement = AX.appElement(for: win)
        if let app = appElement, AX.enhancedUI(app) == true {
            AX.setEnhancedUI(app, false)
            restoreEnhancedUI = true
        }

        if a == .resize {
            let size = AX.size(win) ?? .zero
            wndSize = size
            let clickX = location.x - wndPosition.x
            let clickY = location.y - wndPosition.y
            // Divide the window into thirds per axis to pick the resize anchor.
            xDir = clickX < size.width / 3 ? .left : (clickX > 2 * size.width / 3 ? .right : .none)
            yDir = clickY < size.height / 3 ? .bottom : (clickY > 2 * size.height / 3 ? .top : .none)
        }
    }

    private func applyDelta(_ a: Action, _ event: CGEvent) {
        guard let win = window else { return }
        let dx = event.getDoubleValueField(.mouseEventDeltaX)
        let dy = event.getDoubleValueField(.mouseEventDeltaY)

        switch a {
        case .move:
            wndPosition.x += dx
            wndPosition.y += dy
            worker.schedule(window: win, pos: wndPosition, applyPos: true, size: .zero, applySize: false)

        case .resize:
            switch xDir {
            case .right: wndSize.width += dx
            case .left:  wndSize.width -= dx; wndPosition.x += dx
            case .none:  break
            }
            switch yDir {
            case .top:    wndSize.height += dy
            case .bottom: wndSize.height -= dy; wndPosition.y += dy
            case .none:   break
            }
            let needsPos = (xDir == .left || yDir == .bottom)
            worker.schedule(window: win, pos: wndPosition, applyPos: needsPos, size: wndSize, applySize: true)
        }
    }

    private func endSession() {
        if restoreEnhancedUI, let app = appElement {
            AX.setEnhancedUI(app, true)
        }
        action = nil
        window = nil
        appElement = nil
        restoreEnhancedUI = false
        xDir = .none
        yDir = .none
    }
}

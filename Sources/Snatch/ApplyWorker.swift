import Cocoa
import ApplicationServices

/// Applies window geometry, coalesced, on the main run loop.
///
/// AX position/size writes MUST run on the main thread: for a window in our own process
/// (e.g. the settings window) AppKit routes the write through NSWindow, which traps with
/// "Must only be used from the main thread" if called off-main. So the event-tap callback
/// (itself on the main run loop) only records the desired target here; the actual writes
/// are coalesced onto the next main run-loop pass, so the callback returns immediately and
/// only the most recent target is applied.
final class ApplyWorker {
    private var window: AXUIElement?
    private var targetPos: CGPoint = .zero
    private var targetSize: CGSize = .zero
    private var applyPos = false
    private var applySize = false
    private var hasWork = false
    private var scheduled = false

    /// Call on the main thread (from the event-tap callback).
    func schedule(window: AXUIElement, pos: CGPoint, applyPos: Bool, size: CGSize, applySize: Bool) {
        self.window = window
        targetPos = pos
        targetSize = size
        self.applyPos = applyPos
        self.applySize = applySize
        hasWork = true
        if !scheduled {
            scheduled = true
            DispatchQueue.main.async { [weak self] in self?.drain() }
        }
    }

    private func drain() {
        scheduled = false
        guard hasWork, let win = window else { return }
        hasWork = false
        if applyPos { AX.setPosition(win, targetPos) }
        if applySize { AX.setSize(win, targetSize) }
    }
}

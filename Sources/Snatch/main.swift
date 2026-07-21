import Cocoa

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
// Menu-bar-only agent app: no Dock icon, minimal footprint.
app.setActivationPolicy(.accessory)
app.run()

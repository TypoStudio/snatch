import Foundation
import CoreGraphics
import Combine

/// How a gesture is triggered.
enum GestureTrigger: String, Codable, CaseIterable, Identifiable {
    case move   // clickless: hold the modifiers and move the mouse
    case drag   // hold the modifiers, press the left button and drag
    var id: String { rawValue }
}

/// A modifier-key combination. Stored as flags so it round-trips through UserDefaults.
struct Modifiers: Codable, Equatable {
    var command = false
    var control = false
    var option = false
    var shift = false

    var isEmpty: Bool { !(command || control || option || shift) }

    var cgFlags: CGEventFlags {
        var f: CGEventFlags = []
        if command { f.insert(.maskCommand) }
        if control { f.insert(.maskControl) }
        if option  { f.insert(.maskAlternate) }
        if shift   { f.insert(.maskShift) }
        return f
    }

    /// Menu-style symbols, e.g. ⌃⌥⌘.
    var display: String {
        var s = ""
        if control { s += "⌃" }
        if option  { s += "⌥" }
        if shift   { s += "⇧" }
        if command { s += "⌘" }
        return s
    }
}

/// One gesture: which modifiers plus how it is triggered.
struct GestureConfig: Codable, Equatable {
    var modifiers: Modifiers
    var trigger: GestureTrigger
}

/// Persists the move / resize gesture configuration and notifies on change.
final class GestureStore: ObservableObject {
    private static let moveKey = "gesture.move"
    private static let resizeKey = "gesture.resize"

    /// Called whenever a gesture changes, so the window mover can reload.
    var onChange: (() -> Void)?

    @Published var move: GestureConfig { didSet { persist(); onChange?() } }
    @Published var resize: GestureConfig { didSet { persist(); onChange?() } }

    init() {
        move = Self.load(Self.moveKey)
            ?? GestureConfig(modifiers: Modifiers(command: true, control: true), trigger: .move)
        resize = Self.load(Self.resizeKey)
            ?? GestureConfig(modifiers: Modifiers(command: true, option: true), trigger: .move)
    }

    private func persist() {
        if let d = try? JSONEncoder().encode(move) { UserDefaults.standard.set(d, forKey: Self.moveKey) }
        if let d = try? JSONEncoder().encode(resize) { UserDefaults.standard.set(d, forKey: Self.resizeKey) }
    }

    private static func load(_ key: String) -> GestureConfig? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(GestureConfig.self, from: data)
    }
}

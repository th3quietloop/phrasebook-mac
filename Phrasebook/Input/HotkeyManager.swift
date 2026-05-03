import AppKit
import KeyboardShortcuts

extension KeyboardShortcuts.Name {
    static let summonOverlay = Self("summonOverlay", default: .init(.space, modifiers: [.command, .option]))
}

@MainActor
final class HotkeyManager {
    static let shared = HotkeyManager()

    var onSummon: (() -> Void)?

    func install() {
        KeyboardShortcuts.onKeyDown(for: .summonOverlay) { [weak self] in
            self?.onSummon?()
        }
    }
}

import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusMenuController: StatusMenuController?
    @AppStorage("ringMode") private var ringModeRaw: String = RingMode.shutter.rawValue

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        _ = PhraseStore.shared

        let menu = StatusMenuController()
        self.statusMenuController = menu

        HotkeyManager.shared.onSummon = {
            OverlayWindowController.shared.toggle()
        }
        HotkeyManager.shared.install()

        RingListener.shared.mode = RingMode(rawValue: ringModeRaw) ?? .shutter
        RingListener.shared.onAction = { action, longPress in
            OverlayWindowController.shared.handleRingAction(action, longPress: longPress)
        }
        RingListener.shared.start()

        warnIfMissingAccessibilityPermission()
    }

    func applicationWillTerminate(_ notification: Notification) {
        RingListener.shared.stop()
    }

    private func warnIfMissingAccessibilityPermission() {
        let promptKey = "AXTrustedCheckOptionPrompt" as CFString
        let options: [CFString: Bool] = [promptKey: true]
        let trusted = AXIsProcessTrustedWithOptions(options as CFDictionary)
        guard !trusted else { return }
        let alert = NSAlert()
        alert.messageText = "Phrasebook needs Accessibility access"
        alert.informativeText = "Open System Settings → Privacy & Security → Accessibility, and turn on Phrasebook so the ring can scroll the overlay and so phrases can paste at the cursor."
        alert.addButton(withTitle: "Open System Settings")
        alert.addButton(withTitle: "Later")
        if alert.runModal() == .alertFirstButtonReturn {
            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                NSWorkspace.shared.open(url)
            }
        }
    }
}

import AppKit

@MainActor
final class StatusMenuController: NSObject, NSMenuDelegate {
    static private(set) var shared: StatusMenuController?

    private let statusItem: NSStatusItem
    private let menu = NSMenu()

    override init() {
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()
        Self.shared = self
        configureButton()
        configureMenu()
    }

    private func configureButton() {
        if let button = statusItem.button {
            button.image = Self.symbolImage(name: "text.viewfinder")
            button.image?.isTemplate = true
            button.imageScaling = .scaleProportionallyDown
            button.toolTip = "Phrasebook"
        }
    }

    private static func symbolImage(name: String) -> NSImage? {
        if let image = NSImage(systemSymbolName: name, accessibilityDescription: "Phrasebook") {
            return image
        }
        return nil
    }

    private func configureMenu() {
        menu.delegate = self
        let summon = NSMenuItem(title: "Summon Overlay", action: #selector(summonOverlay), keyEquivalent: " ")
        summon.target = self
        summon.keyEquivalentModifierMask = [.command, .option]
        menu.addItem(summon)
        menu.addItem(.separator())
        let settings = NSMenuItem(title: "Settings...", action: #selector(openSettings), keyEquivalent: ",")
        settings.target = self
        menu.addItem(settings)
        let importItem = NSMenuItem(title: "Import from Wispr Flow...", action: #selector(openImport), keyEquivalent: "")
        importItem.target = self
        menu.addItem(importItem)
        menu.addItem(.separator())
        let about = NSMenuItem(title: "About Phrasebook", action: #selector(showAbout), keyEquivalent: "")
        about.target = self
        menu.addItem(about)
        menu.addItem(.separator())
        let quit = NSMenuItem(title: "Quit", action: #selector(quit), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)
        statusItem.menu = menu
    }

    func indicateActive(_ active: Bool) {
        guard let button = statusItem.button else { return }
        if active {
            button.contentTintColor = NSColor.controlAccentColor
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                button.contentTintColor = nil
            }
        } else {
            button.contentTintColor = nil
        }
    }

    @objc private func summonOverlay() {
        OverlayWindowController.shared.show()
    }

    @objc private func openSettings() {
        SettingsWindowController.shared.show()
    }

    @objc private func openImport() {
        SettingsWindowController.shared.show()
    }

    @objc private func showAbout() {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        NSApp.orderFrontStandardAboutPanel(nil)
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}

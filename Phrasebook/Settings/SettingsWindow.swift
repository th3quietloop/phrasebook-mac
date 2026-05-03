import SwiftUI
import AppKit
import KeyboardShortcuts

@MainActor
struct SettingsWindowView: View {
    @State private var selection: SettingsTab = .phrases

    var body: some View {
        TabView(selection: $selection) {
            PhraseEditor()
                .tabItem { Label("Phrases", systemImage: "text.alignleft") }
                .tag(SettingsTab.phrases)
            ImportView()
                .tabItem { Label("Wispr Import", systemImage: "square.and.arrow.down") }
                .tag(SettingsTab.wispr)
            BuaComEditor()
                .tabItem { Label("Bữa Cơm", systemImage: "fork.knife") }
                .tag(SettingsTab.buaCom)
            RingSettingsView()
                .tabItem { Label("Ring", systemImage: "circle.dotted") }
                .tag(SettingsTab.ring)
            HotkeySettingsView()
                .tabItem { Label("Hotkey", systemImage: "command") }
                .tag(SettingsTab.hotkey)
        }
        .padding(16)
        .frame(width: 720, height: 520)
    }
}

enum SettingsTab: Hashable {
    case phrases, wispr, buaCom, ring, hotkey
}

@MainActor
final class SettingsWindowController: NSObject {
    static let shared = SettingsWindowController()

    private var window: NSWindow?

    func show() {
        if let window {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }
        let host = NSHostingController(rootView: SettingsWindowView())
        let window = NSWindow(contentViewController: host)
        window.title = "Phrasebook Settings"
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
        window.setContentSize(NSSize(width: 720, height: 520))
        window.center()
        window.isReleasedWhenClosed = false
        self.window = window
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    func close() {
        window?.close()
        NSApp.setActivationPolicy(.accessory)
    }
}

@MainActor
struct HotkeySettingsView: View {
    var body: some View {
        Form {
            Section {
                LabeledContent("Summon Phrasebook") {
                    KeyboardShortcuts.Recorder(for: .summonOverlay)
                }
            } header: {
                Text("Global Hotkey").font(.headline)
            } footer: {
                Text("Pick whatever you can hit one-handed. Default is Command + Option + Space.")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}

@MainActor
struct RingSettingsView: View {
    @State private var mode: RingMode = .shutter
    @State private var lastEvent: String = "Press a button on the ring."
    @State private var listening = false
    @AppStorage("ringMode") private var ringModeRaw: String = RingMode.shutter.rawValue

    var body: some View {
        Form {
            Section {
                Picker("Ring mode", selection: $mode) {
                    ForEach(RingMode.allCases) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                }
                .pickerStyle(.radioGroup)
                .onChange(of: mode) { _, new in
                    ringModeRaw = new.rawValue
                    RingListener.shared.mode = new
                }
            } header: {
                Text("Pairing").font(.headline)
            } footer: {
                pairingInstructions
            }

            Section {
                HStack(alignment: .center) {
                    Text(lastEvent)
                        .font(.system(.body, design: .monospaced))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button(listening ? "Stop test" : "Start test") {
                        if listening {
                            RingListener.shared.onTestKey = nil
                            listening = false
                        } else {
                            RingListener.shared.onTestKey = { msg in
                                Task { @MainActor in lastEvent = msg }
                            }
                            listening = true
                        }
                    }
                }
            } header: {
                Text("Keystroke test").font(.headline)
            }
        }
        .formStyle(.grouped)
        .onAppear {
            mode = RingMode(rawValue: ringModeRaw) ?? .shutter
        }
    }

    private var pairingInstructions: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Pair the ring as a Bluetooth keyboard in System Settings. Most TikTok rings (FiKavi, Ring Selfie, etc.) ship with a mode switch:")
                .font(.system(size: 11))
            Text("Photo mode: sends Volume Up, Volume Down, and Camera Shutter.")
                .font(.system(size: 11))
            Text("Video mode: usually sends F15 on shutter. Pick that mode above if your ring uses it.")
                .font(.system(size: 11))
            Text("Phrasebook intercepts these keystrokes only while the overlay is open. System volume keeps working everywhere else.")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        }
    }
}

@MainActor
struct BuaComEditor: View {
    @State private var phrases: [Phrase] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Bữa Cơm")
                .font(.title2.weight(.semibold))
            Text("Southern Vietnamese phrases for talking with your wife's family. Bundle ships 25 seed phrases. Add your own audio later.")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
            Table(phrases) {
                TableColumn("Vietnamese") { phrase in
                    Text(phrase.text)
                        .font(.system(size: 14))
                }
                TableColumn("English") { phrase in
                    Text(phrase.meaning ?? "")
                        .foregroundStyle(.secondary)
                }
                TableColumn("Romanization") { phrase in
                    Text(phrase.romanization ?? "")
                        .foregroundStyle(.tertiary)
                }
                TableColumn("Audio") { phrase in
                    HStack(spacing: 6) {
                        if let filename = phrase.audioFilename, PhrasePlayer.shared.bundledAudioURL(for: filename) != nil {
                            let attrs = (try? FileManager.default.attributesOfItem(atPath: PhrasePlayer.shared.bundledAudioURL(for: filename)!.path)) ?? [:]
                            let size = (attrs[.size] as? Int) ?? 0
                            if size > 1024 {
                                Button("Play") { _ = PhrasePlayer.shared.play(filename: filename) }
                                    .buttonStyle(.borderless)
                            } else {
                                Text("Record your own")
                                    .font(.system(size: 11))
                                    .foregroundStyle(.tertiary)
                            }
                        } else {
                            Text("Record your own")
                                .font(.system(size: 11))
                                .foregroundStyle(.tertiary)
                        }
                    }
                }
            }
        }
        .padding(8)
        .onAppear(perform: reload)
    }

    private func reload() {
        let store = PhraseStore.shared
        try? store.reload()
        phrases = store.phrases.filter { phrase in
            guard let group = store.groups.first(where: { $0.id == phrase.groupId }) else { return false }
            return group.slug == PhraseGroup.buaComSlug
        }
    }
}

@preconcurrency import AppKit
import SwiftUI
import Combine

@MainActor
final class OverlayWindowController: NSObject {
    static let shared = OverlayWindowController()

    private var panel: OverlayPanel?
    private var hostingView: NSHostingView<OverlayHostView>?
    private var keyMonitor: Any?
    private(set) var isVisible: Bool = false

    private let viewModel = OverlayViewModel()

    func toggle() {
        if isVisible { hide() } else { show() }
    }

    func show() {
        guard !isVisible else { return }
        ensurePanel()
        positionCenter()
        viewModel.resetForShow()
        viewModel.refresh()
        panel?.alphaValue = 0
        panel?.orderFrontRegardless()
        panel?.makeKey()
        isVisible = true
        installKeyMonitor()
        RingListener.shared.setConsumeSystemKeys(true)
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.12
            ctx.allowsImplicitAnimation = true
            self.panel?.animator().alphaValue = 1.0
        }
        StatusMenuController.shared?.indicateActive(true)
    }

    func hide(after delay: TimeInterval = 0.0) {
        guard isVisible else { return }
        let close: () -> Void = { [weak self] in
            guard let self else { return }
            NSAnimationContext.runAnimationGroup({ ctx in
                ctx.duration = 0.2
                ctx.allowsImplicitAnimation = true
                self.panel?.animator().alphaValue = 0
            }, completionHandler: { [weak self] in
                guard let self else { return }
                self.panel?.orderOut(nil)
                self.isVisible = false
                self.removeKeyMonitor()
                RingListener.shared.setConsumeSystemKeys(false)
                StatusMenuController.shared?.indicateActive(false)
            })
        }
        if delay > 0 {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: close)
        } else {
            close()
        }
    }

    func handleRingAction(_ action: RingAction, longPress: Bool) {
        guard isVisible else { return }
        switch action {
        case .scrollUp:
            viewModel.move(by: -1)
        case .scrollDown:
            viewModel.move(by: 1)
        case .confirm:
            if longPress {
                playSelectedAudio()
            } else {
                confirmSelected()
            }
        case .ignore:
            break
        }
    }

    private func ensurePanel() {
        if panel != nil { return }
        let initialRect = NSRect(x: 0, y: 0, width: 480, height: 460)
        let p = OverlayPanel(contentRect: initialRect)
        let host = NSHostingView(rootView: OverlayHostView(viewModel: viewModel,
                                                          onConfirm: { [weak self] phrase in self?.confirm(phrase: phrase) },
                                                          onAudio: { [weak self] phrase in self?.playAudio(for: phrase) },
                                                          onDismiss: { [weak self] in self?.hide() }))
        host.frame = initialRect
        host.autoresizingMask = [.width, .height]
        p.contentView = host
        self.panel = p
        self.hostingView = host
    }

    private func positionCenter() {
        guard let panel else { return }
        let visible = NSScreen.main?.visibleFrame ?? NSScreen.screens.first?.visibleFrame ?? .zero
        let size = panel.frame.size
        let origin = NSPoint(
            x: visible.midX - size.width / 2,
            y: visible.midY - size.height / 2 + 80
        )
        panel.setFrameOrigin(origin)
    }

    private func installKeyMonitor() {
        if keyMonitor != nil { return }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown]) { [weak self] event in
            guard let self else { return event }
            let keyCode = event.keyCode
            return MainActor.assumeIsolated { self.handleLocalKey(code: keyCode) } ? nil : event
        }
    }

    private func removeKeyMonitor() {
        if let m = keyMonitor { NSEvent.removeMonitor(m) }
        keyMonitor = nil
    }

    private func handleLocalKey(code: UInt16) -> Bool {
        switch code {
        case 0x35:
            hide()
            return true
        case 0x7E:
            viewModel.move(by: -1)
            return true
        case 0x7D:
            viewModel.move(by: 1)
            return true
        case 0x24:
            confirmSelected()
            return true
        default:
            return false
        }
    }

    private func confirmSelected() {
        guard let phrase = viewModel.currentPhrase else { return }
        confirm(phrase: phrase)
    }

    private func confirm(phrase: Phrase) {
        viewModel.pulse(phraseId: phrase.id)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { [weak self] in
            TextInserter.paste(phrase.text)
            self?.hide(after: 0.05)
        }
    }

    private func playSelectedAudio() {
        guard let phrase = viewModel.currentPhrase else { return }
        playAudio(for: phrase)
    }

    private func playAudio(for phrase: Phrase) {
        guard let filename = phrase.audioFilename else { return }
        let played = PhrasePlayer.shared.play(filename: filename)
        if played {
            viewModel.setPlaying(phraseId: phrase.id)
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { [weak self] in
                self?.viewModel.setPlaying(phraseId: nil)
            }
        }
    }
}

@MainActor
@Observable
final class OverlayViewModel {
    var selectedIndex: Int = 0
    var playingPhraseId: Int64?
    var pulseId: Int64?

    var store: PhraseStore { PhraseStore.shared }

    var currentPhrase: Phrase? {
        let phrases = store.visiblePhrases
        guard !phrases.isEmpty else { return nil }
        let clamped = max(0, min(selectedIndex, phrases.count - 1))
        return phrases[clamped]
    }

    func resetForShow() {
        selectedIndex = 0
        playingPhraseId = nil
        pulseId = nil
    }

    func refresh() {
        try? store.reload()
        let phrases = store.visiblePhrases
        if selectedIndex >= phrases.count { selectedIndex = max(0, phrases.count - 1) }
    }

    func move(by delta: Int) {
        let phrases = store.visiblePhrases
        guard !phrases.isEmpty else { return }
        let next = (selectedIndex + delta + phrases.count) % phrases.count
        selectedIndex = next
    }

    func setPlaying(phraseId: Int64?) {
        playingPhraseId = phraseId
    }

    func pulse(phraseId: Int64?) {
        pulseId = phraseId
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            self?.pulseId = nil
        }
    }
}

@MainActor
struct OverlayHostView: View {
    @Bindable var viewModel: OverlayViewModel
    let onConfirm: (Phrase) -> Void
    let onAudio: (Phrase) -> Void
    let onDismiss: () -> Void

    var body: some View {
        PhraseGridView(
            store: viewModel.store,
            selectedIndex: $viewModel.selectedIndex,
            playingPhraseId: $viewModel.playingPhraseId,
            pulseId: $viewModel.pulseId,
            onConfirm: onConfirm,
            onAudio: onAudio,
            onDismiss: onDismiss
        )
    }
}

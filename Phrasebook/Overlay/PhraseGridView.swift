import SwiftUI

@MainActor
struct PhraseGridView: View {
    let store: PhraseStore
    @Binding var selectedIndex: Int
    @Binding var playingPhraseId: Int64?
    @Binding var pulseId: Int64?
    let onConfirm: (Phrase) -> Void
    let onAudio: (Phrase) -> Void
    let onDismiss: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            groupStrip
            Divider().opacity(0.3)
            phraseList
            footer
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(.ultraThickMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(.white.opacity(0.06), lineWidth: 1)
                )
        )
        .padding(8)
        .frame(width: 480)
    }

    private var groupStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                groupChip(name: "All", slug: PhraseGroup.allSlug)
                ForEach(store.groups) { group in
                    groupChip(name: group.name, slug: group.slug)
                }
            }
            .padding(.horizontal, 4)
        }
    }

    @ViewBuilder
    private func groupChip(name: String, slug: String) -> some View {
        let isActive = store.selectedGroupSlug == slug
        Text(name)
            .font(.system(size: 12, weight: .medium))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                Capsule(style: .continuous)
                    .fill(isActive ? Color.accentColor.opacity(0.25) : Color.secondary.opacity(0.10))
            )
            .overlay(
                Capsule(style: .continuous)
                    .stroke(isActive ? Color.accentColor.opacity(0.55) : Color.clear, lineWidth: 1)
            )
            .foregroundStyle(isActive ? Color.accentColor : Color.primary.opacity(0.85))
            .onTapGesture {
                store.selectGroup(slug: slug)
                selectedIndex = 0
            }
    }

    private var phraseList: some View {
        let phrases = store.visiblePhrases
        return ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: true) {
                LazyVStack(spacing: 4) {
                    ForEach(Array(phrases.enumerated()), id: \.element.id) { index, phrase in
                        PhraseRow(
                            phrase: phrase,
                            isSelected: index == selectedIndex,
                            isPlayingAudio: playingPhraseId == phrase.id
                        )
                        .id(phrase.id)
                        .scaleEffect(pulseId == phrase.id ? 1.02 : 1.0)
                        .animation(.easeOut(duration: 0.1), value: pulseId)
                        .animation(.easeOut(duration: 0.06), value: selectedIndex)
                        .onTapGesture(count: 2) {
                            onConfirm(phrase)
                        }
                        .onTapGesture {
                            selectedIndex = index
                        }
                    }
                    if phrases.isEmpty {
                        emptyState
                    }
                }
                .padding(.vertical, 4)
            }
            .frame(height: 320)
            .onChange(of: selectedIndex) { _, newValue in
                guard let phrase = phrases[safe: newValue], let id = phrase.id else { return }
                withAnimation(.easeOut(duration: 0.12)) {
                    proxy.scrollTo(id, anchor: .center)
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 6) {
            Image(systemName: "text.alignleft")
                .font(.system(size: 22))
                .foregroundStyle(.secondary)
            Text("No phrases in this group yet.")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
            Text("Open Settings to add some.")
                .font(.system(size: 11))
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }

    private var footer: some View {
        HStack(spacing: 10) {
            footerHint("Vol Up", "↑")
            footerHint("Vol Down", "↓")
            footerHint("Shutter", "↩")
            footerHint("Hold", "Speak")
            Spacer()
            Button(action: onDismiss) {
                Text("Esc")
                    .font(.system(size: 11, weight: .medium))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule(style: .continuous).fill(Color.secondary.opacity(0.10)))
            }
            .buttonStyle(.plain)
        }
        .font(.system(size: 11))
        .foregroundStyle(.secondary)
    }

    private func footerHint(_ key: String, _ glyph: String) -> some View {
        HStack(spacing: 4) {
            Text(glyph)
                .font(.system(size: 11, weight: .semibold))
            Text(key)
                .font(.system(size: 11))
        }
    }
}

extension Array {
    subscript(safe index: Int) -> Element? {
        guard index >= 0 && index < count else { return nil }
        return self[index]
    }
}

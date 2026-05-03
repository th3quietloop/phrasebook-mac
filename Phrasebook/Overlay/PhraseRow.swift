import SwiftUI

struct PhraseRow: View {
    let phrase: Phrase
    let isSelected: Bool
    let isPlayingAudio: Bool

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(phrase.displayLabel)
                    .font(.system(size: 15, weight: isSelected ? .semibold : .regular, design: .default))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                if let meaning = phrase.meaning, !meaning.isEmpty {
                    Text(meaning)
                        .font(.system(size: 12, weight: .regular))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            if isPlayingAudio {
                Image(systemName: "speaker.wave.2.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .transition(.opacity)
            }
            if let romanization = phrase.romanization, !romanization.isEmpty {
                Text(romanization)
                    .font(.system(size: 11, weight: .regular))
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(isSelected ? Color.accentColor.opacity(0.18) : Color.clear)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(isSelected ? Color.accentColor.opacity(0.45) : Color.clear, lineWidth: 1)
        )
        .contentShape(Rectangle())
    }
}

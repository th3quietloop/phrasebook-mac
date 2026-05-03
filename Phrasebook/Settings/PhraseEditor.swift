import SwiftUI

@MainActor
struct PhraseEditor: View {
    @State private var selectedGroupId: Int64?
    @State private var groups: [PhraseGroup] = []
    @State private var phrases: [Phrase] = []
    @State private var newPhraseText: String = ""
    @State private var newPhraseLabel: String = ""
    @State private var newGroupName: String = ""
    @State private var showingAddGroup = false

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            groupColumn
                .frame(width: 200)
            Divider()
            phraseColumn
        }
        .padding(8)
        .onAppear(perform: reload)
    }

    private var groupColumn: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Groups").font(.headline)
                Spacer()
                Button {
                    showingAddGroup = true
                } label: {
                    Image(systemName: "plus")
                }
                .buttonStyle(.borderless)
            }
            List(selection: $selectedGroupId) {
                ForEach(groups) { group in
                    HStack {
                        Text(group.name)
                        Spacer()
                        if group.isBuiltIn {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 9))
                                .foregroundStyle(.tertiary)
                        }
                    }
                    .tag(group.id)
                    .contextMenu {
                        if !group.isBuiltIn {
                            Button("Delete group", role: .destructive) {
                                if let id = group.id {
                                    try? PhraseStore.shared.deleteGroup(id: id)
                                    reload()
                                }
                            }
                        }
                    }
                }
            }
        }
        .alert("New group", isPresented: $showingAddGroup) {
            TextField("Group name", text: $newGroupName)
            Button("Add") {
                if !newGroupName.isEmpty {
                    try? PhraseStore.shared.addGroup(name: newGroupName)
                    newGroupName = ""
                    reload()
                }
            }
            Button("Cancel", role: .cancel) { newGroupName = "" }
        }
    }

    private var phraseColumn: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Phrases").font(.headline)
            HStack(spacing: 6) {
                TextField("Phrase to paste", text: $newPhraseText)
                TextField("Short label (optional)", text: $newPhraseLabel)
                    .frame(width: 160)
                Button("Add") {
                    addPhrase()
                }
                .disabled(newPhraseText.isEmpty || selectedGroupId == nil)
            }
            List {
                ForEach(filteredPhrases) { phrase in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(phrase.displayLabel)
                                .font(.system(size: 13, weight: .medium))
                            Text(phrase.text)
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button {
                            if let id = phrase.id {
                                try? PhraseStore.shared.deletePhrase(id: id)
                                reload()
                            }
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 11))
                        }
                        .buttonStyle(.borderless)
                    }
                    .padding(.vertical, 2)
                }
            }
        }
    }

    private var filteredPhrases: [Phrase] {
        guard let id = selectedGroupId else { return [] }
        return phrases.filter { $0.groupId == id }
    }

    private func reload() {
        let store = PhraseStore.shared
        try? store.reload()
        groups = store.groups
        phrases = store.phrases
        if selectedGroupId == nil {
            selectedGroupId = groups.first?.id
        }
    }

    private func addPhrase() {
        guard let id = selectedGroupId else { return }
        guard let group = groups.first(where: { $0.id == id }) else { return }
        let label = newPhraseLabel.isEmpty ? nil : newPhraseLabel
        try? PhraseStore.shared.addPhrase(text: newPhraseText, label: label, groupSlug: group.slug)
        newPhraseText = ""
        newPhraseLabel = ""
        reload()
    }
}

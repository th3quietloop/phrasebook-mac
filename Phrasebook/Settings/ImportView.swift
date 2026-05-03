import SwiftUI

@MainActor
struct ImportView: View {
    @State private var phase: Phase = .idle
    @State private var report: WisprImporter.Report?
    @State private var selected: Set<UUID> = []
    @State private var error: WisprImportError?
    @State private var statusText: String = ""

    enum Phase: Equatable {
        case idle, scanning, ready, error, done
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            switch phase {
            case .idle:
                idleState
            case .scanning:
                scanningState
            case .ready:
                readyState
            case .error:
                errorState
            case .done:
                doneState
            }
            Spacer(minLength: 0)
        }
        .padding(8)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Wispr Import")
                .font(.title2.weight(.semibold))
            Text("Phrasebook reads your Wispr Flow transcripts from the last 30 days, ranks the most-used unigrams, bigrams, and trigrams, and lets you pick which to keep as phrases.")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
        }
    }

    private var idleState: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button(action: runImport) {
                Label("Import top phrases from Wispr Flow", systemImage: "square.and.arrow.down")
            }
            .controlSize(.large)
        }
    }

    private var scanningState: some View {
        HStack(spacing: 10) {
            ProgressView()
                .controlSize(.small)
            Text(statusText.isEmpty ? "Tokenizing transcripts..." : statusText)
                .foregroundStyle(.secondary)
        }
    }

    private var readyState: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let report {
                Text("Read \(report.transcriptCount) transcripts from \(report.dbPath).")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            HStack {
                Button("Select all") { if let r = report { selected = Set(r.topNGrams.map { $0.id }) } }
                Button("Clear") { selected.removeAll() }
                Spacer()
                Button("Import \(selected.count) phrases") { performImport() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(selected.isEmpty)
            }
            ngramTable
        }
    }

    private var ngramTable: some View {
        Group {
            if let report {
                Table(report.topNGrams) {
                    TableColumn("") { ngram in
                        Toggle("", isOn: Binding(
                            get: { selected.contains(ngram.id) },
                            set: { value in
                                if value { selected.insert(ngram.id) } else { selected.remove(ngram.id) }
                            }
                        ))
                        .labelsHidden()
                    }
                    .width(28)
                    TableColumn("Phrase") { ngram in
                        Text(ngram.text)
                    }
                    TableColumn("N") { ngram in
                        Text("\(ngram.order)-gram")
                            .foregroundStyle(.secondary)
                    }
                    .width(60)
                    TableColumn("Count") { ngram in
                        Text("\(ngram.count)")
                            .font(.system(.body, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                    .width(60)
                }
            }
        }
    }

    private var errorState: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Looks like Wispr Flow is not installed at the expected path.", systemImage: "questionmark.folder")
                .font(.headline)
            if let error {
                Text(error.description)
                    .font(.system(.body, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
                    .padding(8)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.secondary.opacity(0.08)))
            }
            Button("Try again") { runImport() }
        }
    }

    private var doneState: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Imported.", systemImage: "checkmark.circle.fill")
                .foregroundStyle(.green)
            Button("Run another import") {
                phase = .idle
                report = nil
                selected.removeAll()
            }
        }
    }

    private func runImport() {
        phase = .scanning
        statusText = "Tokenizing transcripts..."
        Task.detached(priority: .userInitiated) {
            let importer = await WisprImporter()
            do {
                let report = try await importer.runImport()
                await MainActor.run {
                    self.report = report
                    self.selected = Set(report.topNGrams.prefix(30).map { $0.id })
                    self.phase = .ready
                }
            } catch let err as WisprImportError {
                await MainActor.run {
                    self.error = err
                    self.phase = .error
                }
            } catch {
                await MainActor.run {
                    self.error = .readFailed(underlying: error)
                    self.phase = .error
                }
            }
        }
    }

    private func performImport() {
        guard let report else { return }
        let texts = report.topNGrams.filter { selected.contains($0.id) }.map { $0.text }
        try? PhraseStore.shared.importWisprPhrases(texts)
        phase = .done
    }
}

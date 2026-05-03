import Foundation
import GRDB

struct WisprNGram: Identifiable, Hashable, Sendable {
    let id = UUID()
    let text: String
    let count: Int
    let order: Int
}

enum WisprImportError: Error, CustomStringConvertible {
    case databaseNotFound(searchedPaths: [String])
    case noTranscriptColumn(tableHints: [String])
    case readFailed(underlying: Error)

    var description: String {
        switch self {
        case .databaseNotFound(let paths):
            return "No Wispr Flow database found. Looked in:\n" + paths.joined(separator: "\n")
        case .noTranscriptColumn(let hints):
            return "Found a Wispr database but no transcript text column. Tables: \(hints.joined(separator: ", "))"
        case .readFailed(let err):
            return "Could not read Wispr database: \(err.localizedDescription)"
        }
    }
}

@MainActor
final class WisprImporter {
    struct Report: Sendable {
        let topNGrams: [WisprNGram]
        let transcriptCount: Int
        let dbPath: String
    }

    private static let stopwords: Set<String> = [
        "the","a","an","of","to","and","is","it","in","on","at","by","for","with","this","that","these","those",
        "i","you","he","she","they","we","me","him","her","them","us","my","your","his","its","our","their",
        "be","been","being","am","are","was","were","do","does","did","done","doing","have","has","had","having",
        "but","or","not","no","so","if","then","than","as","just","too","very","also","up","down","out","in","over","under",
        "would","could","should","can","may","might","will","shall","yeah","ok","okay","like","know","mean","really","gonna","wanna","kinda","right","well","oh","um","uh"
    ]

    static func searchPaths() -> [URL] {
        let home = FileManager.default.homeDirectoryForCurrentUser
        let appSupport = home.appendingPathComponent("Library/Application Support", isDirectory: true)
        return [
            appSupport.appendingPathComponent("Wispr Flow", isDirectory: true),
            appSupport.appendingPathComponent("WisprFlow", isDirectory: true),
            appSupport.appendingPathComponent("Wispr", isDirectory: true)
        ]
    }

    static func discoverDatabase() throws -> URL {
        let candidates = searchPaths()
        for folder in candidates {
            guard FileManager.default.fileExists(atPath: folder.path) else { continue }
            if let enumerator = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: [.isRegularFileKey], options: [.skipsPackageDescendants]) {
                for case let url as URL in enumerator {
                    let ext = url.pathExtension.lowercased()
                    if ["sqlite","sqlite3","db"].contains(ext) {
                        return url
                    }
                }
            }
        }
        throw WisprImportError.databaseNotFound(searchedPaths: candidates.map { $0.path })
    }

    func runImport(days: Int = 30, topN: Int = 100) throws -> Report {
        let dbURL = try Self.discoverDatabase()
        let queue: DatabasePool
        do {
            var config = Configuration()
            config.readonly = true
            queue = try DatabasePool(path: dbURL.path, configuration: config)
        } catch {
            throw WisprImportError.readFailed(underlying: error)
        }

        let cutoff = Calendar.current.date(byAdding: .day, value: -days, to: Date())!
        let transcripts = try queue.read { db -> [String] in
            let tableNames = try String.fetchAll(db, sql: "SELECT name FROM sqlite_master WHERE type='table'")
            guard let (table, textCol, dateCol) = Self.pickTranscriptTable(db: db, tables: tableNames) else {
                throw WisprImportError.noTranscriptColumn(tableHints: tableNames)
            }
            let sql: String
            var args: StatementArguments = []
            if let dateCol {
                sql = "SELECT \(textCol) FROM \(table) WHERE \(dateCol) >= ?"
                args = [cutoff]
            } else {
                sql = "SELECT \(textCol) FROM \(table)"
            }
            return try String.fetchAll(db, sql: sql, arguments: args)
        }

        let ngrams = Self.topNGrams(from: transcripts, topN: topN)
        return Report(topNGrams: ngrams, transcriptCount: transcripts.count, dbPath: dbURL.path)
    }

    private static func pickTranscriptTable(db: Database, tables: [String]) -> (table: String, textCol: String, dateCol: String?)? {
        let textColumnHints = ["text", "transcript", "content", "body", "message", "asr", "result"]
        let dateColumnHints = ["createdAt", "created_at", "timestamp", "ts", "date", "time"]
        let preferTables = ["transcripts", "transcript", "history", "results", "messages"]
        let ordered = tables.sorted { lhs, rhs in
            let lp = preferTables.firstIndex(of: lhs.lowercased()) ?? Int.max
            let rp = preferTables.firstIndex(of: rhs.lowercased()) ?? Int.max
            return lp < rp
        }
        for table in ordered {
            guard let columns = try? db.columns(in: table) else { continue }
            let names = columns.map { $0.name }
            guard let textCol = names.first(where: { textColumnHints.contains($0.lowercased()) }) else { continue }
            let dateCol = names.first(where: { dateColumnHints.contains($0.lowercased()) })
            return (table, textCol, dateCol)
        }
        return nil
    }

    static func topNGrams(from transcripts: [String], topN: Int) -> [WisprNGram] {
        var unigrams: [String: Int] = [:]
        var bigrams: [String: Int] = [:]
        var trigrams: [String: Int] = [:]

        for transcript in transcripts {
            let tokens = tokenize(transcript)
            let kept = tokens.filter { !stopwords.contains($0) && $0.count > 1 }
            for w in kept { unigrams[w, default: 0] += 1 }
            if kept.count >= 2 {
                for i in 0..<(kept.count - 1) {
                    let key = kept[i] + " " + kept[i + 1]
                    bigrams[key, default: 0] += 1
                }
            }
            if kept.count >= 3 {
                for i in 0..<(kept.count - 2) {
                    let key = kept[i] + " " + kept[i + 1] + " " + kept[i + 2]
                    trigrams[key, default: 0] += 1
                }
            }
        }

        let combined: [WisprNGram] = unigrams.map { WisprNGram(text: $0.key, count: $0.value, order: 1) }
            + bigrams.map { WisprNGram(text: $0.key, count: $0.value, order: 2) }
            + trigrams.map { WisprNGram(text: $0.key, count: $0.value, order: 3) }
        let sorted = combined.sorted { lhs, rhs in
            if lhs.count != rhs.count { return lhs.count > rhs.count }
            return lhs.text < rhs.text
        }
        return Array(sorted.prefix(topN))
    }

    private static func tokenize(_ text: String) -> [String] {
        var tokens: [String] = []
        var buffer = ""
        for scalar in text.unicodeScalars {
            if CharacterSet.letters.contains(scalar) || scalar == "'" {
                buffer.unicodeScalars.append(scalar)
            } else {
                if !buffer.isEmpty {
                    tokens.append(buffer.lowercased())
                    buffer.removeAll(keepingCapacity: true)
                }
            }
        }
        if !buffer.isEmpty { tokens.append(buffer.lowercased()) }
        return tokens
    }
}

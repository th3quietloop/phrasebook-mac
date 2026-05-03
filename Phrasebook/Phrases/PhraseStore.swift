import Foundation
import GRDB
import Observation

@MainActor
@Observable
final class PhraseStore {
    static let shared = PhraseStore()

    private(set) var groups: [PhraseGroup] = []
    private(set) var phrases: [Phrase] = []
    private(set) var selectedGroupSlug: String = PhraseGroup.allSlug

    private let dbQueue: DatabaseQueue

    var visiblePhrases: [Phrase] {
        if selectedGroupSlug == PhraseGroup.allSlug {
            return phrases
        }
        guard let group = groups.first(where: { $0.slug == selectedGroupSlug }) else {
            return []
        }
        return phrases.filter { $0.groupId == group.id }
    }

    init(databaseURL: URL? = nil) {
        let url: URL
        if let databaseURL {
            url = databaseURL
        } else {
            let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            let folder = appSupport.appendingPathComponent("Phrasebook", isDirectory: true)
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            url = folder.appendingPathComponent("phrasebook.sqlite")
        }
        do {
            self.dbQueue = try DatabaseQueue(path: url.path)
            try Self.migrate(dbQueue)
            try seedIfEmpty()
            try reload()
        } catch {
            fatalError("Failed to open Phrasebook database: \(error)")
        }
    }

    private static func migrate(_ db: DatabaseQueue) throws {
        var migrator = DatabaseMigrator()
        migrator.registerMigration("v1") { db in
            try db.create(table: "phraseGroup") { t in
                t.autoIncrementedPrimaryKey("id")
                t.column("name", .text).notNull()
                t.column("slug", .text).notNull().unique()
                t.column("sortIndex", .integer).notNull().defaults(to: 0)
                t.column("isBuiltIn", .boolean).notNull().defaults(to: false)
                t.column("createdAt", .datetime).notNull()
            }
            try db.create(table: "phrase") { t in
                t.autoIncrementedPrimaryKey("id")
                t.column("groupId", .integer).notNull().references("phraseGroup", onDelete: .cascade)
                t.column("text", .text).notNull()
                t.column("label", .text)
                t.column("meaning", .text)
                t.column("romanization", .text)
                t.column("audioFilename", .text)
                t.column("sortIndex", .integer).notNull().defaults(to: 0)
                t.column("hotkeyName", .text)
                t.column("createdAt", .datetime).notNull()
                t.column("updatedAt", .datetime).notNull()
            }
        }
        try migrator.migrate(db)
    }

    private func seedIfEmpty() throws {
        try dbQueue.write { db in
            let groupCount = try PhraseGroup.fetchCount(db)
            guard groupCount == 0 else { return }
            let now = Date()
            var buaCom = PhraseGroup(id: nil, name: "Bữa Cơm", slug: PhraseGroup.buaComSlug, sortIndex: 0, isBuiltIn: true, createdAt: now)
            try buaCom.insert(db)
            var replies = PhraseGroup(id: nil, name: "Replies", slug: PhraseGroup.repliesSlug, sortIndex: 1, isBuiltIn: true, createdAt: now)
            try replies.insert(db)
            var wispr = PhraseGroup(id: nil, name: "From Wispr", slug: PhraseGroup.wisprSlug, sortIndex: 2, isBuiltIn: true, createdAt: now)
            try wispr.insert(db)

            for (index, seed) in BuaComSeed.entries.enumerated() {
                var phrase = Phrase(
                    id: nil,
                    groupId: buaCom.id!,
                    text: seed.vietnamese,
                    label: seed.vietnamese,
                    meaning: seed.english,
                    romanization: seed.romanization,
                    audioFilename: seed.audioFilename,
                    sortIndex: index,
                    hotkeyName: nil,
                    createdAt: now,
                    updatedAt: now
                )
                try phrase.insert(db)
            }

            let starterReplies: [(String, String)] = [
                ("On my way.", "On my way"),
                ("Be there in five.", "Five min"),
                ("Got it, thank you.", "Got it"),
                ("Can't talk right now, will message in a bit.", "Busy"),
                ("Yes please.", "Yes"),
                ("No thanks.", "No"),
                ("Hold on, baby is sleeping.", "Baby sleeping"),
                ("Sounds good.", "Sounds good")
            ]
            for (index, item) in starterReplies.enumerated() {
                var phrase = Phrase(
                    id: nil,
                    groupId: replies.id!,
                    text: item.0,
                    label: item.1,
                    meaning: nil,
                    romanization: nil,
                    audioFilename: nil,
                    sortIndex: index,
                    hotkeyName: nil,
                    createdAt: now,
                    updatedAt: now
                )
                try phrase.insert(db)
            }
        }
    }

    func reload() throws {
        let (groups, phrases) = try dbQueue.read { db -> ([PhraseGroup], [Phrase]) in
            let groups = try PhraseGroup.order(PhraseGroup.Columns.sortIndex).fetchAll(db)
            let phrases = try Phrase.order(Phrase.Columns.sortIndex).fetchAll(db)
            return (groups, phrases)
        }
        self.groups = groups
        self.phrases = phrases
    }

    func selectGroup(slug: String) {
        selectedGroupSlug = slug
    }

    func addPhrase(text: String, label: String?, groupSlug: String) throws {
        try dbQueue.write { db in
            guard let group = try PhraseGroup.filter(PhraseGroup.Columns.slug == groupSlug).fetchOne(db) else { return }
            let maxSort = try Int.fetchOne(db, sql: "SELECT COALESCE(MAX(sortIndex), -1) FROM phrase WHERE groupId = ?", arguments: [group.id]) ?? -1
            let now = Date()
            var phrase = Phrase(
                id: nil,
                groupId: group.id!,
                text: text,
                label: label,
                meaning: nil,
                romanization: nil,
                audioFilename: nil,
                sortIndex: maxSort + 1,
                hotkeyName: nil,
                createdAt: now,
                updatedAt: now
            )
            try phrase.insert(db)
        }
        try reload()
    }

    func updatePhrase(_ phrase: Phrase) throws {
        var updated = phrase
        updated.updatedAt = Date()
        try dbQueue.write { db in
            try updated.update(db)
        }
        try reload()
    }

    func deletePhrase(id: Int64) throws {
        _ = try dbQueue.write { db in
            try Phrase.deleteOne(db, key: id)
        }
        try reload()
    }

    func addGroup(name: String) throws {
        try dbQueue.write { db in
            let slug = name.lowercased().replacingOccurrences(of: " ", with: "-")
            let maxSort = try Int.fetchOne(db, sql: "SELECT COALESCE(MAX(sortIndex), -1) FROM phraseGroup") ?? -1
            var group = PhraseGroup(id: nil, name: name, slug: slug, sortIndex: maxSort + 1, isBuiltIn: false, createdAt: Date())
            try group.insert(db)
        }
        try reload()
    }

    func deleteGroup(id: Int64) throws {
        _ = try dbQueue.write { db in
            try PhraseGroup.deleteOne(db, key: id)
        }
        try reload()
    }

    func reorderPhrase(id: Int64, to newIndex: Int) throws {
        try dbQueue.write { db in
            guard var phrase = try Phrase.fetchOne(db, key: id) else { return }
            phrase.sortIndex = newIndex
            phrase.updatedAt = Date()
            try phrase.update(db)
        }
        try reload()
    }

    func importWisprPhrases(_ texts: [String]) throws {
        try dbQueue.write { db in
            guard let group = try PhraseGroup.filter(PhraseGroup.Columns.slug == PhraseGroup.wisprSlug).fetchOne(db) else { return }
            let baseSort = try Int.fetchOne(db, sql: "SELECT COALESCE(MAX(sortIndex), -1) FROM phrase WHERE groupId = ?", arguments: [group.id]) ?? -1
            let now = Date()
            for (offset, text) in texts.enumerated() {
                var phrase = Phrase(
                    id: nil,
                    groupId: group.id!,
                    text: text,
                    label: text,
                    meaning: nil,
                    romanization: nil,
                    audioFilename: nil,
                    sortIndex: baseSort + 1 + offset,
                    hotkeyName: nil,
                    createdAt: now,
                    updatedAt: now
                )
                try phrase.insert(db)
            }
        }
        try reload()
    }
}

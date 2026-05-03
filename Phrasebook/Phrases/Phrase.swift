import Foundation
import GRDB

struct Phrase: Identifiable, Hashable, Codable, Sendable, FetchableRecord, PersistableRecord {
    var id: Int64?
    var groupId: Int64
    var text: String
    var label: String?
    var meaning: String?
    var romanization: String?
    var audioFilename: String?
    var sortIndex: Int
    var hotkeyName: String?
    var createdAt: Date
    var updatedAt: Date

    static let databaseTableName = "phrase"

    enum Columns {
        static let id = Column("id")
        static let groupId = Column("groupId")
        static let text = Column("text")
        static let label = Column("label")
        static let meaning = Column("meaning")
        static let romanization = Column("romanization")
        static let audioFilename = Column("audioFilename")
        static let sortIndex = Column("sortIndex")
        static let hotkeyName = Column("hotkeyName")
        static let createdAt = Column("createdAt")
        static let updatedAt = Column("updatedAt")
    }

    mutating func didInsert(_ inserted: InsertionSuccess) {
        id = inserted.rowID
    }

    var displayLabel: String {
        if let label, !label.isEmpty { return label }
        return text
    }
}

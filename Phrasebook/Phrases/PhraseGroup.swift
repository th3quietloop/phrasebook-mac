import Foundation
import GRDB

struct PhraseGroup: Identifiable, Hashable, Codable, Sendable, FetchableRecord, PersistableRecord {
    var id: Int64?
    var name: String
    var slug: String
    var sortIndex: Int
    var isBuiltIn: Bool
    var createdAt: Date

    static let databaseTableName = "phraseGroup"

    enum Columns {
        static let id = Column("id")
        static let name = Column("name")
        static let slug = Column("slug")
        static let sortIndex = Column("sortIndex")
        static let isBuiltIn = Column("isBuiltIn")
        static let createdAt = Column("createdAt")
    }

    mutating func didInsert(_ inserted: InsertionSuccess) {
        id = inserted.rowID
    }

    static let allSlug = "all"
    static let wisprSlug = "from-wispr"
    static let buaComSlug = "bua-com"
    static let repliesSlug = "replies"
}

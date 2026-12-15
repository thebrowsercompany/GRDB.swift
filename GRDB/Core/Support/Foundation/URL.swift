import Foundation

#if os(Windows)
// TODO: Convert the URLs stored on Windows to the plain format, then delete this branch.
// Windows profiles store URLs as JSON strings: GRDB had no `URL` support on Windows before 7.10, so its Codable
// fallback wrote them. Writing still goes through that fallback. Reading also accepts the plain text that GRDB
// writes on other platforms.
extension URL: DatabaseValueConvertible {
    public static func fromDatabaseValue(_ dbValue: DatabaseValue) -> Self? {
        guard let string = String.fromDatabaseValue(dbValue) else { return nil }
        return (try? JSONDecoder().decode(URL.self, from: Data(string.utf8))) ?? URL(string: string)
    }
}
#else
/// NSURL stores its absoluteString in the database.
extension NSURL: DatabaseValueConvertible {
    
    /// Returns a TEXT database value containing the absolute URL.
    public var databaseValue: DatabaseValue {
        #if !canImport(Darwin)
            absoluteString.databaseValue
        #else
            absoluteString?.databaseValue ?? .null
        #endif
    }
    
    public static func fromDatabaseValue(_ dbValue: DatabaseValue) -> Self? {
        guard let string = String.fromDatabaseValue(dbValue) else {
            return nil
        }
        return cast(URL(string: string))
    }
}

/// URL stores its absoluteString in the database.
extension URL: DatabaseValueConvertible { }
#endif

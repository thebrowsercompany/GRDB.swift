import Foundation

#if os(Windows)
// TODO: Convert the URLs stored on Windows to the plain format, then delete this branch.
// Windows profiles store URLs as JSON strings: GRDB had no `URL` support on Windows before 7.10, so its Codable
// fallback wrote them.
//
// `URL` has no database conversion on Windows. Code that hands a URL to GRDB directly does not compile, and has to
// choose a stored format with a type of its own. The compiler cannot reject a URL property of a Codable record: the
// record coder stores it in the JSON format, reads both formats, and reports it here.

/// A URL property of a Codable record that has no stored format of its own.
public enum UntaggedURLProperty {
    /// Called each time a record coder stores or loads such a property, with the file name of the database (nil
    /// outside a database access), the record type and the column. Set it once, before any database is opened.
    public nonisolated(unsafe) static var reportHandler:
        (@Sendable (_ database: String?, _ record: String, _ column: String) -> Void)?

    static func report(record: Any.Type, column: String) {
        assertionFailure("\(record).\(column) is a URL property without a stored format.")
        // The file name only: the path contains the directory of the user's profile.
        let database = SchedulingWatchdog.current?.allowedDatabases.first
            .map { URL(fileURLWithPath: $0.path).lastPathComponent }
        reportHandler?(database, "\(record)", column)
    }

    /// The conversion that `URL` itself had on Windows: writes the JSON format, reads both formats.
    struct StoredURL: DatabaseValueConvertible {
        var url: URL

        var databaseValue: DatabaseValue {
            guard let data = try? JSONEncoder().encode(url) else { return url.absoluteString.databaseValue }
            return String(decoding: data, as: UTF8.self).databaseValue
        }

        static func fromDatabaseValue(_ dbValue: DatabaseValue) -> Self? {
            guard let string = String.fromDatabaseValue(dbValue) else { return nil }
            let url = (try? JSONDecoder().decode(URL.self, from: Data(string.utf8))) ?? URL(string: string)
            return url.map { Self(url: $0) }
        }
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

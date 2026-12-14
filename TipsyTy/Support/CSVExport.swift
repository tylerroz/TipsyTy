import CoreTransferable
import Foundation
import UniformTypeIdentifiers

/// All logged days as a CSV file (date,drinks,blackout,note), shareable through `ShareLink`.
struct CSVExport: Transferable {
    struct Row: Equatable {
        let dayKey: String
        let drinks: Int
        var blackout = false
        let note: String?
    }

    let rows: [Row]

    var csv: String {
        let lines = rows.sorted { $0.dayKey < $1.dayKey }.map { row in
            "\(row.dayKey),\(row.drinks),\(row.blackout ? "yes" : ""),\(Self.escape(row.note ?? ""))"
        }
        return (["date,drinks,blackout,note"] + lines).joined(separator: "\n") + "\n"
    }

    /// Quotes a field if it contains a comma, quote or line break.
    static func escape(_ field: String) -> String {
        guard field.contains(where: { $0 == "," || $0 == "\"" || $0.isNewline }) else { return field }
        return "\"" + field.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .commaSeparatedText) { export in
            let url = FileManager.default.temporaryDirectory.appending(path: "TipsyTy-export.csv")
            try export.csv.write(to: url, atomically: true, encoding: .utf8)
            return SentTransferredFile(url)
        }
    }
}

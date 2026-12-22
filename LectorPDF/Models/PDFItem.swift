import Foundation

struct PDFItem: Identifiable, Codable, Hashable {
    let id: UUID
    var title: String
    /// Nombre del archivo dentro de Documents/PDFs
    let fileName: String
    var pageCount: Int
    var lastPageIndex: Int
    var fileSizeBytes: Int64
    var addedAt: Date
    var lastOpenedAt: Date
    /// Índices de páginas (0-based) guardados como marcadores
    var bookmarks: [Int]

    var progress: Double {
        guard pageCount > 0 else { return 0 }
        return min(max(Double(lastPageIndex + 1) / Double(pageCount), 0), 1)
    }

    var formattedSize: String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB, .useMB, .useGB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: fileSizeBytes)
    }

    var fileURL: URL {
        LibraryViewModel.pdfsDirectory.appendingPathComponent(fileName)
    }
}

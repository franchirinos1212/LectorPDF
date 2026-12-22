import Foundation
import PDFKit
import SwiftUI

@MainActor
final class LibraryViewModel: ObservableObject {
    @Published var items: [PDFItem] = []
    @Published var activeItem: PDFItem?
    @Published var errorMessage: String?
    @Published var settings: ReaderSettings = ReaderSettings() {
        didSet { saveSettings() }
    }

    private let itemsStorageKey = "lector_pdf_items_v1"
    private let settingsStorageKey = "lector_pdf_settings_v1"

    nonisolated static var pdfsDirectory: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("PDFs", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    init() {
        loadSettings()
        loadItems()
    }

    // MARK: - Importación

    func importPDFs(from urls: [URL]) {
        for url in urls {
            importSinglePDF(from: url, openImmediately: urls.count == 1)
        }
    }

    func handleIncomingURL(_ url: URL) {
        guard url.pathExtension.lowercased() == "pdf" else { return }
        importSinglePDF(from: url, openImmediately: true)
    }

    private func importSinglePDF(from sourceURL: URL, openImmediately: Bool) {
        let needsAccess = sourceURL.startAccessingSecurityScopedResource()
        defer {
            if needsAccess {
                sourceURL.stopAccessingSecurityScopedResource()
            }
        }

        let cleanName = sourceURL.deletingPathExtension().lastPathComponent
        let uniqueFileName = "\(UUID().uuidString).pdf"
        let destinationURL = Self.pdfsDirectory.appendingPathComponent(uniqueFileName)

        do {
            try FileManager.default.copyItem(at: sourceURL, to: destinationURL)
            let attrs = try FileManager.default.attributesOfItem(atPath: destinationURL.path)
            let size = (attrs[.size] as? NSNumber)?.int64Value ?? 0
            let pageCount = PDFDocument(url: destinationURL)?.pageCount ?? 0

            let newItem = PDFItem(
                id: UUID(),
                title: cleanName.isEmpty ? "Documento PDF" : cleanName,
                fileName: uniqueFileName,
                pageCount: pageCount,
                lastPageIndex: 0,
                fileSizeBytes: size,
                addedAt: Date(),
                lastOpenedAt: Date(),
                bookmarks: []
            )

            items.insert(newItem, at: 0)
            saveItems()

            if openImmediately {
                activeItem = newItem
            }
        } catch {
            errorMessage = "No se pudo importar \"\(sourceURL.lastPathComponent)\": \(error.localizedDescription)"
        }
    }

    // MARK: - Operaciones sobre la biblioteca

    func open(_ item: PDFItem) {
        if let index = items.firstIndex(where: { $0.id == item.id }) {
            items[index].lastOpenedAt = Date()
            let updated = items[index]
            saveItems()
            activeItem = updated
        } else {
            activeItem = item
        }
    }

    func updateLastPage(for itemID: UUID, pageIndex: Int, pageCount: Int) {
        guard let index = items.firstIndex(where: { $0.id == itemID }) else { return }
        if items[index].lastPageIndex != pageIndex || items[index].pageCount != pageCount {
            items[index].lastPageIndex = pageIndex
            items[index].pageCount = pageCount
            items[index].lastOpenedAt = Date()
            saveItems()
        }
    }

    func toggleBookmark(for itemID: UUID, pageIndex: Int) {
        guard let index = items.firstIndex(where: { $0.id == itemID }) else { return }
        if let existing = items[index].bookmarks.firstIndex(of: pageIndex) {
            items[index].bookmarks.remove(at: existing)
        } else {
            items[index].bookmarks.append(pageIndex)
            items[index].bookmarks.sort()
        }
        saveItems()
    }

    func isBookmarked(itemID: UUID, pageIndex: Int) -> Bool {
        items.first(where: { $0.id == itemID })?.bookmarks.contains(pageIndex) ?? false
    }

    func bookmarks(for itemID: UUID) -> [Int] {
        items.first(where: { $0.id == itemID })?.bookmarks ?? []
    }

    func rename(itemID: UUID, newTitle: String) {
        let trimmed = newTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let index = items.firstIndex(where: { $0.id == itemID }) else { return }
        items[index].title = trimmed
        saveItems()
    }

    func delete(_ item: PDFItem) {
        try? FileManager.default.removeItem(at: item.fileURL)
        items.removeAll { $0.id == item.id }
        if activeItem?.id == item.id {
            activeItem = nil
        }
        saveItems()
    }

    // MARK: - Persistencia

    private func saveItems() {
        if let data = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(data, forKey: itemsStorageKey)
        }
    }

    private func loadItems() {
        guard let data = UserDefaults.standard.data(forKey: itemsStorageKey),
              let decoded = try? JSONDecoder().decode([PDFItem].self, from: data) else {
            items = []
            return
        }
        // Filtrar cualquier entrada cuyo archivo ya no exista en disco
        items = decoded.filter { FileManager.default.fileExists(atPath: $0.fileURL.path) }
            .sorted { $0.lastOpenedAt > $1.lastOpenedAt }
    }

    private func saveSettings() {
        if let data = try? JSONEncoder().encode(settings) {
            UserDefaults.standard.set(data, forKey: settingsStorageKey)
        }
    }

    private func loadSettings() {
        guard let data = UserDefaults.standard.data(forKey: settingsStorageKey),
              let decoded = try? JSONDecoder().decode(ReaderSettings.self, from: data) else {
            settings = ReaderSettings()
            return
        }
        settings = decoded
    }
}

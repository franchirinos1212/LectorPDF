import PDFKit
import SwiftUI
import UniformTypeIdentifiers

struct LibraryView: View {
    @EnvironmentObject private var library: LibraryViewModel

    @State private var searchText = ""
    @State private var isImporting = false
    @State private var itemToRename: PDFItem?
    @State private var renameText = ""
    @State private var itemToDelete: PDFItem?

    private var filteredItems: [PDFItem] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return library.items }
        return library.items.filter { $0.title.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        NavigationStack {
            Group {
                if library.items.isEmpty {
                    emptyStateView
                } else if filteredItems.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                } else {
                    libraryListView
                }
            }
            .navigationTitle("Lector PDF")
            .searchable(text: $searchText, prompt: "Buscar documentos")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isImporting = true
                    } label: {
                        Label("Importar PDF", systemImage: "plus")
                    }
                }
            }
            .fileImporter(
                isPresented: $isImporting,
                allowedContentTypes: [.pdf],
                allowsMultipleSelection: true
            ) { result in
                switch result {
                case .success(let urls):
                    library.importPDFs(from: urls)
                case .failure(let error):
                    library.errorMessage = "Error al seleccionar archivo: \(error.localizedDescription)"
                }
            }
            .fullScreenCover(item: $library.activeItem) { item in
                PDFReaderView(item: item)
                    .environmentObject(library)
            }
            .alert("Renombrar documento", isPresented: Binding(
                get: { itemToRename != nil },
                set: { if !$0 { itemToRename = nil } }
            )) {
                TextField("Nombre", text: $renameText)
                Button("Cancelar", role: .cancel) { itemToRename = nil }
                Button("Guardar") {
                    if let item = itemToRename {
                        library.rename(itemID: item.id, newTitle: renameText)
                    }
                    itemToRename = nil
                }
            }
            .confirmationDialog(
                "¿Eliminar \"\(itemToDelete?.title ?? "")\"?",
                isPresented: Binding(
                    get: { itemToDelete != nil },
                    set: { if !$0 { itemToDelete = nil } }
                ),
                titleVisibility: .visible
            ) {
                Button("Eliminar", role: .destructive) {
                    if let item = itemToDelete {
                        library.delete(item)
                    }
                    itemToDelete = nil
                }
                Button("Cancelar", role: .cancel) { itemToDelete = nil }
            }
            .alert("Aviso", isPresented: Binding(
                get: { library.errorMessage != nil },
                set: { if !$0 { library.errorMessage = nil } }
            )) {
                Button("Aceptar", role: .cancel) { library.errorMessage = nil }
            } message: {
                Text(library.errorMessage ?? "")
            }
        }
    }

    private var emptyStateView: some View {
        ContentUnavailableView {
            Label("Sin documentos", systemImage: "doc.text.magnifyingglass")
        } description: {
            Text("Importa un archivo PDF desde Archivos o ábrelo desde Mail, WhatsApp o Safari.")
        } actions: {
            Button {
                isImporting = true
            } label: {
                Label("Importar PDF", systemImage: "folder.badge.plus")
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private var libraryListView: some View {
        List {
            ForEach(filteredItems) { item in
                Button {
                    library.open(item)
                } label: {
                    PDFRowView(item: item)
                }
                .buttonStyle(.plain)
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                    Button(role: .destructive) {
                        itemToDelete = item
                    } label: {
                        Label("Eliminar", systemImage: "trash")
                    }

                    Button {
                        itemToRename = item
                        renameText = item.title
                    } label: {
                        Label("Renombrar", systemImage: "pencil")
                    }
                    .tint(.orange)
                }
                .contextMenu {
                    Button {
                        library.open(item)
                    } label: {
                        Label("Abrir", systemImage: "book")
                    }

                    ShareLink(item: item.fileURL) {
                        Label("Compartir", systemImage: "square.and.arrow.up")
                    }

                    Button {
                        itemToRename = item
                        renameText = item.title
                    } label: {
                        Label("Renombrar", systemImage: "pencil")
                    }

                    Divider()

                    Button(role: .destructive) {
                        itemToDelete = item
                    } label: {
                        Label("Eliminar", systemImage: "trash")
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }
}

private struct PDFRowView: View {
    let item: PDFItem
    @State private var thumbnail: UIImage?

    var body: some View {
        HStack(spacing: 14) {
            Group {
                if let thumbnail {
                    Image(uiImage: thumbnail)
                        .resizable()
                        .scaledToFill()
                } else {
                    ZStack {
                        Color(.secondarySystemBackground)
                        Image(systemName: "doc.richtext")
                            .font(.title2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .frame(width: 54, height: 72)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.primary.opacity(0.08), lineWidth: 1)
            )

            VStack(alignment: .leading, spacing: 6) {
                Text(item.title)
                    .font(.headline)
                    .lineLimit(2)

                HStack(spacing: 8) {
                    Text("\(item.pageCount) págs.")
                    Text("•")
                    Text(item.formattedSize)
                    if !item.bookmarks.isEmpty {
                        Text("•")
                        Label("\(item.bookmarks.count)", systemImage: "bookmark.fill")
                            .foregroundStyle(.orange)
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)

                if item.pageCount > 0 {
                    HStack(spacing: 8) {
                        ProgressView(value: item.progress)
                            .tint(.accentColor)
                        Text("Pág. \(item.lastPageIndex + 1)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                }
            }
        }
        .padding(.vertical, 4)
        .task(id: item.id) {
            guard thumbnail == nil else { return }
            let url = item.fileURL
            let generated = await Task.detached(priority: .utility) { () -> UIImage? in
                guard let doc = PDFDocument(url: url), let page = doc.page(at: 0) else {
                    return nil
                }
                return page.thumbnail(of: CGSize(width: 120, height: 160), for: .cropBox)
            }.value
            thumbnail = generated
        }
    }
}

import PDFKit
import SwiftUI

struct OutlineBookmarksView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var library: LibraryViewModel

    let document: PDFDocument
    let itemID: UUID
    let currentPageIndex: Int
    let onSelectPage: (Int) -> Void

    enum Tab: String, CaseIterable, Identifiable {
        case outline = "Índice"
        case thumbnails = "Miniaturas"
        case bookmarks = "Marcadores"

        var id: String { rawValue }
    }

    @State private var selectedTab: Tab = .thumbnails

    private var outlineEntries: [OutlineEntry] {
        guard let root = document.outlineRoot else { return [] }
        var result: [OutlineEntry] = []
        collectOutline(root, level: 0, into: &result)
        return result
    }

    private var bookmarks: [Int] {
        library.bookmarks(for: itemID)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Sección", selection: $selectedTab) {
                    ForEach(Tab.allCases) { tab in
                        Text(tab.rawValue).tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .padding()

                Group {
                    switch selectedTab {
                    case .outline:
                        outlineList
                    case .thumbnails:
                        thumbnailsGrid
                    case .bookmarks:
                        bookmarksList
                    }
                }
            }
            .navigationTitle("Navegación")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cerrar") { dismiss() }
                }
            }
            .onAppear {
                if !outlineEntries.isEmpty {
                    selectedTab = .outline
                }
            }
        }
    }

    // MARK: - Índice

    private var outlineList: some View {
        Group {
            if outlineEntries.isEmpty {
                ContentUnavailableView(
                    "Sin índice",
                    systemImage: "list.bullet.rectangle",
                    description: Text("Este documento PDF no incluye una tabla de contenidos.")
                )
            } else {
                List(outlineEntries) { entry in
                    Button {
                        onSelectPage(entry.pageIndex)
                    } label: {
                        HStack {
                            Text(entry.title)
                                .padding(.leading, CGFloat(entry.level) * 16)
                                .font(entry.level == 0 ? .body.weight(.semibold) : .body)
                                .foregroundStyle(.primary)
                            Spacer()
                            Text("\(entry.pageIndex + 1)")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .listStyle(.plain)
            }
        }
    }

    // MARK: - Miniaturas

    private var thumbnailsGrid: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 95), spacing: 14)], spacing: 18) {
                ForEach(0..<document.pageCount, id: \.self) { index in
                    Button {
                        onSelectPage(index)
                    } label: {
                        ThumbnailCell(
                            document: document,
                            pageIndex: index,
                            isCurrent: index == currentPageIndex,
                            isBookmarked: bookmarks.contains(index)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding()
        }
    }

    // MARK: - Marcadores

    private var bookmarksList: some View {
        Group {
            if bookmarks.isEmpty {
                ContentUnavailableView(
                    "Sin marcadores",
                    systemImage: "bookmark",
                    description: Text("Toca el ícono de marcador en la esquina superior derecha mientras lees.")
                )
            } else {
                List {
                    ForEach(bookmarks, id: \.self) { pageIndex in
                        Button {
                            onSelectPage(pageIndex)
                        } label: {
                            HStack {
                                Image(systemName: "bookmark.fill")
                                    .foregroundStyle(.orange)
                                Text("Página \(pageIndex + 1)")
                                    .foregroundStyle(.primary)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .foregroundStyle(.tertiary)
                            }
                        }
                        .swipeActions {
                            Button(role: .destructive) {
                                library.toggleBookmark(for: itemID, pageIndex: pageIndex)
                            } label: {
                                Label("Quitar", systemImage: "bookmark.slash")
                            }
                        }
                    }
                }
                .listStyle(.plain)
            }
        }
    }

    private func collectOutline(_ outline: PDFOutline, level: Int, into result: inout [OutlineEntry]) {
        for index in 0..<outline.numberOfChildren {
            guard let child = outline.child(at: index) else { continue }
            if let page = child.destination?.page {
                let pageIndex = document.index(for: page)
                let title = (child.label?.trimmingCharacters(in: .whitespacesAndNewlines)).flatMap { $0.isEmpty ? nil : $0 } ?? "Sección \(pageIndex + 1)"
                result.append(OutlineEntry(title: title, pageIndex: pageIndex, level: level))
            }
            collectOutline(child, level: level + 1, into: &result)
        }
    }
}

private struct OutlineEntry: Identifiable {
    let id = UUID()
    let title: String
    let pageIndex: Int
    let level: Int
}

private struct ThumbnailCell: View {
    let document: PDFDocument
    let pageIndex: Int
    let isCurrent: Bool
    let isBookmarked: Bool

    @State private var image: UIImage?

    var body: some View {
        VStack(spacing: 6) {
            ZStack(alignment: .topTrailing) {
                Group {
                    if let image {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                    } else {
                        Rectangle()
                            .fill(Color(.secondarySystemBackground))
                            .aspectRatio(0.72, contentMode: .fit)
                    }
                }
                .frame(height: 130)
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(isCurrent ? Color.accentColor : Color.primary.opacity(0.12), lineWidth: isCurrent ? 2.5 : 1)
                )

                if isBookmarked {
                    Image(systemName: "bookmark.fill")
                        .font(.caption)
                        .foregroundStyle(.orange)
                        .padding(5)
                }
            }

            Text("\(pageIndex + 1)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(isCurrent ? Color.accentColor : .secondary)
        }
        .task(id: pageIndex) {
            guard image == nil else { return }
            guard let page = document.page(at: pageIndex) else { return }
            image = page.thumbnail(of: CGSize(width: 180, height: 240), for: .cropBox)
        }
    }
}

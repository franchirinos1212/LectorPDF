import PDFKit
import SwiftUI

struct PDFReaderView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var library: LibraryViewModel

    let item: PDFItem

    @State private var document: PDFDocument?
    @State private var currentPageIndex: Int
    @State private var targetPageIndex: Int?
    @State private var showControls = true

    // Hojas modales
    @State private var showOutlineSheet = false
    @State private var showSettingsSheet = false
    @State private var showSearchBar = false

    // Búsqueda
    @State private var searchQuery = ""
    @State private var searchResults: [PDFSelection] = []
    @State private var currentSearchIndex: Int?

    // Deslizador de página
    @State private var sliderValue: Double

    init(item: PDFItem) {
        self.item = item
        _currentPageIndex = State(initialValue: item.lastPageIndex)
        _sliderValue = State(initialValue: Double(item.lastPageIndex))
    }

    private var pageCount: Int {
        document?.pageCount ?? item.pageCount
    }

    private var isCurrentPageBookmarked: Bool {
        library.isBookmarked(itemID: item.id, pageIndex: currentPageIndex)
    }

    var body: some View {
        ZStack {
            readerBackground
                .ignoresSafeArea()

            if let document {
                PDFKitRepresentedView(
                    document: document,
                    initialPageIndex: item.lastPageIndex,
                    settings: library.settings,
                    currentPageIndex: $currentPageIndex,
                    targetPageIndex: $targetPageIndex,
                    searchResults: searchResults,
                    currentSearchIndex: currentSearchIndex
                ) {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        showControls.toggle()
                    }
                }
                .modifier(ReadingThemeModifier(theme: library.settings.theme))
                .ignoresSafeArea(edges: .bottom)
            } else {
                ProgressView("Cargando PDF...")
            }

            // Controles superpuestos (barra superior e inferior)
            if showControls {
                VStack(spacing: 0) {
                    topBar
                    if showSearchBar {
                        searchBarView
                    }
                    Spacer()
                    bottomBar
                }
                .transition(.opacity)
            }
        }
        .statusBarHidden(!showControls)
        .onAppear {
            loadDocument()
            UIApplication.shared.isIdleTimerDisabled = library.settings.keepScreenAwake
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            library.updateLastPage(for: item.id, pageIndex: currentPageIndex, pageCount: pageCount)
        }
        .onChange(of: currentPageIndex) { _, newValue in
            sliderValue = Double(newValue)
            library.updateLastPage(for: item.id, pageIndex: newValue, pageCount: pageCount)
        }
        .onChange(of: library.settings.keepScreenAwake) { _, keepAwake in
            UIApplication.shared.isIdleTimerDisabled = keepAwake
        }
        .sheet(isPresented: $showOutlineSheet) {
            if let document {
                OutlineBookmarksView(
                    document: document,
                    itemID: item.id,
                    currentPageIndex: currentPageIndex
                ) { selectedPage in
                    targetPageIndex = selectedPage
                    showOutlineSheet = false
                }
                .environmentObject(library)
            }
        }
        .sheet(isPresented: $showSettingsSheet) {
            ReaderSettingsSheet(settings: $library.settings)
                .presentationDetents([.medium])
        }
    }

    private var readerBackground: Color {
        switch library.settings.theme {
        case .normal: return Color(.systemGroupedBackground)
        case .sepia: return Color(red: 0.94, green: 0.90, blue: 0.80)
        case .dark: return Color.black
        }
    }

    // MARK: - Barra superior

    private var topBar: some View {
        HStack(spacing: 12) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.backward")
                    .font(.headline)
                    .frame(width: 34, height: 34)
            }

            Text(item.title)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)

            Button {
                withAnimation {
                    showSearchBar.toggle()
                    if !showSearchBar {
                        clearSearch()
                    }
                }
            } label: {
                Image(systemName: "magnifyingglass")
                    .frame(width: 32, height: 32)
            }

            Button {
                library.toggleBookmark(for: item.id, pageIndex: currentPageIndex)
            } label: {
                Image(systemName: isCurrentPageBookmarked ? "bookmark.fill" : "bookmark")
                    .foregroundStyle(isCurrentPageBookmarked ? .orange : .primary)
                    .frame(width: 32, height: 32)
            }

            ShareLink(item: item.fileURL) {
                Image(systemName: "square.and.arrow.up")
                    .frame(width: 32, height: 32)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial)
    }

    // MARK: - Barra de búsqueda

    private var searchBarView: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)

            TextField("Buscar en el documento...", text: $searchQuery)
                .textFieldStyle(.plain)
                .submitLabel(.search)
                .onSubmit { performSearch() }

            if !searchResults.isEmpty, let index = currentSearchIndex {
                Text("\(index + 1)/\(searchResults.count)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()

                Button {
                    moveSearchResult(by: -1)
                } label: {
                    Image(systemName: "chevron.up")
                }

                Button {
                    moveSearchResult(by: 1)
                } label: {
                    Image(systemName: "chevron.down")
                }
            }

            if !searchQuery.isEmpty {
                Button {
                    clearSearch()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.regularMaterial)
    }

    // MARK: - Barra inferior

    private var bottomBar: some View {
        VStack(spacing: 10) {
            if pageCount > 1 {
                HStack(spacing: 12) {
                    Text("\(currentPageIndex + 1)")
                        .font(.caption.monospacedDigit())
                        .frame(minWidth: 28, alignment: .trailing)

                    Slider(
                        value: $sliderValue,
                        in: 0...Double(max(pageCount - 1, 1)),
                        step: 1
                    ) { editing in
                        if !editing {
                            targetPageIndex = Int(sliderValue)
                        }
                    }

                    Text("\(pageCount)")
                        .font(.caption.monospacedDigit())
                        .frame(minWidth: 28, alignment: .leading)
                }
            }

            HStack {
                Button {
                    showOutlineSheet = true
                } label: {
                    Label("Índice", systemImage: "list.bullet")
                }

                Spacer()

                Text("Página \(currentPageIndex + 1) de \(max(pageCount, 1))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()

                Spacer()

                Button {
                    showSettingsSheet = true
                } label: {
                    Label("Ajustes", systemImage: "textformat.size")
                }
            }
            .font(.subheadline)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
    }

    // MARK: - Utilidades

    private func loadDocument() {
        document = PDFDocument(url: item.fileURL)
    }

    private func performSearch() {
        guard let document else { return }
        let trimmed = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            clearSearch()
            return
        }
        let matches = document.findString(trimmed, withOptions: [.caseInsensitive, .diacriticInsensitive])
        searchResults = matches
        currentSearchIndex = matches.isEmpty ? nil : 0
    }

    private func moveSearchResult(by delta: Int) {
        guard !searchResults.isEmpty, let index = currentSearchIndex else { return }
        let next = (index + delta + searchResults.count) % searchResults.count
        currentSearchIndex = next
    }

    private func clearSearch() {
        searchQuery = ""
        searchResults = []
        currentSearchIndex = nil
    }
}

private struct ReadingThemeModifier: ViewModifier {
    let theme: ReadingTheme

    func body(content: Content) -> some View {
        switch theme {
        case .normal:
            content
        case .sepia:
            content
                .colorMultiply(Color(red: 0.96, green: 0.91, blue: 0.80))
        case .dark:
            content
                .colorInvert()
        }
    }
}

private struct ReaderSettingsSheet: View {
    @Binding var settings: ReaderSettings
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Apariencia") {
                    Picker("Tema de lectura", selection: $settings.theme) {
                        ForEach(ReadingTheme.allCases) { theme in
                            Text(theme.label).tag(theme)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("Modo de desplazamiento") {
                    Picker("Diseño", selection: $settings.scrollMode) {
                        ForEach(ScrollMode.allCases) { mode in
                            Text(mode.label).tag(mode)
                        }
                    }
                }

                Section("Energía") {
                    Toggle("Mantener pantalla encendida", isOn: $settings.keepScreenAwake)
                }
            }
            .navigationTitle("Ajustes de lectura")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Listo") { dismiss() }
                }
            }
        }
    }
}

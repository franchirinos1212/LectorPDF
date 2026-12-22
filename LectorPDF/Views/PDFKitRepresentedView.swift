import PDFKit
import SwiftUI

struct PDFKitRepresentedView: UIViewRepresentable {
    let document: PDFDocument
    let initialPageIndex: Int
    let settings: ReaderSettings
    @Binding var currentPageIndex: Int
    @Binding var targetPageIndex: Int?
    let searchResults: [PDFSelection]
    let currentSearchIndex: Int?
    let onTap: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.document = document
        pdfView.autoScales = true
        pdfView.displayMode = settings.scrollMode.displayMode
        pdfView.displayDirection = settings.scrollMode.displayDirection
        pdfView.usePageViewController(settings.scrollMode == .horizontalPaged, withViewOptions: nil)
        pdfView.backgroundColor = backgroundColor(for: settings.theme)

        if let initialPage = document.page(at: max(0, min(initialPageIndex, document.pageCount - 1))) {
            pdfView.go(to: initialPage)
        }

        let tapGesture = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleTap))
        tapGesture.delegate = context.coordinator
        tapGesture.cancelsTouchesInView = false
        pdfView.addGestureRecognizer(tapGesture)

        NotificationCenter.default.addObserver(
            context.coordinator,
            selector: #selector(Coordinator.pageChanged(_:)),
            name: Notification.Name.PDFViewPageChanged,
            object: pdfView
        )

        context.coordinator.pdfView = pdfView
        return pdfView
    }

    func updateUIView(_ pdfView: PDFView, context: Context) {
        context.coordinator.parent = self

        if pdfView.document !== document {
            pdfView.document = document
        }

        if pdfView.displayMode != settings.scrollMode.displayMode ||
            pdfView.displayDirection != settings.scrollMode.displayDirection {
            pdfView.displayMode = settings.scrollMode.displayMode
            pdfView.displayDirection = settings.scrollMode.displayDirection
            pdfView.usePageViewController(settings.scrollMode == .horizontalPaged, withViewOptions: nil)
            pdfView.autoScales = true
        }

        pdfView.backgroundColor = backgroundColor(for: settings.theme)

        if let target = targetPageIndex,
           target >= 0,
           target < document.pageCount,
           let page = document.page(at: target) {
            pdfView.go(to: page)
            DispatchQueue.main.async {
                self.targetPageIndex = nil
            }
        }

        // Resaltar resultados de búsqueda
        pdfView.highlightedSelections = searchResults.isEmpty ? nil : searchResults
        if let index = currentSearchIndex, index >= 0, index < searchResults.count {
            let selection = searchResults[index]
            if context.coordinator.lastSelection !== selection {
                context.coordinator.lastSelection = selection
                pdfView.setCurrentSelection(selection, animate: true)
                pdfView.go(to: selection)
            }
        } else if context.coordinator.lastSelection != nil {
            context.coordinator.lastSelection = nil
            pdfView.clearSelection()
        }
    }

    static func dismantleUIView(_ uiView: PDFView, coordinator: Coordinator) {
        NotificationCenter.default.removeObserver(coordinator)
    }

    private func backgroundColor(for theme: ReadingTheme) -> UIColor {
        switch theme {
        case .normal: return UIColor.systemGroupedBackground
        case .sepia: return UIColor(red: 0.94, green: 0.90, blue: 0.80, alpha: 1.0)
        case .dark: return UIColor.black
        }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var parent: PDFKitRepresentedView
        weak var pdfView: PDFView?
        weak var lastSelection: PDFSelection?

        init(_ parent: PDFKitRepresentedView) {
            self.parent = parent
        }

        @objc func pageChanged(_ notification: Notification) {
            guard let pdfView = pdfView,
                  let currentPage = pdfView.currentPage,
                  let document = pdfView.document else { return }
            let index = document.index(for: currentPage)
            DispatchQueue.main.async {
                if self.parent.currentPageIndex != index {
                    self.parent.currentPageIndex = index
                }
            }
        }

        @objc func handleTap(_ gesture: UITapGestureRecognizer) {
            guard gesture.state == .ended else { return }
            parent.onTap()
        }

        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
        ) -> Bool {
            true
        }
    }
}

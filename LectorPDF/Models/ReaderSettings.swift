import Foundation
import PDFKit

enum ReadingTheme: String, CaseIterable, Identifiable, Codable {
    case normal
    case sepia
    case dark

    var id: String { rawValue }

    var label: String {
        switch self {
        case .normal: return "Normal"
        case .sepia: return "Sepia"
        case .dark: return "Nocturno"
        }
    }
}

enum ScrollMode: String, CaseIterable, Identifiable, Codable {
    case verticalContinuous
    case horizontalPaged
    case twoPages

    var id: String { rawValue }

    var label: String {
        switch self {
        case .verticalContinuous: return "Desplazamiento vertical"
        case .horizontalPaged: return "Página por página"
        case .twoPages: return "Dos páginas"
        }
    }

    var displayMode: PDFDisplayMode {
        switch self {
        case .verticalContinuous: return .singlePageContinuous
        case .horizontalPaged: return .singlePage
        case .twoPages: return .twoUpContinuous
        }
    }

    var displayDirection: PDFDisplayDirection {
        switch self {
        case .verticalContinuous: return .vertical
        case .horizontalPaged: return .horizontal
        case .twoPages: return .vertical
        }
    }
}

struct ReaderSettings: Codable, Equatable {
    var theme: ReadingTheme = .normal
    var scrollMode: ScrollMode = .verticalContinuous
    var keepScreenAwake: Bool = true
}

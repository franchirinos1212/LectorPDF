import SwiftUI

@main
struct LectorPDFApp: App {
    @StateObject private var library = LibraryViewModel()

    var body: some Scene {
        WindowGroup {
            LibraryView()
                .environmentObject(library)
                .onOpenURL { url in
                    library.handleIncomingURL(url)
                }
        }
    }
}

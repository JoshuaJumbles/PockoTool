import SwiftUI

@main
struct PockoToolApp: App {
    @State private var store = LibraryStore()

    var body: some Scene {
        WindowGroup {
            LibraryView()
                .environment(store)
        }
    }
}

import SwiftUI

@main
struct RecipeBookApp: App {
    @StateObject private var model = AppModel()
    var body: some Scene {
        WindowGroup {
            LibraryView()
                .environmentObject(model)
                .tint(Theme.clay)
                .background(Theme.paper)
                #if os(macOS)
                .frame(minWidth: 560, minHeight: 520)
                #endif
        }
    }
}

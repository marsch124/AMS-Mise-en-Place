import SwiftUI

@main
struct RecipeBookApp: App {
    @StateObject private var model = AppModel()
    var body: some Scene {
        WindowGroup {
            LibraryView()
                .environmentObject(model)
                .onOpenURL { model.handle(url: $0) }
                .task { model.demoShot() }
                .sheet(item: $model.incoming) { r in ArrivalSheet(recipe: r).environmentObject(model) }
                .tint(Theme.tomato)
                .background(Theme.paper)
                #if os(macOS)
                .frame(minWidth: 560, minHeight: 520)
                #endif
        }
    }
}

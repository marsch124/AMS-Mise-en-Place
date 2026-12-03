import SwiftUI
import RecipeCore

enum LibraryFilter: String, CaseIterable, Identifiable {
    case all = "All", notes = "Notes", favourites = "Favourites"
    var id: String { rawValue }
}

struct LibraryView: View {
    @EnvironmentObject var model: AppModel
    @State private var search = ""
    @State private var filter: LibraryFilter = .all
    @State private var showAdd = false
    @State private var showSettings = false
    @State private var editing: Recipe?
    @State private var path: [UUID] = []

    var shown: [Recipe] {
        model.recipes.filter { r in
            switch filter {
            case .all: true
            case .notes: r.status == .draft
            case .favourites: r.favourite
            }
        }.filter { r in
            let q = search.trimmingCharacters(in: .whitespaces).lowercased()
            return q.isEmpty || r.title.lowercased().contains(q) || r.source.name.lowercased().contains(q) || r.notes.lowercased().contains(q)
                || r.allIngredients.contains { $0.name.lowercased().contains(q) }
        }
    }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Picker("Show", selection: $filter) { ForEach(LibraryFilter.allCases) { Text($0.rawValue).tag($0) } }
                        .pickerStyle(.segmented).labelsHidden()
                    if shown.isEmpty { emptyState } else {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 160, maximum: 260), spacing: 12)], spacing: 12) {
                            ForEach(shown) { r in
                                Button { open(r) } label: { RecipeCard(recipe: r) }.buttonStyle(.plain)
                                    .accessibilityIdentifier("card-\(r.title)")
                            }
                        }
                    }
                }.padding()
            }
            .background(Theme.paper)
            .navigationTitle("Recipes")
            .searchable(text: $search, prompt: "Search recipes")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { showAdd = true } label: { Label("Add", systemImage: "plus") }.accessibilityIdentifier("add")
                }
                ToolbarItem(placement: .automatic) {
                    Button { showSettings = true } label: { Label("Settings", systemImage: "gearshape") }.accessibilityIdentifier("settings")
                }
            }
            .navigationDestination(for: UUID.self) { id in
                if let r = model.recipes.first(where: { $0.id == id }) { RecipeDetailView(recipe: r) }
            }
            .sheet(isPresented: $showAdd) { AddView { r in showAdd = false; DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { editing = r } } }
            .sheet(isPresented: $showSettings) { SettingsView() }
            .alert("Something went wrong", isPresented: Binding(get: { model.lastError != nil }, set: { if !$0 { model.lastError = nil } })) {
                Button("OK") { model.lastError = nil }
            } message: { Text(model.lastError ?? "") }
            .sheet(item: $editing) { r in RecipeEditorView(recipe: r, isNew: true) }
        }
    }

    func open(_ r: Recipe) {
        if r.status == .draft { editing = r } else { path.append(r.id) }
    }

    var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "book.closed").font(.system(size: 44)).foregroundStyle(Theme.clay)
            Text(model.recipes.isEmpty ? "Start your recipe book" : "Nothing found").font(.title3.bold()).foregroundStyle(Theme.ink)
            Text(model.recipes.isEmpty ? "Add a recipe from a web link, a photo of an old cookbook page, or take notes while a chef cooks." : "Try another word or filter.")
                .multilineTextAlignment(.center).foregroundStyle(Theme.soft)
            if model.recipes.isEmpty { Button { showAdd = true } label: { Label("Add recipe", systemImage: "plus") }.buttonStyle(MainButtonStyle()).frame(maxWidth: 280) }
        }.frame(maxWidth: .infinity).padding(.top, 60)
    }
}

struct RecipeCard: View {
    let recipe: Recipe
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            PhotoView(photo: recipe.heroPhoto, maxPixel: 600).frame(height: 120)
                .overlay(alignment: .topTrailing) {
                    if recipe.favourite { Image(systemName: "star.fill").foregroundStyle(Theme.honey).padding(6) }
                }
                .overlay(alignment: .topLeading) {
                    if recipe.status == .draft { Chip(symbol: "pencil.line", text: "Notes", tint: Theme.plum).background(Theme.paper, in: Capsule()).padding(6) }
                }
            VStack(alignment: .leading, spacing: 3) {
                Text(recipe.title.isEmpty ? "Untitled" : recipe.title).font(.headline).foregroundStyle(Theme.ink).lineLimit(2, reservesSpace: true)
                HStack(spacing: 8) {
                    if recipe.totalMinutes > 0 { Label(TimeTemp.clock(recipe.totalMinutes * 60), systemImage: "clock") }
                    Label("\(recipe.servings)", systemImage: "person.2")
                }.font(.caption).foregroundStyle(Theme.soft)
            }.padding(10).frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

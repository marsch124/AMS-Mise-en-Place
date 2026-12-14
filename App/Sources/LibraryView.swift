import SwiftUI
import RecipeCore

// 0.4 front page: what someone sent you on top, the eight kinds, what you cooked before, then every recipe.
struct LibraryView: View {
    @EnvironmentObject var model: AppModel
    @AppStorage("senderName") private var sender = ""
    @State private var search = ""
    @State private var kind: KindLook?
    @State private var favouritesOnly = false
    @State private var showAdd = false
    @State private var showSettings = false
    @State private var editing: Recipe?
    @State private var path: [UUID] = []
    @FocusState private var searchFocused: Bool

    var ready: [Recipe] { model.recipes.filter { $0.status == .ready } }
    var shared: [Recipe] { ready.filter { $0.source.kind == .shared }.sorted { $0.createdAt > $1.createdAt } }
    var drafts: [Recipe] { model.recipes.filter { $0.status == .draft } }
    var cookAgain: [Recipe] {
        ready.filter { !$0.cooked.isEmpty }
            .sorted { ($0.cooked.map(\.date).max() ?? .distantPast) > ($1.cooked.map(\.date).max() ?? .distantPast) }
            .prefix(3).map { $0 }
    }
    var filtering: Bool { !query.isEmpty || kind != nil || favouritesOnly }
    var query: String { search.trimmingCharacters(in: .whitespaces).lowercased() }
    var found: [Recipe] {
        model.recipes.filter { r in
            (kind == nil || RecipeKind.of(r) == kind!.id) && (!favouritesOnly || r.favourite) &&
            (query.isEmpty || r.title.lowercased().contains(query) || r.source.name.lowercased().contains(query) || r.notes.lowercased().contains(query)
             || r.allIngredients.contains { $0.name.lowercased().contains(query) })
        }
    }
    var fromTitle: String { sender.trimmingCharacters(in: .whitespaces).isEmpty ? (AppModel.isDemo ? "From Sam" : "Sent to you") : "From \(sender.trimmingCharacters(in: .whitespaces))" }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    header
                    searchField
                    if model.recipes.isEmpty { emptyState }
                    else if filtering { results }
                    else { home }
                }
                .padding(.horizontal, 10).padding(.bottom, 10).frame(maxWidth: 900).frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.immediately)
            .background(Theme.paper)
            .safeAreaInset(edge: .bottom) {
                Button { showAdd = true } label: { Label("Add recipe", systemImage: "plus") }
                    .buttonStyle(MainButtonStyle()).frame(maxWidth: 520).padding(.horizontal, 10).padding(.vertical, 6)
                    .accessibilityIdentifier("add")
            }
            #if os(iOS)
            .toolbar(.hidden, for: .navigationBar)
            #endif
            .navigationDestination(for: UUID.self) { id in
                if let r = model.recipes.first(where: { $0.id == id }) { RecipeDetailView(recipe: r) }
            }
            .sheet(isPresented: $showAdd) { AddView { r in showAdd = false; DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { editing = r } } }
            .sheet(isPresented: $showSettings) { SettingsView() }
            .onAppear {   // picture-taking only (-demo): -showadd / -showsettings open those sheets
                guard AppModel.isDemo else { return }
                let a = CommandLine.arguments
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { showAdd = a.contains("-showadd"); showSettings = a.contains("-showsettings") }
            }
            .sheet(item: $editing) { r in RecipeEditorView(recipe: r, isNew: true) }
            .alert("Something went wrong", isPresented: Binding(get: { model.lastError != nil }, set: { if !$0 { model.lastError = nil } })) {
                Button("OK") { model.lastError = nil }
            } message: { Text(model.lastError ?? "") }
            .onChange(of: model.openRecipe) { _, id in if let id { path = [id]; model.openRecipe = nil } }
        }
    }

    // MARK: top

    var header: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 1) {
                Caps(Date().formatted(.dateTime.weekday(.wide).day().month(.wide)), Theme.soft)
                Text("What shall we cook?").font(Theme.serif(26)).foregroundStyle(Theme.ink)
            }
            Spacer()
            Button { showSettings = true } label: {
                Image(systemName: "gearshape.fill").font(.system(size: 18)).foregroundStyle(Theme.soft)
                    .frame(width: 38, height: 38).background(Theme.card, in: Circle())
            }.buttonStyle(.plain).accessibilityLabel("Settings").accessibilityIdentifier("settings")
        }.padding(.top, 6)
    }

    var searchField: some View {
        HStack(spacing: 7) {
            Image(systemName: "magnifyingglass").foregroundStyle(Theme.tomato).font(.system(size: 15, weight: .bold))
            TextField("Search \(model.recipes.count) recipes, or an ingredient", text: $search)
                .textFieldStyle(.plain).focused($searchFocused).autocorrectionDisabled().accessibilityIdentifier("search")
            if !search.isEmpty {
                Button { search = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.soft) }.buttonStyle(.plain).accessibilityLabel("Clear search")
            }
        }
        .font(.body).padding(.horizontal, 11).padding(.vertical, 9).card(12)
    }

    // MARK: home

    @ViewBuilder var home: some View {
        if !shared.isEmpty {
            let unread = shared.filter(\.unread).count
            SectionHead(symbol: "heart.fill", title: fromTitle, color: Theme.rose) {
                if unread > 0 {
                    Text("\(unread) new").font(.footnote.bold()).foregroundStyle(.white)
                        .padding(.horizontal, 8).padding(.vertical, 3).background(Theme.rose, in: Capsule())
                }
            }.padding(.top, 4)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(shared) { r in
                        Button { open(r) } label: { Cover(recipe: r).frame(width: 140) }.buttonStyle(.plain)
                            .accessibilityIdentifier("shared-\(r.title)")
                    }
                }
            }
        }
        if !drafts.isEmpty {
            SectionHead(symbol: "pencil.line", title: "Notes in progress", color: Theme.plum).padding(.top, 4)
            rows(drafts) { r in "Notes · " + (r.eventDate ?? r.createdAt).formatted(date: .abbreviated, time: .omitted) }
        }
        SectionHead(symbol: "square.grid.2x2.fill", title: "Kinds", color: Theme.tomato) {
            if ready.contains(where: \.favourite) {
                Button { favouritesOnly = true } label: { Label("Favourites", systemImage: "star.fill") }
                    .font(.footnote.bold()).foregroundStyle(Theme.saffron).buttonStyle(.plain).accessibilityIdentifier("favourites")
            }
        }.padding(.top, 4)
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 76), spacing: 6)], spacing: 6) {
            ForEach(KindLook.all) { k in
                let n = model.recipes.filter { RecipeKind.of($0) == k.id }.count
                Button { kind = k } label: { KindTile(kind: k, count: n) }.buttonStyle(.plain)
                    .disabled(n == 0).opacity(n == 0 ? 0.45 : 1).accessibilityIdentifier("kind-\(k.id)")
            }
        }
        if !cookAgain.isEmpty {
            SectionHead(symbol: "arrow.counterclockwise", title: "Cook again", color: Theme.saffron).padding(.top, 4)
            rows(cookAgain) { r in
                let last = r.cooked.map(\.date).max() ?? Date()
                return "Cooked \(r.cooked.count) time\(r.cooked.count == 1 ? "" : "s") · last \(last.formatted(.dateTime.day().month(.abbreviated)))"
            }
        }
        SectionHead(symbol: "book.closed.fill", title: "All recipes", color: Theme.blue) {
            Text("\(ready.count)").font(.subheadline.bold()).foregroundStyle(Theme.blue)
        }.padding(.top, 4)
        rows(ready.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }) { Cover.meta($0) }
    }

    // MARK: search and filters

    @ViewBuilder var results: some View {
        HStack(spacing: 6) {
            if let k = kind { filterChip(k.name, k.symbol, k.color) { kind = nil } }
            if favouritesOnly { filterChip("Favourites", "star.fill", Theme.saffron) { favouritesOnly = false } }
            Spacer()
            Text("\(found.count) found").font(.footnote.bold()).foregroundStyle(Theme.soft)
        }
        if found.isEmpty {
            Text("Nothing found. Try another word, or remove the filter.").foregroundStyle(Theme.soft).padding(.top, 20).frame(maxWidth: .infinity)
        } else {
            rows(found) { r in r.status == .draft ? "Notes in progress" : Cover.meta(r) }
        }
    }

    func filterChip(_ t: String, _ s: String, _ c: Color, clear: @escaping () -> Void) -> some View {
        Button(action: clear) {
            HStack(spacing: 5) { Image(systemName: s); Text(t); Image(systemName: "xmark").font(.caption2.bold()) }
                .font(.subheadline.bold()).foregroundStyle(.white).padding(.horizontal, 10).padding(.vertical, 6).background(c.gradient, in: Capsule())
        }.buttonStyle(.plain).accessibilityLabel("Remove filter \(t)").accessibilityIdentifier("clear-filter")
    }

    func rows(_ list: [Recipe], subtitle: @escaping (Recipe) -> String) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 6)], spacing: 5) {
            ForEach(list) { r in
                Button { open(r) } label: { RecipeRow(recipe: r, subtitle: subtitle(r)) }.buttonStyle(.plain)
                    .accessibilityIdentifier("card-\(r.title)")
            }
        }
    }

    func open(_ r: Recipe) {
        searchFocused = false
        if r.status == .draft { editing = r } else { path.append(r.id) }
    }

    var emptyState: some View {
        VStack(spacing: 10) {
            Badge(symbol: "book.closed.fill", color: Theme.tomato, size: 64)
            Text("Start your recipe book").font(Theme.titleFont).foregroundStyle(Theme.ink)
            Text("Add a recipe from a web link, a photo of a cookbook page, notes while a chef cooks — or send someone your recipe page from Settings.")
                .multilineTextAlignment(.center).foregroundStyle(Theme.soft)
        }.frame(maxWidth: .infinity).padding(.top, 50)
    }
}

struct KindTile: View {
    let kind: KindLook; let count: Int
    var body: some View {
        VStack(spacing: 3) {
            Image(systemName: kind.symbol).font(.system(size: 22, weight: .semibold)).frame(height: 26)
            Text(kind.name).font(.system(size: 12, weight: .bold)).lineLimit(1).minimumScaleFactor(0.8)
            Text("\(count)").font(.system(size: 11, weight: .semibold)).opacity(0.85)
        }
        .foregroundStyle(.white).frame(maxWidth: .infinity).padding(.vertical, 8)
        .background(kind.color.gradient, in: RoundedRectangle(cornerRadius: 13))
        .accessibilityElement(children: .combine).accessibilityLabel("\(kind.name), \(count) recipes")
    }
}

struct RecipeRow: View {
    let recipe: Recipe; let subtitle: String
    var body: some View {
        let k = KindLook.of(recipe)
        HStack(spacing: 9) {
            if recipe.status == .draft {
                Badge(symbol: "pencil.line", color: Theme.plum, size: 40)
            } else if let p = recipe.heroPhoto {
                PhotoView(photo: p, maxPixel: 160).frame(width: 40, height: 40).clipShape(RoundedRectangle(cornerRadius: 11))
            } else { Badge(symbol: k.symbol, color: k.color, size: 40) }
            VStack(alignment: .leading, spacing: 1) {
                Text(recipe.title.isEmpty ? "Untitled" : recipe.title).font(Theme.serif(16, .semibold)).foregroundStyle(Theme.ink).lineLimit(1)
                Text(subtitle).font(.footnote).foregroundStyle(Theme.soft).lineLimit(1)
            }
            Spacer(minLength: 0)
            if recipe.unread {
                Text("NEW").font(.system(size: 9.5, weight: .heavy)).foregroundStyle(.white)
                    .padding(.horizontal, 6).padding(.vertical, 2).background(Theme.rose, in: Capsule())
            }
            if recipe.source.kind == .shared { Image(systemName: "heart.fill").font(.footnote).foregroundStyle(Theme.rose).accessibilityLabel("Sent to you") }
            if recipe.favourite { Image(systemName: "star.fill").font(.subheadline).foregroundStyle(Theme.saffron).accessibilityLabel("Favourite") }
        }
        .padding(6).frame(maxWidth: .infinity, alignment: .leading).card()
        .contentShape(Rectangle())
    }
}

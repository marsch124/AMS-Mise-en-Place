import SwiftUI
import RecipeCore

struct RecipeDetailView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let recipe: Recipe
    @State private var servings: Int
    @State private var ticked: Set<UUID> = []
    @State private var editing = false
    @State private var cooking = false
    @State private var confirmRemove = false

    init(recipe: Recipe) { self.recipe = recipe; _servings = State(initialValue: recipe.servings) }

    var r: Recipe { model.recipes.first(where: { $0.id == recipe.id }) ?? recipe }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                PhotoView(photo: r.heroPhoto, maxPixel: 1400).frame(height: 240).clipShape(RoundedRectangle(cornerRadius: 16))
                VStack(alignment: .leading, spacing: 6) {
                    Text(r.title).font(.largeTitle.bold()).foregroundStyle(Theme.ink)
                    if !r.summary.isEmpty { Text(r.summary).foregroundStyle(Theme.soft) }
                    sourceLine
                    HStack(spacing: 8) {
                        if r.prepMinutes > 0 { Chip(symbol: "fork.knife", text: "Prep \(TimeTemp.clock(r.prepMinutes * 60))") }
                        if r.cookMinutes > 0 { Chip(symbol: "flame", text: "Cook \(TimeTemp.clock(r.cookMinutes * 60))") }
                        if let o = r.ovenC { Chip(symbol: "thermometer.medium", text: "\(o) °C", tint: Theme.honey) }
                    }
                }
                Button { cooking = true } label: { Label("Start cooking", systemImage: "play.fill") }.buttonStyle(MainButtonStyle()).accessibilityIdentifier("cook")
                ingredientsBlock
                stepsBlock
                if !r.notes.isEmpty {
                    block("Notes", "note.text", Theme.plum) { Text(r.notes).foregroundStyle(Theme.ink).textSelection(.enabled) }
                }
                if r.photos.count > 1 {
                    block("Photos", "photo.stack", Theme.honey) {
                        ForEach(r.photos.dropFirst()) { p in
                            VStack(alignment: .leading, spacing: 4) {
                                PhotoView(photo: p, maxPixel: 1200).frame(height: 220).clipShape(RoundedRectangle(cornerRadius: 12))
                                if !p.caption.isEmpty { Text(p.caption).font(.footnote).foregroundStyle(Theme.soft) }
                            }
                        }
                    }
                }
            }.padding().frame(maxWidth: 760).frame(maxWidth: .infinity)
        }
        .background(Theme.paper)
        .onChange(of: r.servings) { _, new in servings = new }
        .navigationTitle(r.title)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { var x = r; x.favourite.toggle(); model.save(x) } label: { Label(r.favourite ? "Unfavourite" : "Favourite", systemImage: r.favourite ? "star.fill" : "star") }
                    .tint(Theme.honey).accessibilityIdentifier("favourite")
            }
            ToolbarItem(placement: .primaryAction) { Button { editing = true } label: { Label("Edit", systemImage: "pencil") }.accessibilityIdentifier("edit") }
            ToolbarItem(placement: .automatic) { Button(role: .destructive) { confirmRemove = true } label: { Label("Remove", systemImage: "trash") } }
        }
        .confirmationDialog("Remove this recipe?", isPresented: $confirmRemove) {
            Button("Remove", role: .destructive) { model.remove(r); dismiss() }
        } message: { Text("It moves to the Removed folder in Settings. You can bring it back there.") }
        .sheet(isPresented: $editing) { RecipeEditorView(recipe: r, isNew: false) }
        #if os(iOS)
        .fullScreenCover(isPresented: $cooking) { CookModeView(recipe: r, servings: servings) }
        #else
        .sheet(isPresented: $cooking) { CookModeView(recipe: r, servings: servings).frame(minWidth: 640, minHeight: 560) }
        #endif
    }

    @ViewBuilder var sourceLine: some View {
        let s = r.source
        let parts = [s.name, s.place].filter { !$0.isEmpty }.joined(separator: " · ")
        if !parts.isEmpty || !s.url.isEmpty {
            HStack(spacing: 6) {
                Image(systemName: s.kind == .restaurant ? "person.fill" : s.kind == .web ? "link" : s.kind == .photo ? "book" : "square.and.pencil")
                if let u = URL(string: s.url), !s.url.isEmpty { Link(parts.isEmpty ? s.url : parts, destination: u) } else { Text(parts) }
            }.font(.subheadline).foregroundStyle(Theme.soft)
        }
    }

    var ingredientsBlock: some View {
        block("Ingredients", "carrot", Theme.sage) {
            Stepper(value: $servings, in: 1...50) { Label("\(servings) servings", systemImage: "person.2").foregroundStyle(Theme.ink) }
                .accessibilityIdentifier("servings")
            ForEach(r.ingredients) { g in
                if !g.name.isEmpty { Text(g.name).font(.subheadline.bold()).foregroundStyle(Theme.sage).padding(.top, 4) }
                ForEach(g.items) { i in
                    Button { if ticked.contains(i.id) { ticked.remove(i.id) } else { ticked.insert(i.id) } } label: {
                        HStack(alignment: .top) {
                            Image(systemName: ticked.contains(i.id) ? "checkmark.square.fill" : "square").foregroundStyle(Theme.sage)
                            Text(IngredientParser.line(i, from: r.servings, to: servings)).strikethrough(ticked.contains(i.id)).foregroundStyle(ticked.contains(i.id) ? Theme.soft : Theme.ink)
                            Spacer(minLength: 0)
                        }
                    }.buttonStyle(.plain)
                }
            }
            if !ticked.isEmpty { Button("Clear ticks") { ticked = [] }.font(.footnote) }
        }
    }

    var stepsBlock: some View {
        block("Steps", "list.number", Theme.clay) {
            ForEach(Array(r.steps.enumerated()), id: \.element.id) { idx, s in
                HStack(alignment: .top, spacing: 10) {
                    Text("\(idx + 1)").font(.subheadline.bold()).foregroundStyle(.white).frame(width: 24, height: 24).background(Theme.clayFill, in: Circle())
                    VStack(alignment: .leading, spacing: 6) {
                        Text(s.text).foregroundStyle(Theme.ink)
                        HStack(spacing: 8) {
                            if let sec = s.timerSeconds {
                                Button { model.timers.start(label: "\(r.title): step \(idx + 1)", seconds: sec) } label: { Chip(symbol: "timer", text: TimeTemp.clock(sec), tint: Theme.honey) }
                                    .buttonStyle(.plain).accessibilityLabel("Start timer \(TimeTemp.clock(sec))")
                            }
                            if let t = s.temperatureC { Chip(symbol: "thermometer.medium", text: "\(t) °C", tint: Theme.honey) }
                        }
                    }
                }
            }
        }
    }

    func block<C: View>(_ title: String, _ symbol: String, _ tint: Color, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: symbol).font(.title3.bold()).foregroundStyle(tint)
            content()
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

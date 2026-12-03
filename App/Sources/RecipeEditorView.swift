import SwiftUI
import RecipeCore

// One editor for both jobs: live notes while a chef cooks (status draft), and the recipe itself.
struct RecipeEditorView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State var r: Recipe
    let isNew: Bool
    @State private var ingredientsText: String
    @State private var stepsText: String
    @State private var busy = false
    @State private var error = ""
    @State private var autosave: Task<Void, Never>?

    init(recipe: Recipe, isNew: Bool) {
        _r = State(initialValue: recipe); self.isNew = isNew
        _ingredientsText = State(initialValue: IngredientParser.editorText(recipe.ingredients))
        _stepsText = State(initialValue: StepText.editorText(recipe.steps))
    }

    var isNotes: Bool { r.status == .draft }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Title", text: $r.title).font(.headline).accessibilityIdentifier("title")
                    TextField(isNotes ? "Chef" : "From (chef, website, book)", text: $r.source.name)
                    TextField("Place", text: $r.source.place)
                }
                if isNotes { notesSection } else { recipeSections }
                photosSection
                if !error.isEmpty { Section { Text(error).foregroundStyle(.red) } }
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden).background(Theme.paper)
            .navigationTitle(isNotes ? "Live notes" : (isNew ? "New recipe" : "Edit recipe"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { autosave?.cancel(); dismiss() }.keyboardShortcut(.cancelAction) }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { save() }.keyboardShortcut(.defaultAction).accessibilityIdentifier("save") }
            }
            .onDisappear { autosave?.cancel() }
            .onChange(of: r) { _, _ in scheduleAutosave() }
            .onChange(of: stepsText) { _, _ in scheduleAutosave() }
        }
        #if os(macOS)
        .frame(minWidth: 520, minHeight: 640)
        #endif
    }

    // MARK: live notes
    var notesSection: some View {
        Group {
            Section("Notes") {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    quick("Ingredient", "carrot", "Ingredient: ")
                    quick("Step", "list.number", "Step: ")
                    quick("Time", "clock", "Time: ")
                    quick("Temperature", "thermometer.medium", "Temperature: ")
                }
                TextEditor(text: $r.notes).frame(minHeight: 220).accessibilityIdentifier("notes")
                Text("Write fast, in any order. Claude sorts it out afterwards.").font(.footnote).foregroundStyle(Theme.soft)
            }
            Section {
                Button { Task { await makeRecipe() } } label: {
                    if busy { HStack { ProgressView().tint(.white); Text("Claude is writing the recipe…") } } else { Label("Make recipe", systemImage: "wand.and.stars") }
                }.buttonStyle(MainButtonStyle()).disabled(busy).accessibilityIdentifier("make-recipe")
                if !model.hasKey { Text("Add your Claude key in Settings first. Your notes are saved meanwhile.").font(.footnote).foregroundStyle(Theme.soft) }
            }.listRowBackground(Color.clear)
        }
    }

    func quick(_ title: String, _ symbol: String, _ prefix: String) -> some View {
        Button {
            if !r.notes.isEmpty && !r.notes.hasSuffix("\n") { r.notes += "\n" }
            r.notes += prefix
        } label: { Label(title, systemImage: symbol).font(.subheadline).lineLimit(1).frame(maxWidth: .infinity) }.buttonStyle(SecondaryButtonStyle())
    }

    // MARK: the recipe
    var recipeSections: some View {
        Group {
            Section("Summary") { TextField("One line about the dish", text: $r.summary, axis: .vertical) }
            Section("Quantities") {
                Stepper("Servings: \(r.servings)", value: $r.servings, in: 1...50)
                Stepper("Prep: \(r.prepMinutes) min", value: $r.prepMinutes, in: 0...1440, step: 5)
                Stepper("Cooking: \(r.cookMinutes) min", value: $r.cookMinutes, in: 0...2880, step: 5)
                Stepper(r.ovenC.map { "Oven: \($0) °C" } ?? "Oven: none", value: Binding(get: { r.ovenC ?? 0 }, set: { r.ovenC = $0 <= 0 ? nil : $0 }), in: 0...300, step: 10)
            }
            Section("Ingredients") {
                TextEditor(text: $ingredientsText).frame(minHeight: 160).accessibilityIdentifier("ingredients")
                Text("One line each, like “200 g flour”. A line starting with # starts a group.").font(.footnote).foregroundStyle(Theme.soft)
            }
            Section("Steps") {
                TextEditor(text: $stepsText).frame(minHeight: 200).accessibilityIdentifier("steps")
                Text("One step per line. A time like “20 min” or “180°C” becomes a timer or temperature chip.").font(.footnote).foregroundStyle(Theme.soft)
            }
            Section("Notes") { TextEditor(text: $r.notes).frame(minHeight: 80) }
        }
    }

    var photosSection: some View {
        Section("Photos") {
            ForEach($r.photos) { $p in
                HStack {
                    PhotoView(photo: p, maxPixel: 200).frame(width: 64, height: 64).clipShape(RoundedRectangle(cornerRadius: 8))
                    TextField("Caption", text: $p.caption)
                    Button(role: .destructive) { r.photos.removeAll { $0.id == p.id } } label: { Label("Remove", systemImage: "minus.circle") }.labelStyle(.iconOnly).buttonStyle(.plain).foregroundStyle(.red)
                }
            }
            HStack { PhotoSources { datas in r.photos += datas.map { RecipePhoto(jpeg: $0) } } }.buttonStyle(.bordered)
        }
    }

    // MARK: actions
    func scheduleAutosave() {
        guard isNotes else { return }
        autosave?.cancel()
        autosave = Task {
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            if Task.isCancelled { return }
            if !(r.title.isEmpty && r.notes.isEmpty && r.photos.isEmpty) { model.save(r) }
        }
    }

    func applyTexts() {
        r.ingredients = IngredientParser.groups(fromEditorText: ingredientsText)
        r.steps = StepText.steps(fromEditorText: stepsText)
        if r.ovenC == nil { r.ovenC = r.steps.compactMap(\.temperatureC).first }
    }

    func save() {
        autosave?.cancel()
        if !isNotes { applyTexts() }
        if r.title.trimmingCharacters(in: .whitespaces).isEmpty { r.title = isNotes ? "Notes " + Date().formatted(date: .abbreviated, time: .omitted) : "Untitled recipe" }
        model.save(r); dismiss()
    }

    func makeRecipe() async {
        error = ""
        guard model.hasKey else { error = "Add your Claude key in Settings first."; return }
        busy = true; defer { busy = false }
        var text = ""
        if !r.title.isEmpty { text += "Dish: \(r.title)\n" }
        if !r.source.name.isEmpty { text += "Chef: \(r.source.name)\n" }
        if !r.source.place.isEmpty { text += "Place: \(r.source.place)\n" }
        text += "\nNotes taken while cooking:\n\(r.notes)\n"
        let caps = r.photos.map(\.caption).filter { !$0.isEmpty }
        if !caps.isEmpty { text += "\nPhoto captions: " + caps.joined(separator: "; ") }
        do {
            var out = try await ClaudeTidy.run(text: text, images: r.photos.prefix(4).compactMap { ImageTools.jpeg(from: $0.jpeg, maxPixel: 1000) },
                                               key: model.apiKey, source: r.source, notes: r.notes)
            out.id = r.id; out.createdAt = r.createdAt; out.photos = r.photos; out.status = .ready; out.source = r.source
            if out.title.isEmpty { out.title = r.title }
            r = out
            ingredientsText = IngredientParser.editorText(r.ingredients); stepsText = StepText.editorText(r.steps)
        } catch let e { self.error = (e as? LocalizedError)?.errorDescription ?? "That did not work. Try again." }
    }
}

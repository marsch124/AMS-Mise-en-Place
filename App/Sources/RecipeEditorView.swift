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
    @StateObject private var dictation = Dictation()
    @State private var spoken = ""   // notes as they were when the current stretch of speech began
    @State private var headerOpen: Bool
    @FocusState private var notesFocused: Bool
    @State private var captionFor: UUID?
    @State private var removedVideos: [UUID] = []
    @State private var addedVideos: [UUID] = []
    @State private var addingVideos = false
    @State private var captionText = ""
    @State private var stamp: Date?     // time stamp of this editor's own last save (0.4 fix: no "(other device)" copies while autosaving)

    init(recipe: Recipe, isNew: Bool) {
        _r = State(initialValue: recipe); self.isNew = isNew
        _headerOpen = State(initialValue: recipe.status == .draft && recipe.notes.isEmpty && recipe.title.isEmpty)
        _ingredientsText = State(initialValue: IngredientParser.editorText(recipe.ingredients))
        _stepsText = State(initialValue: StepText.editorText(recipe.steps))
    }

    var isNotes: Bool { r.status == .draft }

    var body: some View {
        NavigationStack {
            Group {
                if isNotes { notesPage } else {
                    Form {
                        Section {
                            TextField("Title", text: $r.title).font(.headline).accessibilityIdentifier("title")
                            TextField("From (chef, website, book)", text: $r.source.name)
                            HStack { TextField("Place", text: $r.source.place); dateField }
                        }
                        recipeSections
                        photosSection
                        videosSection
                        if !error.isEmpty { Section { Text(error).foregroundStyle(.red) } }
                    }
                    .formStyle(.grouped)
                    .scrollContentBackground(.hidden).background(Theme.paper)
                }
            }
            .navigationTitle(isNotes ? "Live notes" : (isNew ? "New recipe" : "Edit recipe"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { autosave?.cancel(); discardNewClips(); dismiss() }.keyboardShortcut(.cancelAction) }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { save() }.keyboardShortcut(.defaultAction).accessibilityIdentifier("save") }
            }
            .safeAreaInset(edge: .bottom) { if isNotes { noteBar } }
            .onAppear { wireDictation() }
            .onDisappear { autosave?.cancel(); dictation.stop() }
            .onChange(of: r) { _, _ in scheduleAutosave() }
            .onChange(of: stepsText) { _, _ in scheduleAutosave() }
        }
        #if os(macOS)
        .frame(minWidth: 520, minHeight: 640)
        #endif
    }

    // MARK: live notes — the notes box takes all the room; the headings fold into one line
    var dateBinding: Binding<Date> { Binding(get: { r.eventDate ?? r.createdAt }, set: { r.eventDate = $0 }) }
    var dateField: some View { DatePicker("Date", selection: dateBinding, displayedComponents: .date).labelsHidden().fixedSize() }

    var notesPage: some View {
        VStack(spacing: 8) {
            headerCard
            ZStack(alignment: .topLeading) {
                TextEditor(text: $r.notes).focused($notesFocused).scrollContentBackground(.hidden)
                    .padding(8).accessibilityIdentifier("notes")
                if r.notes.isEmpty { Text("Write fast, in any order. Claude sorts it out afterwards.").foregroundStyle(Theme.soft).padding(.horizontal, 13).padding(.vertical, 16).allowsHitTesting(false) }
            }
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 14)).padding(.horizontal)
            if !r.photos.isEmpty { photoStrip }
            if !error.isEmpty { Text(error).font(.footnote).foregroundStyle(.red).padding(.horizontal) }
            Button { Task { await makeRecipe() } } label: {
                if busy { HStack { ProgressView().tint(.white); Text("Claude is writing the recipe…") } } else { Label(model.hasKey ? "Make recipe" : "Make recipe (add your Claude key in Settings)", systemImage: "wand.and.stars") }
            }.buttonStyle(MainButtonStyle()).disabled(busy).padding(.horizontal).accessibilityIdentifier("make-recipe")
        }
        .padding(.top, 4).background(Theme.paper)
        .onChange(of: notesFocused) { _, f in if f { withAnimation { headerOpen = false } } }
        .alert("Photo", isPresented: Binding(get: { captionFor != nil }, set: { if !$0 { captionFor = nil } })) {
            TextField("Caption", text: $captionText)
            Button("Save") { if let id = captionFor, let i = r.photos.firstIndex(where: { $0.id == id }) { r.photos[i].caption = captionText }; captionFor = nil }
            Button("Remove photo", role: .destructive) { if let id = captionFor { r.photos.removeAll { $0.id == id } }; captionFor = nil }
            Button("Cancel", role: .cancel) { captionFor = nil }
        }
    }

    var headerCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button { withAnimation { headerOpen.toggle() } } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(r.title.isEmpty ? "Untitled notes" : r.title).font(.headline).foregroundStyle(Theme.ink).lineLimit(1)
                        Text(([r.source.name, r.source.place].filter { !$0.isEmpty } + [(r.eventDate ?? r.createdAt).formatted(date: .abbreviated, time: .omitted)]).joined(separator: " · "))
                            .font(.footnote).foregroundStyle(Theme.soft).lineLimit(1)
                    }
                    Spacer()
                    Image(systemName: headerOpen ? "chevron.up" : "chevron.down").foregroundStyle(Theme.clay)
                }.contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityIdentifier("header-toggle")
            if headerOpen {
                TextField("Title", text: $r.title).textFieldStyle(.roundedBorder).accessibilityIdentifier("title")
                TextField("Chef", text: $r.source.name).textFieldStyle(.roundedBorder)
                HStack { TextField("Place", text: $r.source.place).textFieldStyle(.roundedBorder); dateField }
            }
        }
        .padding(12).background(Theme.card, in: RoundedRectangle(cornerRadius: 14)).padding(.horizontal)
    }

    var photoStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(r.photos) { p in
                    Button { captionText = p.caption; captionFor = p.id } label: {
                        PhotoView(photo: p, maxPixel: 200).frame(width: 52, height: 52).clipShape(RoundedRectangle(cornerRadius: 8))
                    }.buttonStyle(.plain).accessibilityLabel(p.caption.isEmpty ? "Photo" : "Photo: \(p.caption)")
                }
            }.padding(.horizontal)
        }.frame(height: 56)
    }

    // MARK: one-hand bar for live notes
    var noteBar: some View {
        VStack(spacing: 6) {
            if let m = dictation.message { Text(m).font(.footnote).foregroundStyle(.red) }
            HStack(spacing: 6) {
                mark("Ingredient", "carrot", "Ingredient: ")
                mark("Step", "list.number", "Step: ")
                mark("Time", "clock", "Time: ")
                mark("Temp", "thermometer.medium", "Temperature: ")
            }
            HStack(spacing: 14) {
                PhotoSources(iconOnly: true, cameraOnly: true) { datas in r.photos += datas.map { RecipePhoto(jpeg: $0) } }
                Button { if !dictation.listening { spoken = r.notes + (r.notes.isEmpty || r.notes.hasSuffix("\n") || r.notes.hasSuffix(" ") ? "" : "\n") }; dictation.toggle() } label: {
                    Label(dictation.listening ? "Stop" : "Dictate", systemImage: dictation.listening ? "stop.fill" : "mic.fill")
                        .font(.headline).foregroundStyle(.white)
                        .frame(width: 150, height: 46)
                        .background(dictation.listening ? Theme.plum : Theme.clayFill, in: Capsule())
                }
                .buttonStyle(.plain).accessibilityIdentifier("dictate")
                PhotoSources(iconOnly: true, libraryOnly: true) { datas in r.photos += datas.map { RecipePhoto(jpeg: $0) } }
            }
        }
        .padding(.horizontal).padding(.vertical, 6).background(.bar)
    }

    func mark(_ title: String, _ symbol: String, _ prefix: String) -> some View {
        Button {
            if !r.notes.isEmpty && !r.notes.hasSuffix("\n") { r.notes += "\n" }
            r.notes += prefix
            spoken = r.notes; dictation.restartStretch()
        } label: {
            VStack(spacing: 1) { Image(systemName: symbol).font(.footnote); Text(title).font(.caption2).lineLimit(1).minimumScaleFactor(0.7) }.frame(maxWidth: .infinity, minHeight: 36)
        }.buttonStyle(SecondaryButtonStyle()).accessibilityIdentifier("mark-\(title)")
    }

    func wireDictation() {
        dictation.onText = { heard in r.notes = spoken + heard }
        dictation.onNewStretch = { spoken = r.notes + (r.notes.hasSuffix(" ") || r.notes.hasSuffix("\n") || r.notes.isEmpty ? "" : " ") }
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

    var videosSection: some View {
        Section("Videos") {
            ForEach($r.videos) { $v in
                HStack {
                    Image(systemName: "video.fill").foregroundStyle(Theme.plum)
                    TextField("Caption (how the dough should feel)", text: $v.caption)
                    Button(role: .destructive) { removedVideos.append(v.id); r.videos.removeAll { $0.id == v.id } } label: { Label("Remove", systemImage: "minus.circle") }.labelStyle(.iconOnly).buttonStyle(.plain).foregroundStyle(.red)
                }
            }
            if addingVideos { Label("Adding the clip…", systemImage: "hourglass").foregroundStyle(Theme.soft) }
            VideoSources(onURLs: { urls in addVideos(urls) }, onFailed: { _ in error = "A clip could not be loaded." })
        }
    }

    func addVideos(_ urls: [URL]) {
        addingVideos = true
        let st = model.store
        Task {
            var made: [RecipeVideo] = []
            for u in urls {
                if let v = try? await Task.detached(operation: { try st.addVideo(from: u) }).value { made.append(v) }
                try? FileManager.default.removeItem(at: u)
            }
            r.videos += made; addedVideos += made.map(\.id); addingVideos = false
            if made.count < urls.count { error = "A clip could not be saved." }
        }
    }

    // MARK: actions
    func scheduleAutosave() {
        guard isNotes else { return }
        autosave?.cancel()
        autosave = Task {
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            if Task.isCancelled { return }
            if !(r.title.isEmpty && r.notes.isEmpty && r.photos.isEmpty) { writeKeepingStamp() }
        }
    }

    /// Saves with the time stamp of this editor's last save, so its own earlier autosave is not taken for another device's change.
    @discardableResult func writeKeepingStamp() -> Bool {
        var x = r
        if let stamp { x.updatedAt = stamp }
        guard let w = model.saved(x) else { return false }
        stamp = w.updatedAt
        return true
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
        guard writeKeepingStamp() else { error = "Could not save. Nothing was lost; try again."; return }
        for id in removedVideos { model.store.deleteVideoFile(id) }
        dismiss()
    }

    /// Cancel: clips added in this editor but never saved are removed again.
    func discardNewClips() {
        let kept = Set(model.recipes.first(where: { $0.id == r.id })?.videos.map(\.id) ?? [])
        for id in addedVideos where !kept.contains(id) { model.store.deleteVideoFile(id) }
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
            out.id = r.id; out.createdAt = r.createdAt; out.photos = r.photos; out.status = .ready; out.source = r.source; out.eventDate = r.eventDate; out.cooked = r.cooked; out.favourite = r.favourite; out.videos = r.videos
            if out.title.isEmpty { out.title = r.title }
            r = out
            ingredientsText = IngredientParser.editorText(r.ingredients); stepsText = StepText.editorText(r.steps)
        } catch let e { self.error = (e as? LocalizedError)?.errorDescription ?? "That did not work. Try again." }
    }
}

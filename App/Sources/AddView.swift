import SwiftUI
import RecipeCore

// The landing screen: four ways to get a recipe in.
struct AddView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let onRecipe: (Recipe) -> Void
    @State private var link = ""
    @State private var busy = ""
    @State private var error = ""
    @State private var pickedPages: [Data] = []

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    card("Take notes live", "Cooking with a chef? Write and photograph as it happens, then turn it into a recipe.", "pencil.line", Theme.plum) {
                        Button { onRecipe(Recipe(status: .draft, source: RecipeSource(kind: .restaurant), eventDate: Date())) } label: { Label("Start notes", systemImage: "pencil.line") }
                            .buttonStyle(MainButtonStyle()).accessibilityIdentifier("start-notes")
                    }
                    card("From a web link", "Paste the address of a recipe page, or a recipe link someone sent you.", "link", Theme.sage) {
                        TextField("https://…", text: $link).textFieldStyle(.roundedBorder).autocorrectionDisabled()
                            #if os(iOS)
                            .textInputAutocapitalization(.never).keyboardType(.URL)
                            #endif
                        Button { Task { await readLink() } } label: { Label("Read recipe", systemImage: "arrow.down.doc") }
                            .buttonStyle(MainButtonStyle()).disabled(link.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                    card("From a photo or scan", "A page from grandma's cookbook or a handwritten card.", "camera.viewfinder", Theme.honey) {
                        HStack { PhotoSources { datas in Task { await readPhotos(datas) } } }.buttonStyle(.bordered)
                        if !model.hasKey { Text("Without a Claude key the words are read on this device and left in the notes for you to fix.").font(.footnote).foregroundStyle(Theme.soft) }
                    }
                    card("Write by hand", "Start with an empty recipe.", "square.and.pencil", Theme.clay) {
                        Button { onRecipe(Recipe(status: .ready, source: RecipeSource(kind: .manual), eventDate: Date())) } label: { Label("New recipe", systemImage: "plus") }.buttonStyle(.bordered)
                    }
                    if !busy.isEmpty { HStack { ProgressView(); Text(busy).foregroundStyle(Theme.soft) } }
                    if !error.isEmpty { Text(error).foregroundStyle(.red).font(.footnote) }
                }.padding()
            }
            .background(Theme.paper)
            .navigationTitle("Add a recipe")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction) } }
        }
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 560)
        #endif
    }

    func card<C: View>(_ title: String, _ sub: String, _ symbol: String, _ tint: Color, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: symbol).font(.headline).foregroundStyle(tint)
            Text(sub).font(.subheadline).foregroundStyle(Theme.soft)
            content()
        }.padding(14).frame(maxWidth: .infinity, alignment: .leading).background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
    }

    func readLink() async {
        error = ""; busy = "Reading the page…"
        defer { busy = "" }
        var s = link.trimmingCharacters(in: .whitespacesAndNewlines)
        // 0.4: a recipe link from the recipe page (…#r=…) opens the arrival sheet instead of reading a web page.
        if s.contains("#r=") || s.hasPrefix("amsmiseenplace:") {
            do { let r = try RecipeLink.decode(s).recipe(); dismiss(); DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { model.incoming = r } }
            catch let e { error = (e as? LocalizedError)?.errorDescription ?? "This recipe link could not be read." }
            return
        }
        if !s.lowercased().hasPrefix("http") { s = "https://" + s }
        guard let url = URL(string: s) else { error = "That address does not look right."; return }
        do {
            var req = URLRequest(url: url, timeoutInterval: 30)
            req.setValue("Mozilla/5.0 (Macintosh) AppleWebKit/605.1.15 Version/17 Safari/605.1.15", forHTTPHeaderField: "User-Agent")
            let (data, _) = try await URLSession.shared.data(for: req)
            let html = String(decoding: data, as: UTF8.self)
            if var r = WebRecipe.recipe(fromHTML: html, url: s) { r.updatedAt = Date(); r.eventDate = Date(); onRecipe(r); return }
            guard model.hasKey else { error = "This page has no recipe data I can read. Add a Claude key in Settings and try again."; return }
            busy = "Claude is reading the page…"
            let r = try await ClaudeTidy.run(text: "Recipe page text:\n" + WebRecipe.plainText(fromHTML: html), images: [], key: model.apiKey,
                                             source: RecipeSource(kind: .web, name: url.host?.replacingOccurrences(of: "www.", with: "") ?? "", url: s))
            onRecipe(r)
        } catch let e { error = (e as? LocalizedError)?.errorDescription ?? "Could not open the page. Check the address and your connection." }
    }

    func readPhotos(_ datas: [Data]) async {
        error = ""
        let photos = datas.map { RecipePhoto(jpeg: $0) }
        let src = RecipeSource(kind: .photo)
        if model.hasKey {
            busy = "Claude is reading the picture…"
            defer { busy = "" }
            do {
                var r = try await ClaudeTidy.run(text: "", images: Array(datas.prefix(4)), key: model.apiKey, source: src)
                r.photos = photos; onRecipe(r)
            } catch let e { self.error = (e as? LocalizedError)?.errorDescription ?? "Could not read the picture." }
        } else {
            busy = "Reading the words on this device…"
            var text = ""
            for d in datas { text += await OCR.text(from: d) + "\n" }
            busy = ""
            onRecipe(Recipe(status: .ready, source: src, notes: text.trimmingCharacters(in: .whitespacesAndNewlines), photos: photos))
        }
    }
}

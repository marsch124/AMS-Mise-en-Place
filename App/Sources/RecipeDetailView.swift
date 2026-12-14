import SwiftUI
import RecipeCore

// 0.4 recipe page: a full-colour head, four fact tiles, the sender's tip, then ingredients you tick and numbered steps.
struct RecipeDetailView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let recipe: Recipe
    @State private var servings: Int
    @State private var ticked: Set<UUID> = []
    @State private var editing = false
    @State private var cooking = false
    @State private var confirmRemove = false
    @State private var addingCooked = false
    @State private var cookedNote = ""
    @State private var cookedDate = Date()

    init(recipe: Recipe) { self.recipe = recipe; _servings = State(initialValue: recipe.servings) }

    var r: Recipe { model.recipes.first(where: { $0.id == recipe.id }) ?? recipe }
    var isShared: Bool { r.source.kind == .shared }
    var senderName: String { r.source.name.isEmpty ? "Their" : r.source.name }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 9) {
                head
                facts
                if !r.notes.isEmpty && isShared { tipCard }
                Button { cooking = true } label: { Label("Start cooking", systemImage: "play.fill") }
                    .buttonStyle(MainButtonStyle()).accessibilityIdentifier("cook").disabled(r.steps.isEmpty)
                if !r.allIngredients.isEmpty { ingredientsBlock }
                if !r.steps.isEmpty { stepsBlock }
                if !r.videos.isEmpty {
                    SectionHead(symbol: "video.fill", title: "Videos", color: Theme.plum).padding(.top, 4)
                    ForEach(r.videos) { VideoClipView(video: $0) }
                }
                if !r.notes.isEmpty && !isShared {
                    SectionHead(symbol: "note.text", title: "Notes", color: Theme.plum).padding(.top, 4)
                    Text(r.notes).foregroundStyle(Theme.ink).textSelection(.enabled).padding(10).frame(maxWidth: .infinity, alignment: .leading).card()
                }
                cookedBlock
                if r.photos.count > 1 { photosBlock }
            }
            .padding(.horizontal, 10).padding(.bottom, 14).frame(maxWidth: 760).frame(maxWidth: .infinity)
        }
        .background(Theme.paper)
        .onChange(of: r.servings) { _, new in servings = new }
        .onAppear {
            if r.unread { var x = r; x.unread = false; model.save(x) }
            if model.demoCook { model.demoCook = false; DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { cooking = true } }
        }
        .navigationTitle(r.title)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.paper, for: .navigationBar)
        #endif
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { var x = r; x.favourite.toggle(); model.save(x) } label: { Label(r.favourite ? "Unfavourite" : "Favourite", systemImage: r.favourite ? "star.fill" : "star") }
                    .tint(Theme.saffron).accessibilityIdentifier("favourite")
            }
            ToolbarItem(placement: .primaryAction) {
                ShareLink(item: RecipePDF(recipe: r), preview: SharePreview(r.title)) { Label("Share", systemImage: "square.and.arrow.up") }.accessibilityIdentifier("share")
            }
            ToolbarItem(placement: .primaryAction) { Button { editing = true } label: { Label("Edit", systemImage: "pencil") }.accessibilityIdentifier("edit") }
            ToolbarItem(placement: .secondaryAction) { Button(role: .destructive) { confirmRemove = true } label: { Label("Remove", systemImage: "trash") } }
        }
        .confirmationDialog("Remove this recipe?", isPresented: $confirmRemove) {
            Button("Remove", role: .destructive) { model.remove(r); dismiss() }
        } message: { Text("It moves to the Removed folder in Settings. You can bring it back there.") }
        .sheet(isPresented: $addingCooked) { cookedSheet }
        .sheet(isPresented: $editing) { RecipeEditorView(recipe: r, isNew: false) }
        #if os(iOS)
        .fullScreenCover(isPresented: $cooking) { CookModeView(recipe: r, servings: servings) }
        #else
        .sheet(isPresented: $cooking) { CookModeView(recipe: r, servings: servings).frame(minWidth: 640, minHeight: 600) }
        #endif
    }

    // MARK: head

    var head: some View {
        let k = KindLook.of(r)
        return ZStack(alignment: .bottomLeading) {
            if let p = r.heroPhoto {
                PhotoView(photo: p, maxPixel: 1400)
                LinearGradient(colors: [.clear, .black.opacity(0.7)], startPoint: .center, endPoint: .bottom)
            } else {
                LinearGradient(colors: [k.color, k.color.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing)
                Image(systemName: k.symbol).font(.system(size: 150)).foregroundStyle(.white.opacity(0.16))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing).offset(x: 26, y: 8)
            }
            VStack(alignment: .leading, spacing: 5) {
                if let line = sourceLine {
                    HStack(spacing: 5) { Image(systemName: line.symbol).font(.system(size: 10)); Text(line.text.uppercased()).font(.system(size: 10.5, weight: .heavy)).tracking(0.8).lineLimit(1) }
                        .foregroundStyle(line.color).padding(.horizontal, 8).padding(.vertical, 3).background(.white, in: Capsule())
                }
                Text(r.title).font(Theme.serif(30)).foregroundStyle(.white).fixedSize(horizontal: false, vertical: true)
                if !r.summary.isEmpty { Text(r.summary).font(.subheadline.weight(.medium)).foregroundStyle(.white.opacity(0.92)) }
                if let u = URL(string: r.source.url), !r.source.url.isEmpty {
                    Link(destination: u) { Label(u.host ?? r.source.url, systemImage: "link").font(.footnote.weight(.semibold)).foregroundStyle(.white) }
                }
            }.padding(12)
        }
        .frame(height: r.heroPhoto == nil ? 210 : 250).frame(maxWidth: .infinity).clipShape(RoundedRectangle(cornerRadius: 20))
    }

    var sourceLine: (text: String, symbol: String, color: Color)? {
        let s = r.source
        let date = (r.eventDate).map { $0.formatted(.dateTime.day().month(.abbreviated)) }
        if s.kind == .shared { return (["From \(senderName)", date].compactMap { $0 }.joined(separator: " · "), "heart.fill", Theme.rose) }
        let parts = [s.name, s.place].filter { !$0.isEmpty } + (s.kind == .restaurant ? [date].compactMap { $0 } : [])
        guard !parts.isEmpty else { return nil }
        let sym = s.kind == .restaurant ? "person.fill" : s.kind == .web ? "link" : s.kind == .photo ? "book.fill" : "square.and.pencil"
        return (parts.joined(separator: " · "), sym, Theme.tomato)
    }

    // MARK: facts and tip

    var facts: some View {
        HStack(spacing: 6) {
            if r.prepMinutes > 0 { fact("fork.knife", Theme.basil, TimeTemp.clock(r.prepMinutes * 60), "Prep") }
            if r.cookMinutes > 0 { fact("flame.fill", Theme.tomato, TimeTemp.clock(r.cookMinutes * 60), "Cook") }
            if let o = r.ovenC { fact("oven.fill", Theme.saffron, "\(o) °C", "Oven") }
            fact("person.2.fill", Theme.blue, "\(servings)", "Serves")
        }
    }

    func fact(_ s: String, _ c: Color, _ v: String, _ l: String) -> some View {
        VStack(spacing: 3) {
            Badge(symbol: s, color: c, size: 30)
            Text(v).font(.subheadline.bold()).foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.7)
            Caps(l, c, size: 9.5)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 7).card()
        .accessibilityElement(children: .combine)
    }

    var tipCard: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "quote.opening").font(.system(size: 18, weight: .black)).foregroundStyle(Theme.rose)
            VStack(alignment: .leading, spacing: 3) {
                Text(r.notes).font(.system(.body, design: .serif)).italic().foregroundStyle(Theme.ink).textSelection(.enabled)
                Caps("\(senderName)'s tip", Theme.rose, size: 10)
            }
            Spacer(minLength: 0)
        }
        .padding(10).background(Theme.rose.opacity(0.12), in: RoundedRectangle(cornerRadius: 13))
        .accessibilityIdentifier("tip")
    }

    // MARK: ingredients

    var ingredientsBlock: some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionHead(symbol: "carrot.fill", title: "Ingredients", color: Theme.basil) {
                HStack(spacing: 0) {
                    Button { if servings > 1 { servings -= 1 } } label: { Image(systemName: "minus").frame(width: 34, height: 28) }.accessibilityLabel("Fewer servings")
                    Text("for \(servings)").font(.subheadline.bold()).frame(minWidth: 44).accessibilityIdentifier("servings")
                    Button { if servings < 50 { servings += 1 } } label: { Image(systemName: "plus").frame(width: 34, height: 28) }.accessibilityLabel("More servings")
                }
                .buttonStyle(.plain).font(.subheadline.bold()).foregroundStyle(Theme.basil).background(Theme.basil.opacity(0.15), in: Capsule())
            }.padding(.top, 4)
            VStack(spacing: 0) {
                ForEach(r.ingredients) { g in
                    if !g.name.isEmpty {
                        Caps(g.name, Theme.basil).frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 10).padding(.top, 8).padding(.bottom, 2)
                    }
                    ForEach(g.items) { i in
                        ingredientRow(i)
                        if i.id != g.items.last?.id { Rectangle().fill(Theme.line).frame(height: 1).padding(.leading, 40) }
                    }
                }
            }.card()
            HStack(spacing: 8) {
                let left = shoppingItems
                if !left.isEmpty {
                    ShareLink(item: shoppingText(left), preview: SharePreview("Shopping for \(r.title)")) {
                        Label("Shopping list · \(left.count)", systemImage: "cart.fill")
                    }
                    .buttonStyle(SecondaryButtonStyle(color: Theme.basil)).accessibilityIdentifier("shopping")
                }
                if !ticked.isEmpty {
                    Button("Clear ticks") { ticked = [] }.font(.footnote.bold()).foregroundStyle(Theme.basil).buttonStyle(.plain)
                }
                Spacer(minLength: 0)
            }
            Text(shoppingItems.isEmpty ? "You have everything ticked." : "Tick what you have at home; Shopping list sends the rest to Messages, Reminders or Notes.")
                .font(.footnote).foregroundStyle(Theme.soft).fixedSize(horizontal: false, vertical: true)
        }
    }

    /// 0.5: the ingredients not ticked, in today's amounts.
    var shoppingItems: [String] {
        r.allIngredients.filter { !ticked.contains($0.id) }.map { IngredientParser.line($0, from: r.servings, to: servings).trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }
    func shoppingText(_ items: [String]) -> String {
        "Shopping for \(r.title) (for \(servings)):\n" + items.map { "- " + $0 }.joined(separator: "\n")
    }

    func ingredientRow(_ i: Ingredient) -> some View {
        let done = ticked.contains(i.id)
        let amount = IngredientParser.line(Ingredient(name: "", amount: i.amount, unit: i.unit), from: r.servings, to: servings).trimmingCharacters(in: .whitespaces)
        let rest = i.note.isEmpty ? i.name : "\(i.name), \(i.note)"
        return Button { if done { ticked.remove(i.id) } else { ticked.insert(i.id) } } label: {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Image(systemName: done ? "checkmark.circle.fill" : "circle").font(.system(size: 20)).foregroundStyle(done ? Theme.basil : Theme.line)
                    .alignmentGuide(.firstTextBaseline) { $0[.bottom] - 4 }
                if !amount.isEmpty {
                    Text(amount).font(.body.bold()).foregroundStyle(done ? Theme.soft : Theme.basil).frame(minWidth: 58, alignment: .leading)
                }
                Text(rest).foregroundStyle(done ? Theme.soft : Theme.ink).strikethrough(done)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10).padding(.vertical, 7).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(amount) \(rest)").accessibilityValue(done ? "ticked" : "")
    }

    // MARK: steps

    var stepsBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHead(symbol: "list.number", title: "Steps", color: Theme.tomato) {
                Text("\(r.steps.count)").font(.subheadline.bold()).foregroundStyle(Theme.tomato)
            }.padding(.top, 4)
            ForEach(Array(r.steps.enumerated()), id: \.element.id) { idx, s in
                HStack(alignment: .top, spacing: 9) {
                    Text("\(idx + 1)").font(.subheadline.weight(.heavy)).foregroundStyle(.white).frame(width: 26, height: 26).background(Theme.tomato.gradient, in: Circle())
                    VStack(alignment: .leading, spacing: 6) {
                        StepWords(text: s.text, size: 16, ink: Theme.ink)
                        HStack(spacing: 6) {
                            if let sec = s.timerSeconds {
                                Button { model.timers.start(label: "\(r.title): step \(idx + 1)", seconds: sec) } label: { Chip(symbol: "timer", text: "Start \(TimeTemp.clock(sec))", tint: Theme.saffron) }
                                    .buttonStyle(.plain).accessibilityIdentifier("timer-\(idx + 1)")
                            }
                            if let t = s.temperatureC { Chip(symbol: "thermometer.medium", text: "\(t) °C", tint: Theme.saffron) }
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(9).card()
            }
            TimerStrip(center: model.timers)
        }
    }

    // MARK: cooked log

    var cookedBlock: some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionHead(symbol: "frying.pan.fill", title: "Cooked", color: Theme.plum) {
                if !r.cooked.isEmpty { Text("\(r.cooked.count) time\(r.cooked.count == 1 ? "" : "s")").font(.subheadline.bold()).foregroundStyle(Theme.plum) }
            }.padding(.top, 4)
            ForEach(r.cooked.sorted { $0.date < $1.date }) { e in
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(e.date.formatted(date: .abbreviated, time: .omitted)).font(.subheadline.bold()).foregroundStyle(Theme.plum)
                        if !e.note.isEmpty { Text(e.note).foregroundStyle(Theme.ink) }
                    }
                    Spacer(minLength: 0)
                    Button("Remove") { var x = r; x.cooked.removeAll { $0.id == e.id }; model.save(x) }.font(.footnote).buttonStyle(.plain).foregroundStyle(Theme.soft)
                }.padding(9).card()
            }
            Button { cookedDate = Date(); cookedNote = ""; addingCooked = true } label: { Label("Cooked it", systemImage: "checkmark.circle.fill") }
                .buttonStyle(SecondaryButtonStyle(color: Theme.plum)).accessibilityIdentifier("cookedit")
            if isShared, let last = r.cooked.max(by: { $0.date < $1.date }) {
                ShareLink(item: thanksText(last), preview: SharePreview("Thanks to \(senderName)")) {
                    Label("Say thanks to \(senderName)", systemImage: "heart.fill")
                }
                .buttonStyle(MainButtonStyle(color: Theme.rose)).accessibilityIdentifier("thanks")
                Text("Sends \(senderName) a short message that you cooked it.").font(.footnote).foregroundStyle(Theme.soft)
            }
        }
    }

    /// 0.5: "Cooked it — thanks!" back to the person who sent the recipe.
    func thanksText(_ e: CookedEntry) -> String {
        let when = Calendar.current.isDateInToday(e.date) ? "today" : Calendar.current.isDateInYesterday(e.date) ? "yesterday" : "on " + e.date.formatted(.dateTime.day().month(.wide))
        let name = r.source.name.isEmpty ? "" : ", \(r.source.name)"
        var t = "I cooked your \(r.title) \(when). Thank you\(name)!"
        if !e.note.isEmpty { t += "\n\(e.note)" }
        return t
    }

    var cookedSheet: some View {
        NavigationStack {
            Form {
                DatePicker("Date", selection: $cookedDate, displayedComponents: .date)
                TextField("Short note (less salt next time…)", text: $cookedNote, axis: .vertical).lineLimit(1...4)
            }
            .navigationTitle("Cooked it")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { addingCooked = false }.keyboardShortcut(.cancelAction) }
                ToolbarItem(placement: .confirmationAction) { Button("Save") {
                    var x = r; x.cooked.append(CookedEntry(date: cookedDate, note: cookedNote.trimmingCharacters(in: .whitespacesAndNewlines))); model.save(x); addingCooked = false
                }.accessibilityIdentifier("cookedsave") }
            }
        }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 220)
        #endif
        .presentationDetents([.medium])
    }

    var photosBlock: some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionHead(symbol: "photo.stack.fill", title: "Photos", color: Theme.saffron).padding(.top, 4)
            ForEach(r.photos.dropFirst()) { p in
                VStack(alignment: .leading, spacing: 4) {
                    PhotoView(photo: p, maxPixel: 1200).frame(height: 220).clipShape(RoundedRectangle(cornerRadius: 13))
                    if !p.caption.isEmpty { Text(p.caption).font(.footnote).foregroundStyle(Theme.soft) }
                }
            }
        }
    }
}

/// A step's words with its times and temperatures picked out in saffron. With `onTime`, a time is a link that starts its timer.
struct StepWords: View {
    let text: String; let size: CGFloat; let ink: Color
    var serif = false
    var onTime: ((Int) -> Void)? = nil

    var body: some View {
        Text(attributed).font(serif ? Theme.serif(size, .semibold) : .system(size: size)).foregroundStyle(ink).tint(Theme.saffron)
            .fixedSize(horizontal: false, vertical: true)
            .environment(\.openURL, OpenURLAction { url in
                if url.scheme == "timer", let s = Int(url.host ?? "") { onTime?(s); return .handled }
                return .systemAction
            })
    }

    var attributed: AttributedString {
        // A time or temperature never breaks across two lines ("18 min" stays together).
        let text = self.text.replacingOccurrences(of: #"(\d) (?=(?:h|hr|hrs|hour|hours|min|mins|minute|minutes|s|sec|secs|seconds|°)\b)"#, with: "$1\u{00A0}", options: [.regularExpression, .caseInsensitive])
        var a = AttributedString(text)
        let pattern = #"\d+(?:[.,]\d+)?[\s\u{00A0}]*(?:h|hr|hrs|hour|hours|min|mins|minute|minutes|s|sec|secs|seconds)\b|\d{2,3}\s*°\s*[CF]?"#
        guard let re = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else { return a }
        for m in re.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
            guard let r = Range(m.range, in: text), let ar = Range(r, in: a) else { continue }
            let piece = String(text[r])
            a[ar].foregroundColor = Theme.saffron
            a[ar].inlinePresentationIntent = .stronglyEmphasized
            if onTime != nil, !piece.contains("°"), let sec = TimeTemp.seconds(in: piece) {
                a[ar].link = URL(string: "timer://\(sec)")
                a[ar].underlineStyle = .single
            }
        }
        return a
    }
}

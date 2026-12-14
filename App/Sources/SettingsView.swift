import SwiftUI
import RecipeCore

struct SettingsView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var key = ""
    @AppStorage("myName") private var me = ""
    @AppStorage("senderName") private var sender = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 8) {
                        Badge(symbol: "person.fill", color: Theme.blue, size: 28)
                        TextField("Your name", text: $me).accessibilityIdentifier("my-name")
                    }
                    HStack(spacing: 8) {
                        Badge(symbol: "heart.fill", color: Theme.rose, size: 28)
                        TextField("Who sends you recipes", text: $sender).accessibilityIdentifier("sender-name")
                    }
                    ShareLink(item: AppModel.senderPage(me: me, sender: sender),
                              message: Text("Write a recipe for me here, then press Send and pick me in Messages. No app needed.")) {
                        Label(sender.isEmpty ? "Send the recipe page" : "Send the recipe page to \(sender)", systemImage: "paperplane.fill")
                    }
                    .buttonStyle(MainButtonStyle(color: Theme.rose)).accessibilityIdentifier("send-page")
                    Link(destination: AppModel.senderPage(me: me, sender: sender)) { Label("Open the page to try it", systemImage: "safari") }
                        .foregroundStyle(Theme.rose)
                } header: {
                    Label("Recipes sent to you", systemImage: "heart.fill").foregroundStyle(Theme.rose)
                } footer: {
                    Text("They write a recipe on a web page — no app — and send it to you in Messages. Tap it, then Open in Mise en Place, then Save.")
                }
                Section("Claude") {
                    SecureField("Anthropic key", text: $key).autocorrectionDisabled().accessibilityIdentifier("key")
                    Button { model.setKey(key) } label: { Label("Save key", systemImage: "key") }.buttonStyle(MainButtonStyle())
                    Text(model.hasKey ? "A key is saved in your iCloud Keychain, so all your devices have it." : "Paste your key once. It turns notes and photos into recipes.").font(.footnote).foregroundStyle(Theme.soft)
                }
                Section("Your recipes") {
                    Label(model.usingICloud ? "Saved in iCloud, synced between your devices" : "Saved on this device only (iCloud is not available)", systemImage: model.usingICloud ? "icloud" : "externaldrive")
                        .foregroundStyle(model.usingICloud ? Theme.sage : Theme.honey)
                    NavigationLink { RemovedView() } label: { Label("Removed (\(model.removed.count))", systemImage: "trash") }
                }
                Section("About") {
                    NavigationLink { HowItWorksView() } label: { Label("How it works", systemImage: "questionmark.circle") }
                    NavigationLink { WhatsNewView() } label: { Label("What's new", systemImage: "sparkles") }
                    LabeledContent("Version", value: AppModel.version)
                }
            }
            .formStyle(.grouped).scrollContentBackground(.hidden).background(Theme.paper)
            .navigationTitle("Settings")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() }.keyboardShortcut(.cancelAction) } }
            .onAppear { key = model.apiKey }
        }
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 520)
        #endif
    }
}

struct RemovedView: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        List {
            if model.removed.isEmpty { Text("Nothing removed.").foregroundStyle(Theme.soft) }
            ForEach(model.removed) { r in
                HStack {
                    Text(r.title.isEmpty ? "Untitled" : r.title)
                    Spacer()
                    Button { model.restore(r) } label: { Label("Restore", systemImage: "arrow.uturn.backward") }.buttonStyle(.bordered)
                    Button(role: .destructive) { model.deleteForever(r) } label: { Label("Delete forever", systemImage: "trash") }.buttonStyle(.bordered)
                }
            }
        }.navigationTitle("Removed")
    }
}

struct HowItWorksView: View {
    @State private var big: GuidePicture?
    var body: some View {
        List {
            // 0.3.1: the first line opens the course (a practice screen in the browser).
            Link("Course: learn it with a practice screen", destination: URL(string: "https://claude.ai/artifact/LmyXe8zX66GgszcwowqU6a")!)
                .font(.body.weight(.semibold))
                .foregroundStyle(Theme.clay)
                .accessibilityIdentifier("guide-course")
            ForEach(Guide.howItWorks) { s in
                Section {
                    if let p = s.picture {
                        // 0.5.1: one picture of the real screen (day or night follows the phone); a tap shows it bigger.
                        Button { big = GuidePicture(name: p, title: s.title) } label: {
                            Image(p).resizable().scaledToFit().frame(maxHeight: 300)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(alignment: .bottomTrailing) {
                                    Label("Bigger", systemImage: "arrow.up.left.and.arrow.down.right").font(.caption2.bold())
                                        .padding(.horizontal, 7).padding(.vertical, 4).background(.ultraThinMaterial, in: Capsule()).padding(6)
                                }
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.plain).accessibilityLabel("Picture of \(s.title), tap for bigger").accessibilityIdentifier("guide-picture-\(s.id)")
                    }
                    ForEach(Array(s.lines.enumerated()), id: \.offset) { i, line in
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            if i < s.marked {
                                Text("\(i + 1)").font(.caption.bold()).foregroundStyle(.white).frame(width: 20, height: 20)
                                    .background(Theme.ink, in: Circle()).alignmentGuide(.firstTextBaseline) { $0[.bottom] - 5 }
                            }
                            Text(line).foregroundStyle(Theme.ink)
                        }
                    }
                } header: { Label(s.title, systemImage: s.symbol).foregroundStyle(Theme.clay).font(.headline) }
            }
        }
        .navigationTitle("How it works")
        .sheet(item: $big) { p in
            NavigationStack {
                ScrollView { Image(p.name).resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 14)).padding(12) }
                    .background(Theme.paper)
                    .navigationTitle(p.title)
                    #if os(iOS)
                    .navigationBarTitleDisplayMode(.inline)
                    #endif
                    .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { big = nil }.keyboardShortcut(.cancelAction).accessibilityIdentifier("guide-picture-done") } }
            }
            #if os(macOS)
            .frame(minWidth: 420, minHeight: 700)
            #endif
        }
    }
}

struct GuidePicture: Identifiable { let name: String; let title: String; var id: String { name } }

struct WhatsNewView: View {
    var body: some View {
        List(Guide.whatsNew) { e in
            Section {
                ForEach(e.items, id: \.self) { Label($0, systemImage: "circle.fill").labelStyle(BulletStyle()) }
            } header: { Text("\(e.id) · \(e.date)").font(.headline).foregroundStyle(Theme.clay) }
        }.navigationTitle("What's new")
    }
}

struct BulletStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) { Text("•").foregroundStyle(Theme.clay); configuration.title }
    }
}

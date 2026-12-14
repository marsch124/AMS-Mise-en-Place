import SwiftUI
import RecipeCore

// 0.4: a recipe someone sent you by link. Have a look, pick its kind, then Save keeps it (Cancel lets it go).
struct ArrivalSheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State var recipe: Recipe

    var from: String { recipe.source.name.isEmpty ? "Someone" : recipe.source.name }
    var timers: Int { recipe.steps.filter { $0.timerSeconds != nil }.count }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        Badge(symbol: "heart.fill", color: Theme.rose, size: 36)
                        VStack(alignment: .leading, spacing: 0) {
                            Text("\(from) sent you a recipe").font(Theme.serif(21)).foregroundStyle(Theme.ink)
                            Text("Have a look, then keep it.").font(.subheadline).foregroundStyle(Theme.soft)
                        }
                    }
                    HStack(alignment: .top, spacing: 10) {
                        Cover(recipe: recipe, height: 150).frame(width: 136)
                        VStack(alignment: .leading, spacing: 7) {
                            line("carrot.fill", Theme.basil, "\(recipe.allIngredients.count) ingredient\(recipe.allIngredients.count == 1 ? "" : "s")")
                            line("list.number", Theme.tomato, "\(recipe.steps.count) step\(recipe.steps.count == 1 ? "" : "s")")
                            if timers > 0 { line("timer", Theme.saffron, "\(timers) timer\(timers == 1 ? "" : "s") found") }
                            if !recipe.notes.isEmpty { line("quote.opening", Theme.rose, "1 tip from \(from)") }
                        }
                        Spacer(minLength: 0)
                    }
                    let k = KindLook.of(recipe)
                    HStack(spacing: 8) {
                        Badge(symbol: k.symbol, color: k.color, size: 28)
                        Text("Kind").foregroundStyle(Theme.soft)
                        Spacer()
                        Picker("Kind", selection: Binding(get: { RecipeKind.of(recipe) }, set: { recipe.kind = $0 })) {
                            Text("None").tag("")
                            ForEach(KindLook.all) { Text($0.name).tag($0.id) }
                        }
                        .labelsHidden().tint(k.color).accessibilityIdentifier("arrival-kind")
                    }
                    .padding(.horizontal, 8).padding(.vertical, 5).card(12)
                    if !recipe.notes.isEmpty {
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "quote.opening").font(.system(size: 16, weight: .black)).foregroundStyle(Theme.rose)
                            Text(recipe.notes).font(.system(.callout, design: .serif)).italic().foregroundStyle(Theme.ink)
                            Spacer(minLength: 0)
                        }.padding(9).background(Theme.rose.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
                    }
                }.padding(12)
            }
            .background(Theme.paper)
            .safeAreaInset(edge: .bottom) {
                HStack(spacing: 8) {
                    Button { dismiss() } label: { Label("Cancel", systemImage: "xmark") }
                        .buttonStyle(SecondaryButtonStyle()).keyboardShortcut(.cancelAction).accessibilityIdentifier("arrival-cancel")
                    Button { model.keepIncoming(recipe) } label: { Label("Save", systemImage: "checkmark") }
                        .buttonStyle(MainButtonStyle()).keyboardShortcut(.defaultAction).accessibilityIdentifier("arrival-save")
                }.padding(12).background(Theme.paper)
            }
            #if os(iOS)
            .toolbar(.hidden, for: .navigationBar)
            #endif
        }
        .presentationDetents([.medium, .large])
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 420)
        #endif
    }

    func line(_ s: String, _ c: Color, _ t: String) -> some View {
        HStack(spacing: 7) { Badge(symbol: s, color: c, size: 26); Text(t).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink) }
    }
}

import SwiftUI
import RecipeCore
#if os(iOS)
import UIKit
#endif

// 0.4 cooking: one step in big serif words; the time in the words starts its timer; what you need for this step sits below.
struct CookModeView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let recipe: Recipe
    let servings: Int
    @State private var index = 0
    @State private var showIngredients = false
    @State private var showVideos = false

    var step: Step? { recipe.steps.indices.contains(index) ? recipe.steps[index] : nil }
    var isLast: Bool { index >= recipe.steps.count - 1 }

    /// Ingredients whose name appears in this step's words.
    var needNow: [Ingredient] {
        guard let s = step?.text.lowercased() else { return [] }
        return recipe.allIngredients.filter { i in
            let words = i.name.lowercased().split(whereSeparator: { !$0.isLetter }).map(String.init).filter { $0.count >= 4 }
            return words.contains { w in s.contains(w) || (w.hasSuffix("s") && s.contains(String(w.dropLast()))) }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            topBar
            HStack(spacing: 4) {
                ForEach(0..<max(1, recipe.steps.count), id: \.self) { i in
                    Capsule().fill(i <= index ? Theme.tomato : Theme.line).frame(height: 5)
                }
            }.accessibilityHidden(true)
            HStack {
                Caps("Step \(min(index + 1, max(1, recipe.steps.count))) of \(max(1, recipe.steps.count))", Theme.tomato, size: 12)
                Spacer()
                Text(recipe.title).font(.footnote).foregroundStyle(Theme.soft).lineLimit(1)
            }
            GeometryReader { geo in
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        if let s = step {
                            StepWords(text: s.text, size: 31, ink: Theme.ink, serif: true) { sec in startTimer(sec) }
                                .accessibilityIdentifier("cook-step")
                            if s.timerSeconds != nil {
                                Label("Tap the yellow time to start its timer", systemImage: "hand.tap.fill").font(.footnote.weight(.medium)).foregroundStyle(Theme.soft)
                            }
                            if let t = s.temperatureC { Chip(symbol: "thermometer.medium", text: "\(t) °C", tint: Theme.saffron) }
                        } else {
                            Text("This recipe has no steps yet.").font(Theme.titleFont).foregroundStyle(Theme.soft)
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: geo.size.height, alignment: .leading)
                }
            }
            if !needNow.isEmpty {
                Caps("You need now", Theme.basil, size: 11)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(needNow) { i in
                            let amount = IngredientParser.line(Ingredient(name: "", amount: i.amount, unit: i.unit), from: recipe.servings, to: servings).trimmingCharacters(in: .whitespaces)
                            HStack(spacing: 5) {
                                if !amount.isEmpty { Text(amount).fontWeight(.heavy).foregroundStyle(Theme.basil) }
                                Text(i.name).foregroundStyle(Theme.ink)
                            }
                            .padding(.horizontal, 10).padding(.vertical, 7).background(Theme.basil.opacity(0.18), in: Capsule())
                        }
                    }
                }
            }
            HStack(spacing: 8) {
                Button { withAnimation(.snappy) { if index > 0 { index -= 1 } } } label: { Label("Back", systemImage: "chevron.left") }
                    .buttonStyle(SecondaryButtonStyle()).keyboardShortcut(.leftArrow, modifiers: []).disabled(index == 0).opacity(index == 0 ? 0.5 : 1)
                    .accessibilityIdentifier("prev-step")
                Button { withAnimation(.snappy) { if isLast { dismiss() } else { index += 1 } } } label: {
                    Label(isLast ? "Finish" : "Next", systemImage: isLast ? "checkmark" : "chevron.right")
                }
                .buttonStyle(MainButtonStyle()).keyboardShortcut(.rightArrow, modifiers: []).accessibilityIdentifier("next-step")
            }
        }
        .padding(12)
        .background(Theme.paper)
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 40).onEnded { v in
            withAnimation(.snappy) {
                if v.translation.width < -40, !isLast { index += 1 }
                if v.translation.width > 40, index > 0 { index -= 1 }
            }
        })
        .onAppear { if model.demoStep > 0 { index = min(model.demoStep - 1, max(0, recipe.steps.count - 1)); model.demoStep = 0 } }
        .sheet(isPresented: $showVideos) { VideosSheet(recipe: recipe) }
        .sheet(isPresented: $showIngredients) { ingredientsSheet }
        #if os(iOS)
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        #endif
    }

    var topBar: some View {
        HStack(spacing: 8) {
            Button { dismiss() } label: {
                Image(systemName: "xmark").font(.system(size: 15, weight: .bold)).foregroundStyle(Theme.ink).frame(width: 38, height: 38).background(Theme.card, in: Circle())
            }.buttonStyle(.plain).keyboardShortcut(.cancelAction).accessibilityLabel("Close")
            Spacer(minLength: 0)
            TimerPills(center: model.timers)
            Spacer(minLength: 0)
            if !recipe.videos.isEmpty {
                Button { showVideos = true } label: {
                    Image(systemName: "video.fill").font(.system(size: 15, weight: .bold)).foregroundStyle(.white).frame(width: 38, height: 38).background(Theme.plum.gradient, in: Circle())
                }.buttonStyle(.plain).accessibilityLabel("Videos").accessibilityIdentifier("cook-videos")
            }
            Button { showIngredients = true } label: {
                Image(systemName: "carrot.fill").font(.system(size: 16, weight: .bold)).foregroundStyle(.white).frame(width: 38, height: 38).background(Theme.basil.gradient, in: Circle())
            }.buttonStyle(.plain).accessibilityLabel("Ingredients").accessibilityIdentifier("cook-ingredients")
        }
    }

    func startTimer(_ seconds: Int) {
        model.timers.start(label: "\(recipe.title): step \(index + 1)", seconds: seconds)
    }

    var ingredientsSheet: some View {
        NavigationStack {
            List {
                ForEach(recipe.ingredients) { g in
                    Section(g.name) { ForEach(g.items) { Text(IngredientParser.line($0, from: recipe.servings, to: servings)).font(.title3) } }
                }
            }
            .navigationTitle("Ingredients for \(servings)")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { showIngredients = false }.keyboardShortcut(.cancelAction) } }
        }
        #if os(macOS)
        .frame(minWidth: 380, minHeight: 440)
        #endif
    }
}

/// Running timers as saffron pills; a finished one turns tomato and says Done. Tap the cross to stop one.
struct TimerPills: View {
    @ObservedObject var center: TimerCenter
    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            HStack(spacing: 6) {
                ForEach(center.timers.prefix(2)) { t in
                    let left = Int(t.end.timeIntervalSince(ctx.date).rounded(.up))
                    HStack(spacing: 5) {
                        Image(systemName: left <= 0 ? "bell.fill" : "timer")
                        Text(left <= 0 ? "Done" : TimeTemp.countdown(left)).monospacedDigit()
                        Button { center.stop(t) } label: { Image(systemName: "xmark.circle.fill").opacity(0.7) }.buttonStyle(.plain).accessibilityLabel("Stop timer")
                    }
                    .font(.subheadline.bold()).foregroundStyle(left <= 0 ? .white : Color(hex: 0x2C1D16))
                    .padding(.horizontal, 11).padding(.vertical, 7)
                    .background((left <= 0 ? Theme.tomato : Color(hex: 0xF0B232)).gradient, in: Capsule())
                }
                if center.timers.count > 2 { Text("+\(center.timers.count - 2)").font(.subheadline.bold()).foregroundStyle(Theme.saffron) }
            }
        }
    }
}

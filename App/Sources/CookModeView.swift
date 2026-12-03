import SwiftUI
import RecipeCore
#if os(iOS)
import UIKit
#endif

// Cook mode: one step at a time, very large, timers at the bottom, the screen stays on.
struct CookModeView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let recipe: Recipe
    let servings: Int
    @State private var index = 0
    @State private var showIngredients = false
    @State private var showVideos = false

    var step: Step? { recipe.steps.indices.contains(index) ? recipe.steps[index] : nil }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button { dismiss() } label: { Label("Close", systemImage: "xmark") }.keyboardShortcut(.cancelAction)
                Spacer()
                Text(recipe.steps.isEmpty ? "" : "Step \(index + 1) of \(recipe.steps.count)").font(.headline).foregroundStyle(Theme.soft)
                Spacer()
                if !recipe.videos.isEmpty { Button { showVideos = true } label: { Label("Videos", systemImage: "video") }.tint(Theme.plum).accessibilityIdentifier("cook-videos") }
                Button { showIngredients = true } label: { Label("Ingredients", systemImage: "carrot") }.tint(Theme.sage)
            }.padding()
            ProgressView(value: Double(index + 1), total: Double(max(1, recipe.steps.count))).tint(Theme.clay).padding(.horizontal)
            Spacer(minLength: 0)
            if let s = step {
                GeometryReader { geo in ScrollView {
                    VStack(spacing: 20) {
                        Text(s.text).font(.system(size: 30, weight: .medium, design: .rounded)).foregroundStyle(Theme.ink).multilineTextAlignment(.center)
                        HStack(spacing: 12) {
                            if let t = s.temperatureC { Chip(symbol: "thermometer.medium", text: "\(t) °C", tint: Theme.honey).font(.title3) }
                            if let sec = s.timerSeconds {
                                Button { model.timers.start(label: "\(recipe.title): step \(index + 1)", seconds: sec) } label: { Label("Start \(TimeTemp.clock(sec)) timer", systemImage: "timer") }
                                    .buttonStyle(MainButtonStyle()).frame(maxWidth: 300).accessibilityIdentifier("cook-timer")
                            }
                        }
                    }.padding(24).frame(maxWidth: .infinity, minHeight: geo.size.height)
                } }
            } else { Text("This recipe has no steps yet.").foregroundStyle(Theme.soft) }
            Spacer(minLength: 0)
            TimerStrip(center: model.timers).padding(.bottom, 8)
            HStack(spacing: 12) {
                Button { if index > 0 { index -= 1 } } label: { Label("Back", systemImage: "chevron.left") }.buttonStyle(SecondaryButtonStyle()).frame(width: 120)
                    .keyboardShortcut(.leftArrow, modifiers: []).disabled(index == 0)
                Button { if index < recipe.steps.count - 1 { index += 1 } else { dismiss() } } label: {
                    Label(index < recipe.steps.count - 1 ? "Next step" : "Finish", systemImage: index < recipe.steps.count - 1 ? "chevron.right" : "checkmark")
                }.buttonStyle(MainButtonStyle()).keyboardShortcut(.rightArrow, modifiers: []).accessibilityIdentifier("next-step")
            }.padding()
        }
        .background(Theme.paper)
        .gesture(DragGesture(minimumDistance: 40).onEnded { v in
            if v.translation.width < -40, index < recipe.steps.count - 1 { index += 1 }
            if v.translation.width > 40, index > 0 { index -= 1 }
        })
        .sheet(isPresented: $showVideos) { VideosSheet(recipe: recipe) }
        .sheet(isPresented: $showIngredients) {
            NavigationStack {
                List {
                    ForEach(recipe.ingredients) { g in
                        Section(g.name) { ForEach(g.items) { Text(IngredientParser.line($0, from: recipe.servings, to: servings)).font(.title3) } }
                    }
                }
                .navigationTitle("Ingredients")
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { showIngredients = false } } }
            }
            #if os(macOS)
            .frame(minWidth: 380, minHeight: 440)
            #endif
        }
        #if os(iOS)
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        #endif
    }
}

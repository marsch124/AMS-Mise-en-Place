import SwiftUI
import RecipeCore
#if canImport(UIKit)
import UIKit
#else
import AppKit
#endif

// 0.4 look: a warm paper page, white cards, and strong kitchen colours — every part of the app has its own.
extension Color {
    init(light: UInt32, dark: UInt32) {
        func c(_ v: UInt32) -> (Double, Double, Double) { (Double((v >> 16) & 255) / 255, Double((v >> 8) & 255) / 255, Double(v & 255) / 255) }
        #if canImport(UIKit)
        self = Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: c(dark).0, green: c(dark).1, blue: c(dark).2, alpha: 1) : UIColor(red: c(light).0, green: c(light).1, blue: c(light).2, alpha: 1) })
        #else
        self = Color(NSColor(name: nil) { $0.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? NSColor(red: c(dark).0, green: c(dark).1, blue: c(dark).2, alpha: 1) : NSColor(red: c(light).0, green: c(light).1, blue: c(light).2, alpha: 1) })
        #endif
    }
    init(hex v: UInt32) { self.init(light: v, dark: v) }
}

enum Theme {
    // Page
    static let paper = Color(light: 0xFBF4E9, dark: 0x1A1310)
    static let card = Color(light: 0xFFFFFF, dark: 0x2A201B)
    static let line = Color(light: 0xEADDCB, dark: 0x3A2D26)
    static let ink = Color(light: 0x2C1D16, dark: 0xF6EADD)
    static let soft = Color(light: 0x8B7466, dark: 0xB29C8C)
    // Kitchen colours (marks on paper get a lighter shade by night)
    static let tomato = Color(light: 0xD8432A, dark: 0xE65A40)     // main buttons, steps
    static let saffron = Color(light: 0xC98A0A, dark: 0xF0B232)    // times, timers, oven
    static let basil = Color(light: 0x3C8D40, dark: 0x6CC070)      // ingredients, ticks
    static let rose = Color(light: 0xD42E66, dark: 0xF0628F)       // recipes someone sent you, their tip
    static let blue = Color(light: 0x3558D6, dark: 0x7C95F0)       // servings
    static let plum = Color(light: 0x7B3F98, dark: 0xB585D0)       // notes in progress, videos
    static let paprika = Color(hex: 0xEE6B1C)

    // Names the older screens still use
    static let clay = tomato
    static let clayFill = tomato
    static let sage = basil
    static let honey = saffron

    static func serif(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font { .system(size: size, weight: weight, design: .serif) }
    static let titleFont = Font.system(.title2, design: .serif).weight(.bold)
    static let headFont = Font.system(.title3, design: .serif).weight(.bold)
}

/// One of the eight kinds: its name, picture and colour. Recipes with no kind use the "Dish" look.
struct KindLook: Identifiable, Hashable {
    let id: String; let name: String; let symbol: String; let hex: UInt32
    var color: Color { Color(hex: hex) }
    static let all: [KindLook] = [
        KindLook(id: "soup", name: "Soup", symbol: "cup.and.heat.waves.fill", hex: 0xD8432A),
        KindLook(id: "pasta", name: "Pasta", symbol: "fork.knife", hex: 0xE0960F),
        KindLook(id: "fish", name: "Fish", symbol: "fish.fill", hex: 0x2D6FB8),
        KindLook(id: "meat", name: "Meat", symbol: "flame.fill", hex: 0xEE6B1C),
        KindLook(id: "greens", name: "Greens", symbol: "carrot.fill", hex: 0x3C8D40),
        KindLook(id: "baking", name: "Baking", symbol: "oven.fill", hex: 0x7A4A2C),
        KindLook(id: "sweet", name: "Sweet", symbol: "birthday.cake.fill", hex: 0x7B3F98),
        KindLook(id: "morning", name: "Morning", symbol: "sun.horizon.fill", hex: 0x7F9A12),
    ]
    static let dish = KindLook(id: "", name: "Dish", symbol: "frying.pan.fill", hex: 0xC2502E)
    static func of(_ r: Recipe) -> KindLook { let k = RecipeKind.of(r); return all.first { $0.id == k } ?? dish }
}

/// A rounded square in full colour with a white symbol — every field and fact starts with one.
struct Badge: View {
    let symbol: String; let color: Color; var size: CGFloat = 30
    var body: some View {
        Image(systemName: symbol).font(.system(size: size * 0.5, weight: .semibold)).foregroundStyle(.white)
            .frame(width: size, height: size).background(color.gradient, in: RoundedRectangle(cornerRadius: size * 0.28))
            .accessibilityHidden(true)
    }
}

/// A part's heading: badge + serif title in the part's colour, optional things at the right.
struct SectionHead<Trailing: View>: View {
    let symbol: String; let title: String; let color: Color
    @ViewBuilder var trailing: Trailing
    var body: some View {
        HStack(spacing: 7) {
            Badge(symbol: symbol, color: color, size: 24)
            Text(title).font(Theme.headFont).foregroundStyle(color).accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            trailing
        }
    }
}
extension SectionHead where Trailing == EmptyView {
    init(symbol: String, title: String, color: Color) { self.init(symbol: symbol, title: title, color: color) { EmptyView() } }
}

/// Small heavy capitals, used for labels over a value.
struct Caps: View {
    let text: String; let color: Color; var size: CGFloat = 10.5
    init(_ text: String, _ color: Color, size: CGFloat = 10.5) { self.text = text; self.color = color; self.size = size }
    var body: some View { Text(text.uppercased()).font(.system(size: size, weight: .heavy)).tracking(0.8).foregroundStyle(color) }
}

/// The recipe's cover: its photo, or its kind's colour with a big soft symbol; the title sits on it in white.
struct Cover: View {
    let recipe: Recipe
    var height: CGFloat = 164
    var body: some View {
        let k = KindLook.of(recipe)
        ZStack(alignment: .bottomLeading) {
            if let p = recipe.heroPhoto {
                PhotoView(photo: p, maxPixel: 700)
                LinearGradient(colors: [.clear, .black.opacity(0.65)], startPoint: .center, endPoint: .bottom)
            } else {
                LinearGradient(colors: [k.color, k.color.opacity(0.78)], startPoint: .topLeading, endPoint: .bottomTrailing)
                Image(systemName: k.symbol).font(.system(size: height * 0.56)).foregroundStyle(.white.opacity(0.2))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing).offset(x: 14, y: -4)
            }
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    if recipe.unread { Pill(text: "New", color: Theme.rose) }
                    if recipe.status == .draft { Pill(text: "Notes", color: Theme.plum) }
                    Spacer(minLength: 0)
                    if recipe.favourite { Image(systemName: "star.fill").font(.system(size: 13)).foregroundStyle(.white).shadow(radius: 2) }
                }
                Spacer(minLength: 0)
                Text(recipe.title.isEmpty ? "Untitled" : recipe.title).font(Theme.serif(17)).foregroundStyle(.white)
                    .lineLimit(3).multilineTextAlignment(.leading).shadow(color: .black.opacity(recipe.heroPhoto == nil ? 0 : 0.4), radius: 3)
                Text(Cover.meta(recipe)).font(.system(size: 11, weight: .semibold)).foregroundStyle(.white.opacity(0.92))
            }.padding(9)
        }
        .frame(height: height).frame(maxWidth: .infinity).clipShape(RoundedRectangle(cornerRadius: 16))
    }
    static func meta(_ r: Recipe) -> String {
        var parts: [String] = []
        if r.totalMinutes > 0 { parts.append(TimeTemp.clock(r.totalMinutes * 60)) }
        parts.append("for \(r.servings)")
        return parts.joined(separator: " · ")
    }
}

struct Pill: View {
    let text: String; let color: Color
    var body: some View {
        Text(text.uppercased()).font(.system(size: 9.5, weight: .heavy)).tracking(0.7).foregroundStyle(color)
            .padding(.horizontal, 6).padding(.vertical, 2).background(.white, in: Capsule())
    }
}

/// Main button: full colour, never grey.
struct MainButtonStyle: ButtonStyle {
    var color: Color = Theme.tomato
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline).foregroundStyle(.white)
            .padding(.vertical, 11).padding(.horizontal, 16).frame(maxWidth: .infinity)
            .background(color.gradient.opacity(configuration.isPressed ? 0.8 : 1), in: RoundedRectangle(cornerRadius: 13))
    }
}

/// Second button: the colour's word on a soft ground of the same colour.
struct SecondaryButtonStyle: ButtonStyle {
    var color: Color = Theme.tomato
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline).foregroundStyle(color)
            .padding(.vertical, 11).padding(.horizontal, 16).frame(maxWidth: .infinity)
            .background(color.opacity(configuration.isPressed ? 0.26 : 0.15), in: RoundedRectangle(cornerRadius: 13))
    }
}

struct Chip: View {
    let symbol: String; let text: String; var tint: Color = Theme.tomato
    var body: some View {
        Label(text, systemImage: symbol).font(.footnote.weight(.semibold)).foregroundStyle(tint)
            .padding(.vertical, 4).padding(.horizontal, 9).background(tint.opacity(0.15), in: Capsule())
    }
}

extension View {
    /// A white card with a hairline edge.
    func card(_ radius: CGFloat = 13) -> some View {
        background(Theme.card, in: RoundedRectangle(cornerRadius: radius))
            .overlay(RoundedRectangle(cornerRadius: radius).stroke(Theme.line, lineWidth: 1))
    }
}

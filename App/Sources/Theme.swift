import SwiftUI
#if canImport(UIKit)
import UIKit
#else
import AppKit
#endif

// Soft terracotta, warm paper by day, a dark warm brown by night. Each part of the app keeps one colour for its marks.
extension Color {
    init(light: UInt32, dark: UInt32) {
        func c(_ v: UInt32) -> (Double, Double, Double) { (Double((v >> 16) & 255) / 255, Double((v >> 8) & 255) / 255, Double(v & 255) / 255) }
        #if canImport(UIKit)
        self = Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: c(dark).0, green: c(dark).1, blue: c(dark).2, alpha: 1) : UIColor(red: c(light).0, green: c(light).1, blue: c(light).2, alpha: 1) })
        #else
        self = Color(NSColor(name: nil) { $0.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? NSColor(red: c(dark).0, green: c(dark).1, blue: c(dark).2, alpha: 1) : NSColor(red: c(light).0, green: c(light).1, blue: c(light).2, alpha: 1) })
        #endif
    }
}

enum Theme {
    static let clay = Color(light: 0xB8664B, dark: 0xD9917A)       // main buttons, headings
    static let clayFill = Color(light: 0xC47A5F, dark: 0xB8664B)   // full-colour button fill
    static let paper = Color(light: 0xFBF5EE, dark: 0x1E1916)      // page
    static let card = Color(light: 0xF3E7DB, dark: 0x2A231F)       // cards, fields
    static let ink = Color(light: 0x3D2B22, dark: 0xF1E6DC)
    static let soft = Color(light: 0x8A6F60, dark: 0xB59C8D)
    static let sage = Color(light: 0x6F8B5E, dark: 0x9DB88C)       // ingredients, ticks
    static let honey = Color(light: 0xB98A2E, dark: 0xE0B65C)      // timers
    static let plum = Color(light: 0x8E5A78, dark: 0xC79BB4)       // notes in progress
}

struct MainButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline).foregroundStyle(.white)
            .padding(.vertical, 10).padding(.horizontal, 16).frame(maxWidth: .infinity)
            .background(Theme.clayFill.opacity(configuration.isPressed ? 0.8 : 1), in: RoundedRectangle(cornerRadius: 12))
    }
}

struct Chip: View {
    let symbol: String; let text: String; var tint: Color = Theme.clay
    var body: some View {
        Label(text, systemImage: symbol).font(.footnote).foregroundStyle(tint)
            .padding(.vertical, 3).padding(.horizontal, 8).background(tint.opacity(0.13), in: Capsule())
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline).foregroundStyle(Theme.clay)
            .padding(.vertical, 10).padding(.horizontal, 16).frame(maxWidth: .infinity)
            .background(Theme.clay.opacity(configuration.isPressed ? 0.22 : 0.13), in: RoundedRectangle(cornerRadius: 12))
    }
}

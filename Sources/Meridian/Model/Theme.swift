import AppKit
import SwiftUI

/// The app's base colour, drawn from 2026–27 colour forecasts. Each has a light
/// and a dark variant so it stays legible on Liquid Glass in either appearance.
enum AccentTheme: String, CaseIterable, Identifiable, Sendable {
    case luminous, teal, jade, mint, orange, pink, clay, espresso

    static let `default`: AccentTheme = .luminous

    var id: String { rawValue }

    var name: String {
        switch self {
        case .luminous: "Luminous Blue"
        case .teal: "Transformative Teal"
        case .jade: "Hidden Jade"
        case .mint: "Mint"
        case .orange: "Energy Orange"
        case .pink: "Pop Pink"
        case .clay: "Clay"
        case .espresso: "Espresso"
        }
    }

    /// Where the colour comes from, shown under the swatches in Settings.
    var note: String {
        switch self {
        case .luminous: "WGSN × Coloro Colour of the Year 2027"
        case .teal: "WGSN × Coloro Colour of the Year 2026"
        case .jade: "After Behr's 2026 Hidden Gem"
        case .mint: "#72E3AD"
        case .orange: "WGSN key colour, S/S 27"
        case .pink: "WGSN key colour, S/S 27"
        case .clay: "WGSN key colour, S/S 27"
        case .espresso: "After Benjamin Moore's 2026 Silhouette"
        }
    }

    var color: Color {
        switch self {
        case .luminous: Color(light: 0x2D5BEF, dark: 0x7393FF)
        case .teal: Color(light: 0x0E7C80, dark: 0x45BDB8)
        case .jade: Color(light: 0x3A8A6C, dark: 0x6FC7A1)
        // #72E3AD is too light for text on white, so light mode uses a deeper shade of the same hue.
        case .mint: Color(light: 0x1E995F, dark: 0x72E3AD)
        case .orange: Color(light: 0xD95420, dark: 0xFF8B57)
        case .pink: Color(light: 0xD23F78, dark: 0xFF7DAA)
        case .clay: Color(light: 0xA8664F, dark: 0xDB9A80)
        case .espresso: Color(light: 0x4B423C, dark: 0xB3A79E)
        }
    }

    /// The colour shown in the Settings swatch. Mint shows its true shade in both appearances.
    var swatch: Color {
        self == .mint ? Color(hex: 0x72E3AD) : color
    }

    /// Reads a stored value, mapping the original theme names onto the new palette.
    init?(stored: String) {
        let legacy: [String: AccentTheme] = [
            "lagoon": .teal, "indigo": .luminous, "coral": .orange, "sage": .jade, "graphite": .espresso,
        ]
        guard let theme = AccentTheme(rawValue: stored) ?? legacy[stored] else { return nil }
        self = theme
    }
}

/// Fixed colours used around the clocks, independent of the accent.
enum Palette {
    static let sun = Color(light: 0xE8932A, dark: 0xFFC15E)
    static let moon = Color(light: 0x5B6BC9, dark: 0x9AA8F0)

}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }

    /// A colour that switches with the system appearance.
    init(light: UInt32, dark: UInt32) {
        self.init(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            return NSColor(Color(hex: isDark ? dark : light))
        })
    }
}

/// How each clock is labelled in the menu bar.
enum MenuBarStyle: String, CaseIterable, Identifiable, Sendable {
    case code, city, timeOnly

    var id: String { rawValue }

    var title: String {
        switch self {
        case .code: "Code"
        case .city: "City"
        case .timeOnly: "Time Only"
        }
    }
}

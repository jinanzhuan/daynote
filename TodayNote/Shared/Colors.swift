import SwiftUI

extension Color {
    /// 历史未完成项的琥珀色强调，深浅色模式各取合适值。
    static let amberAccent = Color(nsColor: NSColor(name: nil) { appearance in
        let isDark = appearance.name == .darkAqua
            || appearance.name == .vibrantDark
            || appearance.name == .accessibilityHighContrastDarkAqua
        return isDark
            ? NSColor(srgbRed: 0.98, green: 0.72, blue: 0.28, alpha: 1)
            : NSColor(srgbRed: 0.80, green: 0.50, blue: 0.02, alpha: 1)
    })
}

extension ShapeStyle where Self == Color {
    static var amberAccent: Color { .amberAccent }
}

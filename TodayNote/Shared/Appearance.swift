import SwiftUI

/// 外观偏好：跟随系统 / 浅色 / 深色，作用于便签和主窗口。
struct AppearancePreference: ViewModifier {
    @AppStorage("appearance.mode") private var mode = 0

    func body(content: Content) -> some View {
        content.preferredColorScheme(mode == 1 ? .light : mode == 2 ? .dark : nil)
    }
}

extension View {
    func appAppearance() -> some View {
        modifier(AppearancePreference())
    }
}

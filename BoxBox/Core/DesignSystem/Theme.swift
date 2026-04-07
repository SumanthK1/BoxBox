import SwiftUI

enum BoxBoxTheme {}

struct BoxBoxScreenModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .safeAreaInset(edge: .bottom) {
                Color.clear.frame(height: 76)
            }
            .background(BoxBoxTheme.Colors.background.ignoresSafeArea())
    }
}

extension View {
    func boxBoxScreen() -> some View {
        modifier(BoxBoxScreenModifier())
    }
}

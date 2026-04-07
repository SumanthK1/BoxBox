import SwiftUI

struct BoxBoxCard<Content: View>: View {
    let padding: CGFloat
    @ViewBuilder private let content: Content

    init(
        padding: CGFloat = BoxBoxTheme.Spacing.card,
        @ViewBuilder content: () -> Content
    ) {
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: BoxBoxTheme.Spacing.stack) {
            content
        }
        .padding(padding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            BoxBoxTheme.Colors.surface,
            in: RoundedRectangle(cornerRadius: BoxBoxTheme.Radius.card, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: BoxBoxTheme.Radius.card, style: .continuous)
                .stroke(BoxBoxTheme.Colors.border, lineWidth: 1)
        )
    }
}

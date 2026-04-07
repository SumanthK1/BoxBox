import SwiftUI

struct LoadingStateView: View {
    let title: String

    var body: some View {
        BoxBoxCard {
            HStack(spacing: 14) {
                ProgressView()
                    .tint(BoxBoxTheme.Colors.accent)
                Text(title)
                    .font(BoxBoxTheme.Typography.cardTitle)
                    .foregroundStyle(BoxBoxTheme.Colors.textPrimary)
            }
        }
    }
}

struct ErrorStateView: View {
    let title: String
    let message: String
    let actionTitle: String
    let action: () -> Void

    var body: some View {
        BoxBoxCard {
            Text(title)
                .font(BoxBoxTheme.Typography.cardTitle)
                .foregroundStyle(BoxBoxTheme.Colors.textPrimary)
            Text(message)
                .font(BoxBoxTheme.Typography.subheadline)
                .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
            Button(actionTitle, action: action)
                .buttonStyle(.borderedProminent)
                .tint(BoxBoxTheme.Colors.accent)
        }
    }
}

struct EmptyStateView: View {
    let title: String
    let message: String

    var body: some View {
        BoxBoxCard {
            Text(title)
                .font(BoxBoxTheme.Typography.cardTitle)
                .foregroundStyle(BoxBoxTheme.Colors.textPrimary)
            Text(message)
                .font(BoxBoxTheme.Typography.subheadline)
                .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
        }
    }
}

import SwiftUI

struct SectionHeader: View {
    let eyebrow: String?
    let title: String
    let subtitle: String?

    init(_ title: String, eyebrow: String? = nil, subtitle: String? = nil) {
        self.eyebrow = eyebrow
        self.title = title
        self.subtitle = subtitle
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let eyebrow {
                Text(eyebrow.uppercased())
                    .font(BoxBoxTheme.Typography.captionStrong)
                    .foregroundStyle(BoxBoxTheme.Colors.secondaryAccent)
            }

            Text(title)
                .font(BoxBoxTheme.Typography.sectionTitle)
                .foregroundStyle(BoxBoxTheme.Colors.textPrimary)

            if let subtitle {
                Text(subtitle)
                    .font(BoxBoxTheme.Typography.subheadline)
                    .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
            }
        }
    }
}

struct InsightPill: View {
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(BoxBoxTheme.Typography.caption)
                .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
            Text(value)
                .font(BoxBoxTheme.Typography.cardTitle)
                .foregroundStyle(BoxBoxTheme.Colors.textPrimary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(BoxBoxTheme.Colors.surfaceRaised, in: Capsule(style: .continuous))
    }
}

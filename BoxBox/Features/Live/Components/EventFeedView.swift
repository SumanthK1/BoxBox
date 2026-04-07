import SwiftUI

struct EventFeedView: View {
    let events: [LiveEvent]

    var body: some View {
        VStack(spacing: BoxBoxTheme.Spacing.section) {
            BoxBoxCard {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Race Control Feed")
                            .font(BoxBoxTheme.Typography.sectionTitle)
                            .foregroundStyle(BoxBoxTheme.Colors.textPrimary)
                        Text("Newest first, normalized for quick scanning.")
                            .font(BoxBoxTheme.Typography.subheadline)
                            .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
                    }

                    Spacer()

                    Text("\(events.count) events")
                        .font(BoxBoxTheme.Typography.captionStrong)
                        .foregroundStyle(BoxBoxTheme.Colors.secondaryAccent)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(BoxBoxTheme.Colors.secondaryAccent.opacity(0.14), in: Capsule())
                }
            }

            ForEach(events) { event in
                BoxBoxCard {
                    HStack(alignment: .top, spacing: 14) {
                        Image(systemName: event.eventIconName)
                            .font(.headline)
                            .foregroundStyle(BoxBoxTheme.Colors.accent)
                            .frame(width: 40, height: 40)
                            .background(BoxBoxTheme.Colors.accent.opacity(0.14), in: Circle())

                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(event.eventTypeLabel)
                                    .font(BoxBoxTheme.Typography.captionStrong)
                                    .foregroundStyle(BoxBoxTheme.Colors.secondaryAccent)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(BoxBoxTheme.Colors.secondaryAccent.opacity(0.12), in: Capsule())

                                Text("Lap \(event.lap)")
                                    .font(BoxBoxTheme.Typography.captionStrong)
                                    .foregroundStyle(BoxBoxTheme.Colors.textSecondary)

                                Spacer()
                                Text(event.timestampUTC.formatted(date: .omitted, time: .shortened))
                                    .font(BoxBoxTheme.Typography.caption)
                                    .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
                            }

                            Text(event.title)
                                .font(BoxBoxTheme.Typography.cardTitle)
                                .foregroundStyle(BoxBoxTheme.Colors.textPrimary)

                            Text(event.subtitle)
                                .font(BoxBoxTheme.Typography.subheadline)
                                .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
                        }
                    }
                }
            }
        }
    }
}

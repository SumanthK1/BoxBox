import SwiftUI

struct PitStopsView: View {
    let fastestStop: FastestPitStop
    let stops: [PitStop]

    var body: some View {
        VStack(spacing: BoxBoxTheme.Spacing.section) {
            BoxBoxCard {
                SectionHeader("Fastest Stop", subtitle: "Quickest service in the current stop list")
                HStack {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(fastestStop.driverCode)
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .foregroundStyle(BoxBoxTheme.Colors.textPrimary)
                        Text("Lap \(fastestStop.lap)")
                            .font(BoxBoxTheme.Typography.subheadline)
                            .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
                    }

                    Spacer()

                    Text(fastestStop.durationText)
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .foregroundStyle(BoxBoxTheme.Colors.success)
                }
            }
            .background(
                LinearGradient(
                    colors: [
                        BoxBoxTheme.Colors.surface,
                        BoxBoxTheme.Colors.surfaceRaised.opacity(0.95)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: BoxBoxTheme.Radius.card, style: .continuous)
            )

            BoxBoxCard {
                SectionHeader("Pit Stops", subtitle: "\(stops.count) recorded stops, newest activity prioritized for quick scanning")
                ForEach(stops) { stop in
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 8) {
                                Text(stop.driverCode)
                                    .font(BoxBoxTheme.Typography.cardTitle)
                                    .foregroundStyle(BoxBoxTheme.Colors.textPrimary)

                                Text("Lap \(stop.lap)")
                                    .font(BoxBoxTheme.Typography.captionStrong)
                                    .foregroundStyle(BoxBoxTheme.Colors.secondaryAccent)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(BoxBoxTheme.Colors.secondaryAccent.opacity(0.12), in: Capsule())
                            }

                            Text(stop.compoundChangeText)
                                .font(BoxBoxTheme.Typography.subheadline)
                                .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 8) {
                            Text(stop.durationText)
                                .font(.system(size: 20, weight: .bold, design: .rounded))
                                .foregroundStyle(BoxBoxTheme.Colors.textPrimary)
                            HStack(spacing: 6) {
                                CompoundBadge(compound: stop.fromCompound)
                                Image(systemName: "arrow.right")
                                    .font(.caption2)
                                    .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
                                CompoundBadge(compound: stop.toCompound)
                            }
                        }
                    }
                    if stop.id != stops.last?.id {
                        Divider().overlay(BoxBoxTheme.Colors.border)
                    }
                }
            }
        }
    }
}

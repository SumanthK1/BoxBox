import SwiftUI

struct TireStrategyView: View {
    let rows: [DriverStintRow]

    var body: some View {
        BoxBoxCard {
            SectionHeader("Tires", subtitle: "Per-driver stint timeline with current compound and lap spans")
            ForEach(rows) { row in
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("P\(row.position) • \(row.driverCode)")
                                .font(BoxBoxTheme.Typography.cardTitle)
                                .foregroundStyle(BoxBoxTheme.Colors.textPrimary)
                            Text("Current compound • \(row.stints.count) stints")
                                .font(BoxBoxTheme.Typography.caption)
                                .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
                        }
                        Spacer()
                        CompoundBadge(compound: row.currentCompound, emphasis: true)
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(row.stints) { stint in
                                VStack(alignment: .leading, spacing: 10) {
                                    HStack {
                                        CompoundBadge(compound: stint.compound)
                                        Spacer(minLength: 0)
                                        Text("\(stint.lapCount) laps")
                                            .font(.caption2.weight(.semibold))
                                            .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
                                    }

                                    Text("L\(stint.lapStart)-L\(stint.lapEnd)")
                                        .font(BoxBoxTheme.Typography.captionStrong)
                                        .foregroundStyle(BoxBoxTheme.Colors.textPrimary)
                                }
                                .frame(width: max(CGFloat(stint.lapCount) * 10, 88), alignment: .leading)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 12)
                                .background(
                                    compoundColor(stint.compound).opacity(0.18),
                                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                                )
                            }
                        }
                    }

                    HStack(spacing: 10) {
                        timelineMetaChip(title: "Covered", value: "\(row.totalLapsCovered) laps")
                        timelineMetaChip(title: "Latest", value: row.currentCompound.rawValue)
                    }
                }
                if row.id != rows.last?.id {
                    Divider().overlay(BoxBoxTheme.Colors.border)
                }
            }
        }
    }

    private func compoundColor(_ compound: TireCompound) -> Color {
        switch compound {
        case .soft: return .red
        case .medium: return .yellow
        case .hard: return .white
        case .intermediate: return .green
        case .wet: return .blue
        case .unknown: return BoxBoxTheme.Colors.textSecondary
        }
    }

    private func timelineMetaChip(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(BoxBoxTheme.Typography.caption)
                .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
            Text(value)
                .font(BoxBoxTheme.Typography.captionStrong)
                .foregroundStyle(BoxBoxTheme.Colors.textPrimary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(BoxBoxTheme.Colors.surfaceRaised, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

struct CompoundBadge: View {
    let compound: TireCompound
    var emphasis: Bool = false

    var body: some View {
        Text(emphasis ? compound.rawValue : String(compound.rawValue.prefix(1)))
            .font(emphasis ? BoxBoxTheme.Typography.captionStrong : .caption.weight(.bold))
            .foregroundStyle(textColor)
            .padding(.horizontal, emphasis ? 12 : 10)
            .padding(.vertical, 6)
            .background(color, in: Capsule(style: .continuous))
    }

    private var color: Color {
        switch compound {
        case .soft: return .red
        case .medium: return .yellow
        case .hard: return .white
        case .intermediate: return .green
        case .wet: return .blue
        case .unknown: return BoxBoxTheme.Colors.textSecondary
        }
    }

    private var textColor: Color {
        .black
    }
}

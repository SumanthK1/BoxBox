import SwiftUI

struct HomeView: View {
    @StateObject private var viewModel: HomeViewModel
    private let onSelectTab: (AppTab) -> Void

    init(
        service: HomeServicing,
        preferencesStore: UserPreferencesStore,
        onSelectTab: @escaping (AppTab) -> Void = { _ in }
    ) {
        _viewModel = StateObject(wrappedValue: HomeViewModel(service: service, preferencesStore: preferencesStore))
        self.onSelectTab = onSelectTab
    }

    init(
        viewModel: HomeViewModel,
        onSelectTab: @escaping (AppTab) -> Void = { _ in }
    ) {
        _viewModel = StateObject(wrappedValue: viewModel)
        self.onSelectTab = onSelectTab
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BoxBoxTheme.Spacing.section) {
                content
            }
            .padding(BoxBoxTheme.Spacing.screen)
        }
        .navigationTitle("Home")
        .boxBoxScreen()
        .task {
            if case .idle = viewModel.state {
                await viewModel.load()
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .idle, .loading:
            LoadingStateView(title: "Loading the next race weekend...")
        case .empty(let message):
            EmptyStateView(title: "No weekend yet", message: message)
        case .failed(let message):
            ErrorStateView(title: "Unable to load Home", message: message, actionTitle: "Retry") {
                Task { await viewModel.load() }
            }
        case .loaded(let data):
            heroCard(for: data)
            quickLinksCard
            favoritesCard
            scheduleCard(for: data)
        }
    }

    private func heroCard(for data: HomeScreenData) -> some View {
        BoxBoxCard {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Round \(data.grandPrix.round)")
                            .font(BoxBoxTheme.Typography.captionStrong)
                            .foregroundStyle(BoxBoxTheme.Colors.secondaryAccent)

                        Text(data.grandPrix.name)
                            .font(.system(size: 30, weight: .bold, design: .rounded))
                            .foregroundStyle(BoxBoxTheme.Colors.textPrimary)

                        Label(data.grandPrix.circuitName, systemImage: "flag.checkered")
                            .font(BoxBoxTheme.Typography.subheadline)
                            .foregroundStyle(BoxBoxTheme.Colors.textSecondary)

                        Label(data.grandPrix.country, systemImage: "globe.asia.australia.fill")
                            .font(BoxBoxTheme.Typography.subheadline)
                            .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
                    }

                    Spacer()

                    statusBadge(text: data.weekendStatusText, color: badgeColor(for: data.nextSession.status))
                }

                nextSessionPanel(for: data.nextSession)

                HStack(spacing: 12) {
                    heroMetric(
                        title: "Weekend Type",
                        value: data.isSprintWeekend ? "Sprint" : "Standard"
                    )
                    heroMetric(
                        title: "Timezone",
                        value: TimeZone.current.identifier.replacingOccurrences(of: "_", with: " ")
                    )
                }
            }
        }
        .background(
            LinearGradient(
                colors: [
                    BoxBoxTheme.Colors.surface,
                    BoxBoxTheme.Colors.surfaceRaised.opacity(0.95),
                    BoxBoxTheme.Colors.background
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: BoxBoxTheme.Radius.card, style: .continuous)
        )
    }

    private var quickLinksCard: some View {
        BoxBoxCard {
            SectionHeader("Quick Links", subtitle: "Jump straight into the rest of the race weekend")
            HStack(spacing: 12) {
                quickLinkButton(
                    title: "Circuit",
                    subtitle: "Track guide",
                    systemImage: "map.fill",
                    tab: .circuit
                )
                quickLinkButton(
                    title: "Form",
                    subtitle: "Driver trends",
                    systemImage: "chart.line.uptrend.xyaxis",
                    tab: .form
                )
                quickLinkButton(
                    title: "Live",
                    subtitle: "Race center",
                    systemImage: "dot.radiowaves.left.and.right",
                    tab: .live
                )
            }
        }
    }

    private var favoritesCard: some View {
        BoxBoxCard {
            SectionHeader("Favorites")
            HStack(spacing: 12) {
                favoriteMetric(label: "Driver", value: viewModel.favoriteDriverLabel)
                favoriteMetric(label: "Team", value: viewModel.favoriteTeamLabel)
            }

            if !viewModel.favoriteConfigured {
                Text("Set your favorite driver and team in the Form tab to personalize race weekends.")
                    .font(BoxBoxTheme.Typography.subheadline)
                    .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
            }
        }
    }

    private func scheduleCard(for data: HomeScreenData) -> some View {
        BoxBoxCard {
            SectionHeader(
                "Weekend Schedule",
                subtitle: data.isSprintWeekend
                    ? "Sprint weekend sessions are included and shown in your local timezone."
                    : "All sessions shown in your local timezone."
            )

            ForEach(data.sortedSessions) { session in
                weekendScheduleRow(session: session, isNext: session.id == data.nextSession.id)

                if session.id != data.sortedSessions.last?.id {
                    Divider().overlay(BoxBoxTheme.Colors.border)
                }
            }
        }
    }

    private func nextSessionPanel(for session: WeekendSession) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Next Session")
                        .font(BoxBoxTheme.Typography.captionStrong)
                        .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
                    Text(session.name)
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundStyle(BoxBoxTheme.Colors.textPrimary)
                    Text("\(session.localDateText) at \(session.localTimeText)")
                        .font(BoxBoxTheme.Typography.subheadline)
                        .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
                }

                Spacer()

                HomeCountdownView(targetDate: session.startTimeUTC)
            }

            HStack(spacing: 12) {
                infoChip(title: "Type", value: session.sessionTypeDisplay)

                if let endTime = session.endLocalTimeText {
                    infoChip(title: "Window", value: "\(session.localTimeText)-\(endTime)")
                }

                if session.isSprintVariant {
                    infoChip(title: "Variant", value: "Sprint")
                }
            }
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [
                    BoxBoxTheme.Colors.accent.opacity(0.22),
                    BoxBoxTheme.Colors.surfaceRaised.opacity(0.95)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(BoxBoxTheme.Colors.border, lineWidth: 1)
        )
    }

    private func heroMetric(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(BoxBoxTheme.Typography.captionStrong)
                .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
            Text(value)
                .font(BoxBoxTheme.Typography.cardTitle)
                .foregroundStyle(BoxBoxTheme.Colors.textPrimary)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(BoxBoxTheme.Colors.surfaceRaised.opacity(0.9), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func favoriteMetric(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(BoxBoxTheme.Typography.captionStrong)
                .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
            Text(value)
                .font(BoxBoxTheme.Typography.cardTitle)
                .foregroundStyle(BoxBoxTheme.Colors.textPrimary)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(BoxBoxTheme.Colors.surfaceRaised, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func quickLinkButton(title: String, subtitle: String, systemImage: String, tab: AppTab) -> some View {
        Button {
            onSelectTab(tab)
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: systemImage)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(BoxBoxTheme.Colors.accent)
                Text(title)
                    .font(BoxBoxTheme.Typography.cardTitle)
                    .foregroundStyle(BoxBoxTheme.Colors.textPrimary)
                Text(subtitle)
                    .font(BoxBoxTheme.Typography.caption)
                    .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
            }
            .frame(maxWidth: .infinity, minHeight: 110, alignment: .topLeading)
            .padding(14)
            .background(BoxBoxTheme.Colors.surfaceRaised, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func weekendScheduleRow(session: WeekendSession, isNext: Bool) -> some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text(session.name)
                    .font(BoxBoxTheme.Typography.cardTitle)
                    .foregroundStyle(BoxBoxTheme.Colors.textPrimary)

                Text(session.localDateText)
                    .font(BoxBoxTheme.Typography.subheadline)
                    .foregroundStyle(BoxBoxTheme.Colors.textSecondary)

                HStack(spacing: 8) {
                    Label(session.localTimeText, systemImage: "clock")
                        .font(BoxBoxTheme.Typography.caption)
                        .foregroundStyle(BoxBoxTheme.Colors.textSecondary)

                    if let endTime = session.endLocalTimeText {
                        Text("to \(endTime)")
                            .font(BoxBoxTheme.Typography.caption)
                            .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
                    }
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 8) {
                if isNext {
                    statusBadge(text: "Next", color: BoxBoxTheme.Colors.accent)
                }

                if session.isSprintVariant {
                    statusBadge(text: session.name, color: BoxBoxTheme.Colors.warning)
                } else {
                    statusBadge(text: session.sessionTypeDisplay, color: BoxBoxTheme.Colors.secondaryAccent)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func infoChip(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(BoxBoxTheme.Typography.caption)
                .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
            Text(value)
                .font(BoxBoxTheme.Typography.captionStrong)
                .foregroundStyle(BoxBoxTheme.Colors.textPrimary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(BoxBoxTheme.Colors.background.opacity(0.28), in: Capsule(style: .continuous))
    }

    private func statusBadge(text: String, color: Color) -> some View {
        Text(text)
            .font(BoxBoxTheme.Typography.captionStrong)
            .foregroundStyle(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(color.opacity(0.12), in: Capsule(style: .continuous))
    }

    private func badgeColor(for status: SessionStatus) -> Color {
        switch status {
        case .live:
            return BoxBoxTheme.Colors.success
        case .completed:
            return BoxBoxTheme.Colors.textSecondary
        case .upcoming, .scheduled:
            return BoxBoxTheme.Colors.accent
        }
    }
}

private struct HomeCountdownView: View {
    let targetDate: Date

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let countdown = countdownComponents(from: context.date)

            HStack(spacing: 8) {
                countdownPill(value: countdown.days, label: "D")
                countdownPill(value: countdown.hours, label: "H")
                countdownPill(value: countdown.minutes, label: "M")
            }
        }
    }

    private func countdownPill(value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(BoxBoxTheme.Colors.textPrimary)
            Text(label)
                .font(BoxBoxTheme.Typography.captionStrong)
                .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
        }
        .frame(width: 58, height: 64)
        .background(BoxBoxTheme.Colors.background.opacity(0.35), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func countdownComponents(from currentDate: Date) -> (days: String, hours: String, minutes: String) {
        let remaining = max(Int(targetDate.timeIntervalSince(currentDate)), 0)
        let days = remaining / 86_400
        let hours = (remaining % 86_400) / 3_600
        let minutes = (remaining % 3_600) / 60

        return (
            days: String(format: "%02d", days),
            hours: String(format: "%02d", hours),
            minutes: String(format: "%02d", minutes)
        )
    }
}

private struct HomeView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            NavigationStack {
                HomeView(
                    viewModel: HomeViewModel(
                        previewState: .loaded(previewData),
                        preferencesStore: previewPreferencesStore
                    )
                )
            }
            .preferredColorScheme(.dark)
            .previewDisplayName("Loaded")

            NavigationStack {
                HomeView(
                    viewModel: HomeViewModel(
                        previewState: .loading,
                        preferencesStore: UserPreferencesStore(defaults: previewDefaults("loading"))
                    )
                )
            }
            .preferredColorScheme(.dark)
            .previewDisplayName("Loading")

            NavigationStack {
                HomeView(
                    viewModel: HomeViewModel(
                        previewState: .empty("No upcoming race was returned by the mock service."),
                        preferencesStore: UserPreferencesStore(defaults: previewDefaults("empty"))
                    )
                )
            }
            .preferredColorScheme(.dark)
            .previewDisplayName("Empty")

            NavigationStack {
                HomeView(
                    viewModel: HomeViewModel(
                        previewState: .failed("The mock service intentionally failed for this preview."),
                        preferencesStore: UserPreferencesStore(defaults: previewDefaults("error"))
                    )
                )
            }
            .preferredColorScheme(.dark)
            .previewDisplayName("Error")
        }
    }

    private static let previewData = HomeScreenData(
        grandPrix: GrandPrix(
            id: "2026-japanese-grand-prix",
            name: "Japanese Grand Prix",
            circuitName: "Suzuka Circuit",
            country: "Japan",
            round: 4
        ),
        nextSession: WeekendSession(
            id: "2026-japanese-grand-prix-sprint",
            name: "Sprint",
            startTimeUTC: Date().addingTimeInterval(172_800),
            endTimeUTC: Date().addingTimeInterval(176_400),
            status: .upcoming,
            sessionType: "sprint"
        ),
        sessions: [
            WeekendSession(
                id: "2026-japanese-grand-prix-fp1",
                name: "FP1",
                startTimeUTC: Date().addingTimeInterval(-86_400),
                endTimeUTC: Date().addingTimeInterval(-82_800),
                status: .completed,
                sessionType: "fp1"
            ),
            WeekendSession(
                id: "2026-japanese-grand-prix-sprint-shootout",
                name: "Sprint Shootout",
                startTimeUTC: Date().addingTimeInterval(43_200),
                endTimeUTC: Date().addingTimeInterval(45_840),
                status: .upcoming,
                sessionType: "sprint_shootout"
            ),
            WeekendSession(
                id: "2026-japanese-grand-prix-sprint",
                name: "Sprint",
                startTimeUTC: Date().addingTimeInterval(172_800),
                endTimeUTC: Date().addingTimeInterval(176_400),
                status: .upcoming,
                sessionType: "sprint"
            ),
            WeekendSession(
                id: "2026-japanese-grand-prix-qualifying",
                name: "Qualifying",
                startTimeUTC: Date().addingTimeInterval(216_000),
                endTimeUTC: Date().addingTimeInterval(219_600),
                status: .upcoming,
                sessionType: "qualifying"
            ),
            WeekendSession(
                id: "2026-japanese-grand-prix-race",
                name: "Race",
                startTimeUTC: Date().addingTimeInterval(302_400),
                endTimeUTC: Date().addingTimeInterval(309_600),
                status: .upcoming,
                sessionType: "race"
            )
        ]
    )

    private static let previewPreferencesStore: UserPreferencesStore = {
        let defaults = previewDefaults("loaded")
        defaults.set("lando_norris", forKey: "favorite_driver_id")
        defaults.set("McLaren", forKey: "favorite_team_id")
        return UserPreferencesStore(defaults: defaults)
    }()

    private static func previewDefaults(_ suffix: String) -> UserDefaults {
        UserDefaults(suiteName: "HomeViewPreview.\(suffix)") ?? .standard
    }
}

import SwiftUI

struct FormView: View {
    @StateObject private var viewModel: FormViewModel

    init(service: FormServicing, preferencesStore: UserPreferencesStore) {
        _viewModel = StateObject(wrappedValue: FormViewModel(service: service, preferencesStore: preferencesStore))
    }

    init(viewModel: FormViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BoxBoxTheme.Spacing.section) {
                driverPicker
                content
            }
            .padding(BoxBoxTheme.Spacing.screen)
        }
        .navigationTitle("Form")
        .boxBoxScreen()
        .task {
            if case .idle = viewModel.state {
                await viewModel.load()
            }
        }
    }

    private var driverPicker: some View {
        BoxBoxCard {
            SectionHeader("Driver Picker", subtitle: "Compare recent race and qualifying form at a glance")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(viewModel.drivers, id: \.id) { driver in
                        let isSelected = viewModel.selectedDriverID == driver.id
                        let isFavorite = viewModel.isFavorite(driver)

                        Button {
                            viewModel.selectDriver(driver)
                        } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(driver.code)
                                        .font(.system(size: 18, weight: .bold, design: .rounded))

                                    if isFavorite {
                                        Image(systemName: "star.fill")
                                            .font(.caption)
                                    }
                                }

                                Text(driver.name)
                                    .font(BoxBoxTheme.Typography.subheadline)
                                    .lineLimit(1)
                                Text(driver.team)
                                    .font(BoxBoxTheme.Typography.caption)
                                    .lineLimit(1)
                            }
                            .foregroundStyle(isSelected ? .white : BoxBoxTheme.Colors.textPrimary)
                            .frame(width: 136, alignment: .leading)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 14)
                            .background(
                                isSelected ? BoxBoxTheme.Colors.accent : BoxBoxTheme.Colors.surfaceRaised,
                                in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .idle, .loading:
            LoadingStateView(title: "Loading driver form...")
        case .empty(let message):
            EmptyStateView(title: "No driver selected", message: message)
        case .failed(let message):
            ErrorStateView(title: "Unable to load Form", message: message, actionTitle: "Retry") {
                Task { await viewModel.load() }
            }
        case .loaded(let data):
            summaryCard(for: data.driver)
            insightsCard(for: data.insights)
            raceResultsCard(results: data.recentRaceResults)
            qualifyingResultsCard(results: data.recentQualifyingResults)
        }
    }

    private func summaryCard(for driver: DriverSummary) -> some View {
        BoxBoxCard {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(driver.team.uppercased())
                            .font(BoxBoxTheme.Typography.captionStrong)
                            .foregroundStyle(BoxBoxTheme.Colors.secondaryAccent)

                        Text(driver.name)
                            .font(.system(size: 30, weight: .bold, design: .rounded))
                            .foregroundStyle(BoxBoxTheme.Colors.textPrimary)

                        Text("\(driver.standingText) • \(driver.pointsText)")
                            .font(BoxBoxTheme.Typography.subheadline)
                            .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
                    }

                    Spacer()

                    if let selectedDriver = viewModel.selectedDriverOption, viewModel.isFavorite(selectedDriver) {
                        Image(systemName: "star.fill")
                            .font(.headline)
                            .foregroundStyle(BoxBoxTheme.Colors.warning)
                            .padding(12)
                            .background(BoxBoxTheme.Colors.warning.opacity(0.12), in: Circle())
                    }
                }

                HStack(spacing: 12) {
                    summaryMetric(title: "Teammate", value: driver.teammate)
                    summaryMetric(title: "Points", value: "\(driver.points)")
                }

                let isFavorite = viewModel.selectedDriverOption.map(viewModel.isFavorite) == true

                if isFavorite {
                    Text("This driver and team are currently set as your favorites.")
                        .font(BoxBoxTheme.Typography.subheadline)
                        .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
                }

                HStack(spacing: 10) {
                    if isFavorite {
                        Button("Remove Favorite") {
                            viewModel.removeFavorite()
                        }
                        .buttonStyle(.bordered)
                        .tint(BoxBoxTheme.Colors.danger)
                    } else {
                        Button("Save Favorite") {
                            viewModel.makeFavorite()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(BoxBoxTheme.Colors.accent)
                    }
                }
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
    }

    private func summaryMetric(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(BoxBoxTheme.Typography.caption)
                .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
            Text(value)
                .font(BoxBoxTheme.Typography.cardTitle)
                .foregroundStyle(BoxBoxTheme.Colors.textPrimary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(BoxBoxTheme.Colors.surfaceRaised, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func raceResultsCard(results: [RaceResult]) -> some View {
        BoxBoxCard {
            SectionHeader("Last 5 Race Results", subtitle: "Finishing position, points scored, and race status")
            ForEach(results) { result in
                resultRow(
                    grandPrix: result.grandPrix,
                    primaryValue: result.positionText,
                    secondaryValue: result.pointsText,
                    tag: result.status,
                    accentColor: result.isDNF ? BoxBoxTheme.Colors.danger : BoxBoxTheme.Colors.success
                )

                if result.id != results.last?.id {
                    Divider().overlay(BoxBoxTheme.Colors.border)
                }
            }
        }
    }

    private func qualifyingResultsCard(results: [QualifyingResult]) -> some View {
        BoxBoxCard {
            SectionHeader("Last 5 Qualifying Results", subtitle: "Grid-building pace from the last five sessions")
            ForEach(results) { result in
                resultRow(
                    grandPrix: result.grandPrix,
                    primaryValue: result.positionText,
                    secondaryValue: result.session,
                    tag: "Qualifying",
                    accentColor: BoxBoxTheme.Colors.secondaryAccent
                )

                if result.id != results.last?.id {
                    Divider().overlay(BoxBoxTheme.Colors.border)
                }
            }
        }
    }

    private func resultRow(
        grandPrix: String,
        primaryValue: String,
        secondaryValue: String,
        tag: String,
        accentColor: Color
    ) -> some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(grandPrix)
                    .font(BoxBoxTheme.Typography.cardTitle)
                    .foregroundStyle(BoxBoxTheme.Colors.textPrimary)

                Text(secondaryValue)
                    .font(BoxBoxTheme.Typography.subheadline)
                    .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 6) {
                Text(primaryValue)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(BoxBoxTheme.Colors.textPrimary)

                Text(tag)
                    .font(BoxBoxTheme.Typography.captionStrong)
                    .foregroundStyle(accentColor)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(accentColor.opacity(0.12), in: Capsule(style: .continuous))
            }
        }
        .padding(.vertical, 2)
    }

    private func insightsCard(for insights: FormInsights) -> some View {
        BoxBoxCard {
            SectionHeader("Insights", subtitle: "Recent form indicators calculated from the last five events")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    InsightPill(label: "Avg Race Finish", value: insights.avgRaceFinishText)
                    InsightPill(label: "Avg Quali", value: insights.avgQualiText)
                    InsightPill(label: "Positions Gained", value: insights.avgPositionsGainedText)
                }
            }
        }
    }
}

private struct FormView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            NavigationStack {
                FormView(
                    viewModel: FormViewModel(
                        previewState: .loaded(norrisResponse),
                        drivers: drivers,
                        selectedDriverID: "lando_norris",
                        preferencesStore: favoritePreferences
                    )
                )
            }
            .preferredColorScheme(.dark)
            .previewDisplayName("Loaded")

            NavigationStack {
                FormView(
                    viewModel: FormViewModel(
                        previewState: .loading,
                        drivers: drivers,
                        selectedDriverID: "max_verstappen",
                        preferencesStore: UserPreferencesStore(defaults: previewDefaults("loading"))
                    )
                )
            }
            .preferredColorScheme(.dark)
            .previewDisplayName("Loading")

            NavigationStack {
                FormView(
                    viewModel: FormViewModel(
                        previewState: .empty("No drivers available yet."),
                        drivers: [],
                        selectedDriverID: "",
                        preferencesStore: UserPreferencesStore(defaults: previewDefaults("empty"))
                    )
                )
            }
            .preferredColorScheme(.dark)
            .previewDisplayName("Empty")

            NavigationStack {
                FormView(
                    viewModel: FormViewModel(
                        previewState: .failed("The mock form service failed to load driver form."),
                        drivers: drivers,
                        selectedDriverID: "max_verstappen",
                        preferencesStore: UserPreferencesStore(defaults: previewDefaults("error"))
                    )
                )
            }
            .preferredColorScheme(.dark)
            .previewDisplayName("Error")
        }
    }

    private static let drivers = [
        DriverOption(id: "max_verstappen", name: "Max Verstappen", code: "VER", team: "Red Bull Racing"),
        DriverOption(id: "lando_norris", name: "Lando Norris", code: "NOR", team: "McLaren")
    ]

    private static let norrisResponse = DriverFormResponse(
        driver: DriverSummary(
            id: "lando_norris",
            name: "Lando Norris",
            team: "McLaren",
            points: 78,
            standing: 1,
            teammate: "Oscar Piastri"
        ),
        recentRaceResults: [
            RaceResult(grandPrix: "Australia", position: 2, points: 18, status: "Finished"),
            RaceResult(grandPrix: "China", position: 1, points: 25, status: "Finished"),
            RaceResult(grandPrix: "Japan", position: 1, points: 25, status: "Finished"),
            RaceResult(grandPrix: "Bahrain", position: 4, points: 12, status: "Finished"),
            RaceResult(grandPrix: "Saudi Arabia", position: 3, points: 15, status: "Finished")
        ],
        recentQualifyingResults: [
            QualifyingResult(grandPrix: "Australia", position: 3, session: "Q3"),
            QualifyingResult(grandPrix: "China", position: 2, session: "Q3"),
            QualifyingResult(grandPrix: "Japan", position: 1, session: "Q3"),
            QualifyingResult(grandPrix: "Bahrain", position: 6, session: "Q3"),
            QualifyingResult(grandPrix: "Saudi Arabia", position: 4, session: "Q3")
        ],
        insights: FormInsights(avgRaceFinishLast5: 2.2, avgQualiLast5: 3.2, avgPositionsGained: 1.8)
    )

    private static let favoritePreferences: UserPreferencesStore = {
        let defaults = previewDefaults("loaded")
        defaults.set("lando_norris", forKey: "favorite_driver_id")
        defaults.set("McLaren", forKey: "favorite_team_id")
        return UserPreferencesStore(defaults: defaults)
    }()

    private static func previewDefaults(_ suffix: String) -> UserDefaults {
        UserDefaults(suiteName: "FormViewPreview.\(suffix)") ?? .standard
    }
}

import SwiftUI

struct LiveView: View {
    @StateObject private var viewModel: LiveViewModel
    @ObservedObject private var audioPlayerManager: AudioPlayerManager

    init(service: LiveServicing, audioPlayerManager: AudioPlayerManager) {
        _viewModel = StateObject(wrappedValue: LiveViewModel(service: service))
        _audioPlayerManager = ObservedObject(wrappedValue: audioPlayerManager)
    }

    init(viewModel: LiveViewModel, audioPlayerManager: AudioPlayerManager) {
        _viewModel = StateObject(wrappedValue: viewModel)
        _audioPlayerManager = ObservedObject(wrappedValue: audioPlayerManager)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BoxBoxTheme.Spacing.section) {
                headerContent
                runtimeBanner
                segmentControl
                segmentStatusOverview
                segmentFreshnessBanner
                selectedSegmentNoticeBanner
                segmentContent
            }
            .padding(BoxBoxTheme.Spacing.screen)
        }
        .navigationTitle("Live")
        .boxBoxScreen()
        .task {
            await viewModel.loadIfNeeded()
        }
        .refreshable {
            await viewModel.loadAllSegments(forceRefresh: true)
        }
    }

    @ViewBuilder
    private var headerContent: some View {
        switch viewModel.feedState {
        case .idle, .loading:
            loadingHeader
        case .empty(let message):
            placeholderHeader(title: "Live session unavailable", subtitle: message)
        case .failed(let message):
            placeholderHeader(title: "Live session unavailable", subtitle: message, actionTitle: "Retry Feed") {
                Task { await viewModel.load(segment: .feed, forceRefresh: true) }
            }
        case .loaded(let feed):
            header(for: feed.session)
        }
    }

    @ViewBuilder
    private var segmentContent: some View {
        switch viewModel.selectedSegment {
        case .feed:
            segmentBody(
                state: viewModel.feedState,
                emptyTitle: "No live feed yet",
                emptyMessage: "Race control has not published any events for this session yet.",
                loadingTitle: "Loading live feed..."
            ) { response in
                EventFeedView(events: response.events)
            } isEmpty: { $0.events.isEmpty }
        case .tires:
            segmentBody(
                state: viewModel.tiresState,
                emptyTitle: "No tire strategy yet",
                emptyMessage: "No stint data is available for this session yet.",
                loadingTitle: "Loading tire strategy..."
            ) { response in
                TireStrategyView(rows: response.drivers)
            } isEmpty: { $0.drivers.isEmpty }
        case .pitStops:
            segmentBody(
                state: viewModel.pitStopsState,
                emptyTitle: "No pit stops yet",
                emptyMessage: "Pit stop data will appear here once the session gets going.",
                loadingTitle: "Loading pit stops..."
            ) { response in
                PitStopsView(fastestStop: response.fastestStop, stops: response.stops)
            } isEmpty: { $0.stops.isEmpty }
        case .radio:
            segmentBody(
                state: viewModel.radioState,
                emptyTitle: "No team radio yet",
                emptyMessage: "Radio clips will appear here once OpenF1 exposes them for this session.",
                loadingTitle: "Loading team radio..."
            ) { response in
                RadioHighlightsView(clips: response.clips, audioPlayerManager: audioPlayerManager)
            } isEmpty: { $0.clips.isEmpty }
        }
    }

    private func header(for session: LiveSession) -> some View {
        BoxBoxCard {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("LIVE COMMAND CENTER")
                            .font(BoxBoxTheme.Typography.captionStrong)
                            .foregroundStyle(BoxBoxTheme.Colors.secondaryAccent)
                        Text(session.displayName)
                            .font(.system(size: 30, weight: .bold, design: .rounded))
                            .foregroundStyle(BoxBoxTheme.Colors.textPrimary)
                        Text(session.id)
                            .font(BoxBoxTheme.Typography.caption)
                            .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
                    }

                    Spacer()

                    Circle()
                        .fill(session.status == .live ? BoxBoxTheme.Colors.success : BoxBoxTheme.Colors.textSecondary)
                        .frame(width: 10, height: 10)
                }

                HStack(spacing: 12) {
                    InsightPill(label: "Status", value: session.statusDisplayName)
                    InsightPill(label: "Lap", value: "\(session.lap)")
                    InsightPill(label: "Mode", value: viewModel.selectedSegment.rawValue)
                }

                if let updatedText = viewModel.selectedSegmentLastUpdatedText {
                    Label(updatedText, systemImage: "clock.arrow.circlepath")
                        .font(BoxBoxTheme.Typography.caption)
                        .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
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

    private var segmentControl: some View {
        BoxBoxCard(padding: 10) {
            Picker("Live Segment", selection: $viewModel.selectedSegment) {
                ForEach(LiveSegment.allCases) { segment in
                    Text(segment.rawValue).tag(segment)
                }
            }
            .pickerStyle(.segmented)
        }
    }

    @ViewBuilder
    private var runtimeBanner: some View {
        BoxBoxCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("\(viewModel.runtimeContext.modeLabel) MODE")
                        .font(BoxBoxTheme.Typography.captionStrong)
                        .foregroundStyle(viewModel.runtimeContext.isAPIBacked ? BoxBoxTheme.Colors.secondaryAccent : BoxBoxTheme.Colors.textSecondary)

                    Spacer()

                    if viewModel.runtimeContext.isAPIBacked {
                        Button("Reload All") {
                            Task { await viewModel.loadAllSegments(forceRefresh: true) }
                        }
                        .buttonStyle(.bordered)
                        .tint(BoxBoxTheme.Colors.accent)
                    }
                }

                HStack(spacing: 12) {
                    InsightPill(label: "Source", value: viewModel.runtimeContext.detailLabel)
                    InsightPill(label: "Session", value: viewModel.runtimeContext.sessionLabel)
                }

                if let summary = viewModel.partialFailureSummary {
                    Text(summary)
                        .font(BoxBoxTheme.Typography.caption)
                        .foregroundStyle(BoxBoxTheme.Colors.warning)
                } else if !viewModel.runtimeContext.isAPIBacked {
                    Text("Using bundled sample data so previews and offline UI work remain stable.")
                        .font(BoxBoxTheme.Typography.caption)
                        .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
                }
            }
        }
    }

    private var segmentStatusOverview: some View {
        BoxBoxCard(padding: 12) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Segment Health")
                    .font(BoxBoxTheme.Typography.sectionTitle)
                    .foregroundStyle(BoxBoxTheme.Colors.textPrimary)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(LiveSegment.allCases) { segment in
                        segmentStatusPill(for: segment)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var segmentFreshnessBanner: some View {
        if let updatedText = viewModel.selectedSegmentLastUpdatedText {
            BoxBoxCard(padding: 12) {
                HStack {
                    Label(updatedText, systemImage: "clock.arrow.circlepath")
                        .font(BoxBoxTheme.Typography.captionStrong)
                        .foregroundStyle(BoxBoxTheme.Colors.textPrimary)

                    Spacer()

                    Text(viewModel.selectedSegment.rawValue)
                        .font(BoxBoxTheme.Typography.caption)
                        .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
                }
            }
        }
    }

    @ViewBuilder
    private var selectedSegmentNoticeBanner: some View {
        if let note = viewModel.selectedSegmentNotice {
            BoxBoxCard(padding: 12) {
                Label {
                    Text(note)
                        .font(BoxBoxTheme.Typography.caption)
                        .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
                } icon: {
                    Image(systemName: "wrench.and.screwdriver")
                        .foregroundStyle(BoxBoxTheme.Colors.warning)
                }
            }
        }
    }

    private var loadingHeader: some View {
        placeholderHeader(
            title: "Connecting to live session",
            subtitle: viewModel.headerFallbackSubtitle
        )
        .redacted(reason: .placeholder)
    }

    private func placeholderHeader(
        title: String,
        subtitle: String,
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) -> some View {
        BoxBoxCard {
            VStack(alignment: .leading, spacing: 14) {
                Text("LIVE COMMAND CENTER")
                    .font(BoxBoxTheme.Typography.captionStrong)
                    .foregroundStyle(BoxBoxTheme.Colors.secondaryAccent)
                Text(title)
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(BoxBoxTheme.Colors.textPrimary)
                Text(subtitle)
                    .font(BoxBoxTheme.Typography.subheadline)
                    .foregroundStyle(BoxBoxTheme.Colors.textSecondary)

                if let actionTitle, let action {
                    Button(actionTitle, action: action)
                        .buttonStyle(.borderedProminent)
                        .tint(BoxBoxTheme.Colors.accent)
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

    @ViewBuilder
    private func segmentBody<Value, Content: View>(
        state: LoadableState<Value>,
        emptyTitle: String,
        emptyMessage: String,
        loadingTitle: String,
        @ViewBuilder content: (Value) -> Content,
        isEmpty: (Value) -> Bool
    ) -> some View {
        switch state {
        case .idle, .loading:
            LoadingStateView(title: loadingTitle)
        case .empty(let message):
            EmptyStateView(title: emptyTitle, message: message)
        case .failed(let message):
            ErrorStateView(title: "Unable to load \(viewModel.selectedSegment.rawValue)", message: message, actionTitle: "Retry") {
                Task { await viewModel.retrySelectedSegment() }
            }
        case .loaded(let value):
            if isEmpty(value) {
                EmptyStateView(title: emptyTitle, message: emptyMessage)
            } else {
                content(value)
            }
        }
    }

    private func segmentStatusPill(for segment: LiveSegment) -> some View {
        let status = viewModel.segmentStatus(for: segment)

        return VStack(alignment: .leading, spacing: 6) {
            Label(segment.rawValue, systemImage: iconName(for: status))
                .font(BoxBoxTheme.Typography.captionStrong)
                .foregroundStyle(color(for: status))

            Text(statusTitle(for: status))
                .font(BoxBoxTheme.Typography.caption)
                .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 8)
        .padding(.horizontal, 10)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(BoxBoxTheme.Colors.surfaceRaised)
        )
    }

    private func iconName(for status: LiveSegmentStatus) -> String {
        switch status {
        case .idle:
            return "clock"
        case .loading:
            return "arrow.triangle.2.circlepath"
        case .loaded:
            return "checkmark.circle.fill"
        case .empty:
            return "tray"
        case .failed:
            return "exclamationmark.triangle.fill"
        }
    }

    private func color(for status: LiveSegmentStatus) -> Color {
        switch status {
        case .idle:
            return BoxBoxTheme.Colors.textSecondary
        case .loading:
            return BoxBoxTheme.Colors.secondaryAccent
        case .loaded:
            return BoxBoxTheme.Colors.success
        case .empty:
            return BoxBoxTheme.Colors.textSecondary
        case .failed:
            return BoxBoxTheme.Colors.warning
        }
    }

    private func statusTitle(for status: LiveSegmentStatus) -> String {
        switch status {
        case .idle:
            return "Waiting"
        case .loading:
            return "Loading"
        case .loaded:
            return "Ready"
        case .empty:
            return "No data"
        case .failed:
            return "Issue"
        }
    }
}

private struct LiveView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            NavigationStack {
                LiveView(
                    viewModel: LiveViewModel(previewState: .loaded(previewData), selectedSegment: .feed),
                    audioPlayerManager: AudioPlayerManager()
                )
            }
            .preferredColorScheme(.dark)
            .previewDisplayName("Loaded Feed")

            NavigationStack {
                LiveView(
                    viewModel: LiveViewModel(previewState: .loaded(previewData), selectedSegment: .radio),
                    audioPlayerManager: AudioPlayerManager()
                )
            }
            .preferredColorScheme(.dark)
            .previewDisplayName("Loaded Radio")

            NavigationStack {
                LiveView(
                    viewModel: LiveViewModel(previewState: .loading),
                    audioPlayerManager: AudioPlayerManager()
                )
            }
            .preferredColorScheme(.dark)
            .previewDisplayName("Loading")

            NavigationStack {
                LiveView(
                    viewModel: LiveViewModel(previewState: .empty("No live session data yet.")),
                    audioPlayerManager: AudioPlayerManager()
                )
            }
            .preferredColorScheme(.dark)
            .previewDisplayName("Empty")

            NavigationStack {
                LiveView(
                    viewModel: LiveViewModel(previewState: .failed("The mock live service failed to load.")),
                    audioPlayerManager: AudioPlayerManager()
                )
            }
            .preferredColorScheme(.dark)
            .previewDisplayName("Error")
        }
    }

    private static let previewData = LiveDashboardData(
        session: LiveSession(id: "2026-japanese-grand-prix-race", status: .live, lap: 24),
        events: [
            LiveEvent(id: "evt_124", type: "green_flag", lap: 24, timestampUTC: Date(), title: "Track clear, green flag", subtitle: "Sector 2 incident cleared"),
            LiveEvent(id: "evt_123", type: "safety_car", lap: 23, timestampUTC: Date().addingTimeInterval(-120), title: "Safety Car deployed", subtitle: "Debris reported at the exit of Spoon"),
            LiveEvent(id: "evt_122", type: "pit_stop", lap: 22, timestampUTC: Date().addingTimeInterval(-190), title: "Norris pits for Medium", subtitle: "A clean stop launches him back into clear air")
        ],
        drivers: [
            DriverStintRow(
                driverId: "lando_norris",
                driverCode: "NOR",
                position: 1,
                currentCompound: .medium,
                stints: [
                    TireStint(compound: .soft, lapStart: 1, lapEnd: 12),
                    TireStint(compound: .medium, lapStart: 13, lapEnd: 24)
                ]
            ),
            DriverStintRow(
                driverId: "max_verstappen",
                driverCode: "VER",
                position: 2,
                currentCompound: .hard,
                stints: [
                    TireStint(compound: .medium, lapStart: 1, lapEnd: 15),
                    TireStint(compound: .hard, lapStart: 16, lapEnd: 24)
                ]
            )
        ],
        fastestStop: FastestPitStop(driverCode: "NOR", lap: 22, durationSeconds: 2.18),
        pitStops: [
            PitStop(driverId: "lando_norris", driverCode: "NOR", lap: 22, durationSeconds: 2.18, fromCompound: .soft, toCompound: .medium),
            PitStop(driverId: "max_verstappen", driverCode: "VER", lap: 16, durationSeconds: 2.41, fromCompound: .medium, toCompound: .hard)
        ],
        clips: [
            RadioClip(id: "radio_001", driverId: "lando_norris", driverCode: "NOR", lap: 18, timestampUTC: Date().addingTimeInterval(-500), title: "Norris on front-left balance", audioURL: "sample-radio.wav", transcript: "Front left is starting to slide in the dirty air."),
            RadioClip(id: "radio_002", driverId: "max_verstappen", driverCode: "VER", lap: 20, timestampUTC: Date().addingTimeInterval(-280), title: "Verstappen on out-lap prep", audioURL: "sample-radio.wav", transcript: "Need a little more front temperature before the restart.")
        ]
    )
}

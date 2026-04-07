import Combine
import Foundation

@MainActor
final class LiveViewModel: ObservableObject {
    @Published private(set) var feedState: LoadableState<LiveFeedResponse> = .idle
    @Published private(set) var tiresState: LoadableState<LiveTiresResponse> = .idle
    @Published private(set) var pitStopsState: LoadableState<LivePitStopsResponse> = .idle
    @Published private(set) var radioState: LoadableState<LiveRadioResponse> = .idle
    @Published private(set) var feedNotice: String?
    @Published private(set) var tiresNotice: String?
    @Published private(set) var pitStopsNotice: String?
    @Published private(set) var radioNotice: String?
    @Published private(set) var feedLastUpdatedAt: Date?
    @Published private(set) var tiresLastUpdatedAt: Date?
    @Published private(set) var pitStopsLastUpdatedAt: Date?
    @Published private(set) var radioLastUpdatedAt: Date?
    @Published var selectedSegment: LiveSegment = .feed

    private let service: LiveServicing

    init(service: LiveServicing) {
        self.service = service
    }

    init(previewState: LoadableState<LiveDashboardData>, selectedSegment: LiveSegment = .feed) {
        self.service = MockLiveService()
        self.selectedSegment = selectedSegment

        switch previewState {
        case .idle:
            break
        case .loading:
            feedState = .loading
            tiresState = .loading
            pitStopsState = .loading
            radioState = .loading
        case .empty(let message):
            feedState = .empty(message)
            tiresState = .empty(message)
            pitStopsState = .empty(message)
            radioState = .empty(message)
        case .failed(let message):
            feedState = .failed(message)
            tiresState = .failed(message)
            pitStopsState = .failed(message)
            radioState = .failed(message)
        case .loaded(let dashboard):
            feedState = .loaded(LiveFeedResponse(session: dashboard.session, events: dashboard.events))
            tiresState = .loaded(LiveTiresResponse(sessionId: dashboard.session.id, drivers: dashboard.drivers))
            pitStopsState = .loaded(LivePitStopsResponse(fastestStop: dashboard.fastestStop, stops: dashboard.pitStops))
            radioState = .loaded(LiveRadioResponse(clips: dashboard.clips))
        }
    }

    var session: LiveSession? {
        guard case .loaded(let response) = feedState else { return nil }
        return response.session
    }

    var runtimeContext: LiveRuntimeContext {
        service.runtimeContext
    }

    var failedSegments: [LiveSegment] {
        LiveSegment.allCases.filter { segmentStatus(for: $0) == .failed }
    }

    var hasPartialFailures: Bool {
        !failedSegments.isEmpty && LiveSegment.allCases.contains(where: { segmentStatus(for: $0) == .loaded })
    }

    var selectedSegmentNotice: String? {
        switch selectedSegment {
        case .feed:
            return combinedNotice(feedNotice, responseNotice: loadedFeedResponse?.developerNote)
        case .tires:
            return combinedNotice(tiresNotice, responseNotice: loadedTiresResponse?.developerNote)
        case .pitStops:
            return combinedNotice(pitStopsNotice, responseNotice: loadedPitStopsResponse?.developerNote)
        case .radio:
            return combinedNotice(radioNotice, responseNotice: loadedRadioResponse?.developerNote)
        }
    }

    var partialFailureSummary: String? {
        guard hasPartialFailures else { return nil }

        let failedNames = failedSegments.map(\.rawValue).joined(separator: ", ")
        return "Some live segments are unavailable right now: \(failedNames). The rest of the dashboard is still usable."
    }

    var selectedSegmentLastUpdatedText: String? {
        guard let date = selectedSegmentLastUpdatedAt else { return nil }
        return "Updated \(date.formatted(date: .omitted, time: .shortened))"
    }

    var headerFallbackSubtitle: String {
        if hasPartialFailures {
            return "Race-control session details are unavailable right now, but other live segments can still load independently."
        }

        return "Fetching race control context and session metadata."
    }

    private var selectedSegmentLastUpdatedAt: Date? {
        switch selectedSegment {
        case .feed:
            return feedLastUpdatedAt
        case .tires:
            return tiresLastUpdatedAt
        case .pitStops:
            return pitStopsLastUpdatedAt
        case .radio:
            return radioLastUpdatedAt
        }
    }

    func loadIfNeeded() async {
        guard shouldLoadAnySegment else { return }
        await loadAllSegments()
    }

    func retrySelectedSegment() async {
        await load(segment: selectedSegment, forceRefresh: true)
    }

    func loadAllSegments(forceRefresh: Bool = false) async {
        async let feedResult = fetchFeedState(forceRefresh: forceRefresh)
        async let tiresResult = fetchTiresState(forceRefresh: forceRefresh)
        async let pitStopsResult = fetchPitStopsState(forceRefresh: forceRefresh)
        async let radioResult = fetchRadioState(forceRefresh: forceRefresh)

        feedState = await feedResult
        tiresState = await tiresResult
        pitStopsState = await pitStopsResult
        radioState = await radioResult
    }

    func load(segment: LiveSegment, forceRefresh: Bool = false) async {
        switch segment {
        case .feed:
            feedState = await fetchFeedState(forceRefresh: forceRefresh)
        case .tires:
            tiresState = await fetchTiresState(forceRefresh: forceRefresh)
        case .pitStops:
            pitStopsState = await fetchPitStopsState(forceRefresh: forceRefresh)
        case .radio:
            radioState = await fetchRadioState(forceRefresh: forceRefresh)
        }
    }

    private var shouldLoadAnySegment: Bool {
        isIdle(feedState) || isIdle(tiresState) || isIdle(pitStopsState) || isIdle(radioState)
    }

    private func isIdle<Value>(_ state: LoadableState<Value>) -> Bool {
        if case .idle = state {
            return true
        }

        return false
    }

    private func loadedValue<Value>(from state: LoadableState<Value>) -> Value? {
        guard case .loaded(let value) = state else { return nil }
        return value
    }

    private var loadedFeedResponse: LiveFeedResponse? {
        loadedValue(from: feedState)
    }

    private var loadedTiresResponse: LiveTiresResponse? {
        loadedValue(from: tiresState)
    }

    private var loadedPitStopsResponse: LivePitStopsResponse? {
        loadedValue(from: pitStopsState)
    }

    private var loadedRadioResponse: LiveRadioResponse? {
        loadedValue(from: radioState)
    }

    private func combinedNotice(_ transient: String?, responseNotice: String?) -> String? {
        switch (transient, responseNotice) {
        case let (.some(transient), .some(responseNotice)):
            return "\(transient) \(responseNotice)"
        case let (.some(transient), .none):
            return transient
        case let (.none, .some(responseNotice)):
            return responseNotice
        case (.none, .none):
            return nil
        }
    }

    private func failureMessage(for error: Error, segment: LiveSegment) -> String {
        if let requestError = error as? APIRequestError {
            if requestError.statusCode == 429 || requestError.message.localizedCaseInsensitiveContains("rate limit") {
                return "\(segment.rawValue) is temporarily rate-limited. Pull to refresh or retry in a moment."
            }

            return requestError.message
        }

        return error.localizedDescription
    }

    func segmentStatus(for segment: LiveSegment) -> LiveSegmentStatus {
        switch segment {
        case .feed:
            return status(for: feedState)
        case .tires:
            return status(for: tiresState)
        case .pitStops:
            return status(for: pitStopsState)
        case .radio:
            return status(for: radioState)
        }
    }

    private func status<Value>(for state: LoadableState<Value>) -> LiveSegmentStatus {
        switch state {
        case .idle:
            return .idle
        case .loading:
            return .loading
        case .loaded:
            return .loaded
        case .empty:
            return .empty
        case .failed:
            return .failed
        }
    }

    private func fetchFeedState(forceRefresh: Bool) async -> LoadableState<LiveFeedResponse> {
        if !forceRefresh, !isIdle(feedState) {
            return feedState
        }

        let previousResponse = loadedFeedResponse

        do {
            if previousResponse == nil {
                feedState = .loading
            }

            let response = try await service.fetchFeed()
            feedNotice = nil
            feedLastUpdatedAt = Date()
            return .loaded(response)
        } catch {
            if let previousResponse {
                feedNotice = "Feed refresh failed. Showing the last successful update."
                return .loaded(previousResponse)
            }

            return .failed(failureMessage(for: error, segment: .feed))
        }
    }

    private func fetchTiresState(forceRefresh: Bool) async -> LoadableState<LiveTiresResponse> {
        if !forceRefresh, !isIdle(tiresState) {
            return tiresState
        }

        let previousResponse = loadedTiresResponse

        do {
            if previousResponse == nil {
                tiresState = .loading
            }

            let response = try await service.fetchTires()
            tiresNotice = nil
            tiresLastUpdatedAt = Date()
            return .loaded(response)
        } catch {
            if let previousResponse {
                tiresNotice = "Tires refresh failed. Showing the last successful update."
                return .loaded(previousResponse)
            }

            return .failed(failureMessage(for: error, segment: .tires))
        }
    }

    private func fetchPitStopsState(forceRefresh: Bool) async -> LoadableState<LivePitStopsResponse> {
        if !forceRefresh, !isIdle(pitStopsState) {
            return pitStopsState
        }

        let previousResponse = loadedPitStopsResponse

        do {
            if previousResponse == nil {
                pitStopsState = .loading
            }

            let response = try await service.fetchPitStops()
            pitStopsNotice = nil
            pitStopsLastUpdatedAt = Date()
            return .loaded(response)
        } catch {
            if let previousResponse {
                pitStopsNotice = "Pit-stop refresh failed. Showing the last successful update."
                return .loaded(previousResponse)
            }

            return .failed(failureMessage(for: error, segment: .pitStops))
        }
    }

    private func fetchRadioState(forceRefresh: Bool) async -> LoadableState<LiveRadioResponse> {
        if !forceRefresh, !isIdle(radioState) {
            return radioState
        }

        let previousResponse = loadedRadioResponse

        do {
            if previousResponse == nil {
                radioState = .loading
            }

            let response = try await service.fetchRadioClips()
            radioNotice = nil
            radioLastUpdatedAt = Date()
            return .loaded(response)
        } catch {
            if let previousResponse {
                radioNotice = "Radio refresh failed. Showing the last successful update."
                return .loaded(previousResponse)
            }

            return .failed(failureMessage(for: error, segment: .radio))
        }
    }
}

enum LiveSegmentStatus {
    case idle
    case loading
    case loaded
    case empty
    case failed
}

import Foundation

struct LiveRuntimeContext {
    let modeLabel: String
    let sessionLabel: String
    let detailLabel: String
    let isAPIBacked: Bool

    static func api(baseURL: URL, sessionID: String) -> LiveRuntimeContext {
        let host = baseURL.host ?? baseURL.absoluteString
        let detail = baseURL.port.map { "\(host):\($0)" } ?? host

        return LiveRuntimeContext(
            modeLabel: "API",
            sessionLabel: sessionID,
            detailLabel: detail,
            isAPIBacked: true
        )
    }

    static let mock = LiveRuntimeContext(
        modeLabel: "Mock",
        sessionLabel: "preview",
        detailLabel: "Bundled sample data",
        isAPIBacked: false
    )
}

protocol LiveServicing {
    var runtimeContext: LiveRuntimeContext { get }
    func fetchFeed() async throws -> LiveFeedResponse
    func fetchTires() async throws -> LiveTiresResponse
    func fetchPitStops() async throws -> LivePitStopsResponse
    func fetchRadioClips() async throws -> LiveRadioResponse
}

struct APILiveService: LiveServicing {
    private let client: APIClient
    private let sessionID: String
    let runtimeContext: LiveRuntimeContext

    init(client: APIClient, sessionID: String, runtimeContext: LiveRuntimeContext) {
        self.client = client
        self.sessionID = sessionID
        self.runtimeContext = runtimeContext
    }

    func fetchFeed() async throws -> LiveFeedResponse {
        try await client.request(APIEndpoint(path: "api/live/\(sessionID)/feed"))
    }

    func fetchTires() async throws -> LiveTiresResponse {
        try await client.request(APIEndpoint(path: "api/live/\(sessionID)/tires"))
    }

    func fetchPitStops() async throws -> LivePitStopsResponse {
        try await client.request(APIEndpoint(path: "api/live/\(sessionID)/pit-stops"))
    }

    func fetchRadioClips() async throws -> LiveRadioResponse {
        try await client.request(APIEndpoint(path: "api/live/\(sessionID)/radio"))
    }
}

struct MockLiveService: LiveServicing {
    private let loader = BundleJSONLoader()
    let runtimeContext = LiveRuntimeContext.mock

    func fetchFeed() async throws -> LiveFeedResponse {
        try loader.load(LiveFeedResponse.self, resource: "live_feed")
    }

    func fetchTires() async throws -> LiveTiresResponse {
        try loader.load(LiveTiresResponse.self, resource: "live_tires")
    }

    func fetchPitStops() async throws -> LivePitStopsResponse {
        try loader.load(LivePitStopsResponse.self, resource: "live_pit_stops")
    }

    func fetchRadioClips() async throws -> LiveRadioResponse {
        try loader.load(LiveRadioResponse.self, resource: "live_radio")
    }
}

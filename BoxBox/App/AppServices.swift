import Foundation

struct AppServices {
    let homeService: HomeServicing
    let circuitService: CircuitServicing
    let formService: FormServicing
    let liveService: LiveServicing
    let preferencesService: PreferencesServicing?

    static func current() -> AppServices {
        guard
            BackendConfiguration.currentDataMode != .mock,
            let configuration = BackendConfiguration.current
        else {
            // Mock mode stays the default for previews, offline UI work, and any local runs
            // where the backend URL has not been configured yet.
            return .mock
        }

        let client = URLSessionAPIClient(baseURL: configuration.baseURL)
        let homeService = APIHomeService(client: client)
        // Live can now default to the backend's automatic session discovery while still
        // honoring a manually configured BOXBOX_LIVE_SESSION_ID override when present.
        let liveSessionID = BackendConfiguration.currentLiveSessionID ?? "current"
        let liveService = APILiveService(
            client: client,
            sessionID: liveSessionID,
            runtimeContext: .api(baseURL: configuration.baseURL, sessionID: liveSessionID)
        )

        return AppServices(
            homeService: homeService,
            circuitService: APICircuitService(client: client, homeService: homeService),
            formService: APIFormService(client: client),
            liveService: liveService,
            preferencesService: APIPreferencesService(client: client)
        )
    }

    static let mock = AppServices(
        homeService: MockHomeService(),
        circuitService: MockCircuitService(),
        formService: MockFormService(),
        liveService: MockLiveService(),
        preferencesService: nil
    )
}

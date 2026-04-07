import Foundation

protocol HomeServicing {
    func fetchCurrentWeekend() async throws -> HomeScreenData
}

struct APIHomeService: HomeServicing {
    private let client: APIClient

    init(client: APIClient) {
        self.client = client
    }

    func fetchCurrentWeekend() async throws -> HomeScreenData {
        try await client.request(APIEndpoint(path: "api/home/current-weekend"))
    }
}

struct MockHomeService: HomeServicing {
    private let loader = BundleJSONLoader()

    func fetchCurrentWeekend() async throws -> HomeScreenData {
        try loader.load(HomeScreenData.self, resource: "home_current_weekend")
    }
}

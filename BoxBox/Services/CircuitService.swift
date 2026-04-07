import Foundation

protocol CircuitServicing {
    func fetchCircuitDetails() async throws -> CircuitScreenData
}

struct APICircuitService: CircuitServicing {
    private let client: APIClient
    private let homeService: HomeServicing

    init(client: APIClient, homeService: HomeServicing) {
        self.client = client
        self.homeService = homeService
    }

    func fetchCircuitDetails() async throws -> CircuitScreenData {
        let currentWeekend = try await homeService.fetchCurrentWeekend()
        let weekendID = currentWeekend.grandPrix.id

        return try await client.request(APIEndpoint(path: "api/weekends/\(weekendID)/circuit"))
    }
}

struct MockCircuitService: CircuitServicing {
    private let loader = BundleJSONLoader()

    func fetchCircuitDetails() async throws -> CircuitScreenData {
        try loader.load(CircuitScreenData.self, resource: "circuit_suzuka")
    }
}

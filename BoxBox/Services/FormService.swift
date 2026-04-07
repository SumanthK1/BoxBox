import Foundation

protocol FormServicing {
    func fetchDrivers() async throws -> [DriverOption]
    func fetchDriverForm(driverID: String) async throws -> DriverFormResponse
}

struct APIFormService: FormServicing {
    private let client: APIClient
    private let loader = BundleJSONLoader()

    init(client: APIClient) {
        self.client = client
    }

    func fetchDrivers() async throws -> [DriverOption] {
        do {
            let drivers: [DriverOption] = try await client.request(APIEndpoint(path: "api/drivers"))

            if drivers.isEmpty {
                return try loader.load([DriverOption].self, resource: "drivers")
            }

            return drivers
        } catch {
            // The form detail payload is real-backed in API mode, but the picker still keeps a
            // bundled fallback list so the tab remains usable if the lightweight driver-list
            // endpoint is temporarily unavailable.
            return try loader.load([DriverOption].self, resource: "drivers")
        }
    }

    func fetchDriverForm(driverID: String) async throws -> DriverFormResponse {
        try await client.request(APIEndpoint(path: "api/drivers/\(driverID)/form"))
    }
}

struct MockFormService: FormServicing {
    private let loader = BundleJSONLoader()

    func fetchDrivers() async throws -> [DriverOption] {
        try loader.load([DriverOption].self, resource: "drivers")
    }

    func fetchDriverForm(driverID: String) async throws -> DriverFormResponse {
        switch driverID {
        case "lando_norris":
            return try loader.load(DriverFormResponse.self, resource: "driver_form_lando_norris")
        default:
            return try loader.load(DriverFormResponse.self, resource: "driver_form_max_verstappen")
        }
    }
}

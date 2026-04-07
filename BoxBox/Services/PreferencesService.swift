import Foundation

struct UserPreferencesPayload: Codable, Equatable {
    let deviceInstallId: String
    let favoriteDriverId: String?
    let favoriteTeamId: String?
    let preferredTimezone: String?
}

protocol PreferencesServicing {
    func fetchPreferences(deviceInstallID: String) async throws -> UserPreferencesPayload?
    func savePreferences(_ payload: UserPreferencesPayload) async throws -> UserPreferencesPayload
}

struct APIPreferencesService: PreferencesServicing {
    private let client: APIClient
    private let encoder = JSONEncoder()

    init(client: APIClient) {
        self.client = client
    }

    func fetchPreferences(deviceInstallID: String) async throws -> UserPreferencesPayload? {
        do {
            return try await client.request(
                APIEndpoint(path: "api/preferences/\(deviceInstallID)")
            )
        } catch let error as APIRequestError where error.statusCode == 404 {
            return nil
        }
    }

    func savePreferences(_ payload: UserPreferencesPayload) async throws -> UserPreferencesPayload {
        let body = try encoder.encode(payload)
        return try await client.request(
            APIEndpoint(
                path: "api/preferences",
                method: .post,
                body: body
            )
        )
    }
}

struct MockPreferencesService: PreferencesServicing {
    func fetchPreferences(deviceInstallID: String) async throws -> UserPreferencesPayload? {
        nil
    }

    func savePreferences(_ payload: UserPreferencesPayload) async throws -> UserPreferencesPayload {
        payload
    }
}

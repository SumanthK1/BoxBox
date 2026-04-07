import Foundation

enum AppDataMode: String {
    case mock
    case api
}

struct BackendConfiguration {
    let baseURL: URL

    enum Preset: Equatable {
        case localhost
        case deployed(String)
    }

    enum Keys {
        static let dataMode = "BOXBOX_DATA_MODE"
        static let apiBaseURL = "BOXBOX_API_BASE_URL"
        static let liveSessionID = "BOXBOX_LIVE_SESSION_ID"
    }

    static var currentLiveSessionID: String? {
        let rawValue = configuredString(for: Keys.liveSessionID)

        let trimmed = rawValue?.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed?.isEmpty == false ? trimmed : nil
    }

    static var currentDataMode: AppDataMode {
        if let rawValue = configuredString(for: Keys.dataMode)?.lowercased(),
           let mode = AppDataMode(rawValue: rawValue) {
            return mode
        }

        return current == nil ? .mock : .api
    }

    static var current: BackendConfiguration? {
        let rawURL = configuredString(for: Keys.apiBaseURL)

        guard
            let rawURL,
            let normalizedURLString = normalizeBaseURLString(rawURL),
            let url = URL(string: normalizedURLString)
        else {
            return nil
        }

        return BackendConfiguration(baseURL: url)
    }

    static var suggestedLocalhostURL: String {
        "http://127.0.0.1:4000/"
    }

    static func saveDevelopmentOverrides(
        dataMode: AppDataMode,
        apiBaseURL: String? = nil,
        liveSessionID: String? = nil
    ) {
        UserDefaults.standard.set(dataMode.rawValue, forKey: Keys.dataMode)
        UserDefaults.standard.set(normalizeBaseURLString(apiBaseURL), forKey: Keys.apiBaseURL)
        UserDefaults.standard.set(liveSessionID, forKey: Keys.liveSessionID)
    }

    static func saveDevelopmentPreset(
        _ preset: Preset,
        liveSessionID: String? = nil
    ) {
        switch preset {
        case .localhost:
            saveDevelopmentOverrides(dataMode: .api, apiBaseURL: suggestedLocalhostURL, liveSessionID: liveSessionID)
        case .deployed(let urlString):
            saveDevelopmentOverrides(dataMode: .api, apiBaseURL: urlString, liveSessionID: liveSessionID)
        }
    }

    static func mockModeConfigurationDescription() -> String {
        "Mock mode"
    }

    static func currentConfigurationDescription() -> String {
        guard currentDataMode != .mock, let current else {
            return mockModeConfigurationDescription()
        }

        return "API mode (\(current.baseURL.absoluteString))"
    }

    static func clearDevelopmentOverrides() {
        UserDefaults.standard.removeObject(forKey: Keys.dataMode)
        UserDefaults.standard.removeObject(forKey: Keys.apiBaseURL)
        UserDefaults.standard.removeObject(forKey: Keys.liveSessionID)
    }

    private static func configuredString(for key: String) -> String? {
        if let value = ProcessInfo.processInfo.environment[key], !value.isEmpty {
            return value
        }

        if let value = UserDefaults.standard.string(forKey: key), !value.isEmpty {
            return value
        }

        if let value = Bundle.main.object(forInfoDictionaryKey: key) as? String, !value.isEmpty {
            return value
        }

        return nil
    }

    private static func normalizeBaseURLString(_ rawValue: String?) -> String? {
        guard let trimmed = rawValue?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }

        return trimmed.hasSuffix("/") ? trimmed : "\(trimmed)/"
    }
}

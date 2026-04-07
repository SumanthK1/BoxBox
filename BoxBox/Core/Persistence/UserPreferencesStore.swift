import Combine
import Foundation

@MainActor
final class UserPreferencesStore: ObservableObject {
    @Published var favoriteDriverID: String? {
        didSet { defaults.set(favoriteDriverID, forKey: Keys.favoriteDriverID) }
    }

    @Published var favoriteTeamID: String? {
        didSet { defaults.set(favoriteTeamID, forKey: Keys.favoriteTeamID) }
    }

    @Published private(set) var preferredTimezone: String {
        didSet { defaults.set(preferredTimezone, forKey: Keys.preferredTimezone) }
    }

    let deviceInstallID: String

    private let defaults: UserDefaults
    private let service: PreferencesServicing?
    private var didAttemptRemoteLoad = false
    private var lastSyncedPayload: UserPreferencesPayload?
    private var syncTask: Task<Void, Never>?

    init(
        defaults: UserDefaults = .standard,
        service: PreferencesServicing? = nil
    ) {
        self.defaults = defaults
        self.service = service
        let storedDeviceID = defaults.string(forKey: Keys.deviceInstallID)
        let generatedDeviceID = storedDeviceID ?? UUID().uuidString.lowercased()
        self.deviceInstallID = generatedDeviceID
        self.favoriteDriverID = defaults.string(forKey: Keys.favoriteDriverID)
        self.favoriteTeamID = defaults.string(forKey: Keys.favoriteTeamID)
        self.preferredTimezone = defaults.string(forKey: Keys.preferredTimezone) ?? TimeZone.current.identifier

        defaults.set(generatedDeviceID, forKey: Keys.deviceInstallID)
    }

    func updateFavorite(driver: DriverOption) {
        favoriteDriverID = driver.id
        favoriteTeamID = driver.team
        queueRemoteSync()
    }

    func clearFavorite() {
        favoriteDriverID = nil
        favoriteTeamID = nil
        queueRemoteSync()
    }

    func isFavorite(driverID: String) -> Bool {
        favoriteDriverID == driverID
    }

    func loadRemotePreferencesIfNeeded() async {
        guard !didAttemptRemoteLoad else { return }
        didAttemptRemoteLoad = true

        guard let service else { return }

        do {
            guard let remotePreferences = try await service.fetchPreferences(deviceInstallID: deviceInstallID) else {
                lastSyncedPayload = currentPayload
                return
            }

            apply(remotePreferences)
            lastSyncedPayload = currentPayload
        } catch {
            print("[UserPreferencesStore] Failed to load remote preferences: \(error.localizedDescription)")
        }
    }

    private var currentPayload: UserPreferencesPayload {
        UserPreferencesPayload(
            deviceInstallId: deviceInstallID,
            favoriteDriverId: favoriteDriverID,
            favoriteTeamId: favoriteTeamID,
            preferredTimezone: preferredTimezone
        )
    }

    private func apply(_ payload: UserPreferencesPayload) {
        favoriteDriverID = payload.favoriteDriverId
        favoriteTeamID = payload.favoriteTeamId
        preferredTimezone = payload.preferredTimezone ?? preferredTimezone
    }

    private func queueRemoteSync() {
        guard service != nil else { return }

        let payload = currentPayload

        guard payload != lastSyncedPayload else { return }

        syncTask?.cancel()
        syncTask = Task { [service] in
            do {
                let savedPayload = try await service?.savePreferences(payload)
                guard !Task.isCancelled else { return }
                await MainActor.run {
                    self.lastSyncedPayload = savedPayload ?? payload
                }
            } catch {
                guard !Task.isCancelled else { return }
                print("[UserPreferencesStore] Failed to sync preferences: \(error.localizedDescription)")
            }
        }
    }

    private enum Keys {
        static let favoriteDriverID = "favorite_driver_id"
        static let favoriteTeamID = "favorite_team_id"
        static let preferredTimezone = "preferred_timezone"
        static let deviceInstallID = "device_install_id"
    }
}

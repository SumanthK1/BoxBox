import Combine
import Foundation

@MainActor
final class HomeViewModel: ObservableObject {
    @Published private(set) var state: LoadableState<HomeScreenData> = .idle

    private let service: HomeServicing
    private let preferencesStore: UserPreferencesStore
    private var cancellables = Set<AnyCancellable>()

    init(service: HomeServicing, preferencesStore: UserPreferencesStore) {
        self.service = service
        self.preferencesStore = preferencesStore
        bindPreferences()
    }

    init(previewState: LoadableState<HomeScreenData>, preferencesStore: UserPreferencesStore) {
        self.service = MockHomeService()
        self.preferencesStore = preferencesStore
        self.state = previewState
        bindPreferences()
    }

    var favoriteDriverLabel: String {
        preferencesStore.favoriteDriverID?.replacingOccurrences(of: "_", with: " ").capitalized ?? "Not set yet"
    }

    var favoriteTeamLabel: String {
        preferencesStore.favoriteTeamID ?? "Not set yet"
    }

    var favoriteConfigured: Bool {
        preferencesStore.favoriteDriverID != nil || preferencesStore.favoriteTeamID != nil
    }

    func load() async {
        state = .loading

        do {
            let data = try await service.fetchCurrentWeekend()
            state = data.sessions.isEmpty ? .empty("No upcoming weekend found.") : .loaded(data)
        } catch {
            state = .failed(error.localizedDescription)
        }
    }

    private func bindPreferences() {
        preferencesStore.objectWillChange
            .sink { [weak self] _ in
                self?.objectWillChange.send()
            }
            .store(in: &cancellables)
    }
}

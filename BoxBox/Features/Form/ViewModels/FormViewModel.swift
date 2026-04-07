import Combine
import Foundation

@MainActor
final class FormViewModel: ObservableObject {
    @Published private(set) var state: LoadableState<DriverFormResponse> = .idle
    @Published private(set) var drivers: [DriverOption] = []
    @Published var selectedDriverID: String = ""

    private let service: FormServicing
    private let preferencesStore: UserPreferencesStore
    private var cancellables = Set<AnyCancellable>()

    init(service: FormServicing, preferencesStore: UserPreferencesStore) {
        self.service = service
        self.preferencesStore = preferencesStore
        bindPreferences()
    }

    init(
        previewState: LoadableState<DriverFormResponse>,
        drivers: [DriverOption],
        selectedDriverID: String,
        preferencesStore: UserPreferencesStore
    ) {
        self.service = MockFormService()
        self.preferencesStore = preferencesStore
        self.state = previewState
        self.drivers = drivers
        self.selectedDriverID = selectedDriverID
        bindPreferences()
    }

    var selectedDriverOption: DriverOption? {
        drivers.first(where: { $0.id == selectedDriverID })
    }

    func load() async {
        do {
            if drivers.isEmpty {
                drivers = try await service.fetchDrivers()
                selectedDriverID = preferencesStore.favoriteDriverID ?? drivers.first?.id ?? ""
            }

            guard !selectedDriverID.isEmpty else {
                state = .empty("No drivers available yet.")
                return
            }

            state = .loading
            let response = try await service.fetchDriverForm(driverID: selectedDriverID)
            state = .loaded(response)
        } catch {
            state = .failed(error.localizedDescription)
        }
    }

    func selectDriver(_ driver: DriverOption) {
        selectedDriverID = driver.id
        Task { await load() }
    }

    func makeFavorite() {
        guard let driver = selectedDriverOption else { return }
        preferencesStore.updateFavorite(driver: driver)
    }

    func removeFavorite() {
        guard selectedDriverOption.map(isFavorite) == true else { return }
        preferencesStore.clearFavorite()
    }

    func isFavorite(_ driver: DriverOption) -> Bool {
        preferencesStore.isFavorite(driverID: driver.id)
    }

    private func bindPreferences() {
        preferencesStore.objectWillChange
            .sink { [weak self] _ in
                self?.objectWillChange.send()
            }
            .store(in: &cancellables)
    }
}

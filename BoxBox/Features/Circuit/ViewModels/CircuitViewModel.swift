import Combine
import Foundation

@MainActor
final class CircuitViewModel: ObservableObject {
    @Published private(set) var state: LoadableState<CircuitScreenData> = .idle

    private let service: CircuitServicing

    init(service: CircuitServicing) {
        self.service = service
    }

    init(previewState: LoadableState<CircuitScreenData>) {
        self.service = MockCircuitService()
        self.state = previewState
    }

    func load() async {
        state = .loading

        do {
            let data = try await service.fetchCircuitDetails()
            state = data.corners.isEmpty ? .empty("No corner metadata available yet.") : .loaded(data)
        } catch {
            state = .failed(error.localizedDescription)
        }
    }
}

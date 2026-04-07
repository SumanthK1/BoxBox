import Combine
import Foundation

@MainActor
final class CircuitViewModel: ObservableObject {
    @Published private(set) var state: LoadableState<CircuitBrowserData> = .idle
    @Published var selectedCircuitID: String = ""

    private let service: CircuitServicing

    init(service: CircuitServicing) {
        self.service = service
    }

    init(previewState: LoadableState<CircuitScreenData>) {
        self.service = MockCircuitService()
        switch previewState {
        case .loaded(let data):
            self.state = .loaded(CircuitBrowserData(circuits: [data], defaultCircuitID: data.circuit.id))
            self.selectedCircuitID = data.circuit.id
        case .idle:
            self.state = .idle
        case .loading:
            self.state = .loading
        case .empty(let message):
            self.state = .empty(message)
        case .failed(let message):
            self.state = .failed(message)
        }
    }

    var selectedCircuit: CircuitScreenData? {
        guard case .loaded(let data) = state else { return nil }

        return data.circuits.first(where: { $0.circuit.id == selectedCircuitID }) ?? data.circuits.first
    }

    var selectedIndex: Int {
        guard
            case .loaded(let data) = state,
            let index = data.circuits.firstIndex(where: { $0.circuit.id == selectedCircuitID })
        else {
            return 0
        }

        return index
    }

    var totalCircuitCount: Int {
        guard case .loaded(let data) = state else { return 0 }
        return data.circuits.count
    }

    var isShowingDefaultCircuit: Bool {
        guard case .loaded(let data) = state else { return false }
        return selectedCircuitID == data.defaultCircuitID
    }

    func selectCircuit(id: String) {
        guard !id.isEmpty, id != selectedCircuitID else { return }
        selectedCircuitID = id
    }

    func load() async {
        state = .loading

        do {
            let data = try await service.fetchCircuitBrowser()
            selectedCircuitID = data.defaultCircuitID
            state = data.circuits.isEmpty ? .empty("No circuit data available yet.") : .loaded(data)
        } catch {
            state = .failed(error.localizedDescription)
        }
    }
}

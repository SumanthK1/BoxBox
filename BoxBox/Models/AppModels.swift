import Foundation

enum LoadableState<Value> {
    case idle
    case loading
    case loaded(Value)
    case empty(String)
    case failed(String)
}

enum AppTab: Hashable {
    case home
    case circuit
    case form
    case live
}

enum SessionStatus: String, Codable {
    case upcoming
    case live
    case completed
    case scheduled
}

enum TireCompound: String, Codable {
    case soft = "SOFT"
    case medium = "MEDIUM"
    case hard = "HARD"
    case intermediate = "INTERMEDIATE"
    case wet = "WET"
    case unknown = "UNKNOWN"
}

struct DriverOption: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let code: String
    let team: String
}

enum LiveSegment: String, CaseIterable, Identifiable {
    case feed = "Feed"
    case tires = "Tires"
    case pitStops = "Pit Stops"
    case radio = "Radio"

    var id: String { rawValue }
}

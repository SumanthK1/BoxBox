import Foundation

struct CircuitScreenData: Decodable {
    let circuit: CircuitInfo
    let corners: [CircuitCorner]
}

struct CircuitBrowserData {
    let circuits: [CircuitScreenData]
    let defaultCircuitID: String
}

struct CircuitInfo: Decodable {
    let id: String
    let name: String
    let location: String
    let lapLengthKm: Double
    let raceLaps: Int
    let raceDistanceKm: Double
    let drsZones: Int
    let trackMapAssetName: String

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case location
        case lapLengthKm
        case raceLaps
        case raceDistanceKm
        case drsZones
        case trackMapAssetName
        case trackMapAssetUrl
    }

    init(
        id: String,
        name: String,
        location: String,
        lapLengthKm: Double,
        raceLaps: Int,
        raceDistanceKm: Double,
        drsZones: Int,
        trackMapAssetName: String
    ) {
        self.id = id
        self.name = name
        self.location = location
        self.lapLengthKm = lapLengthKm
        self.raceLaps = raceLaps
        self.raceDistanceKm = raceDistanceKm
        self.drsZones = drsZones
        self.trackMapAssetName = trackMapAssetName
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        location = try container.decode(String.self, forKey: .location)
        lapLengthKm = try container.decode(Double.self, forKey: .lapLengthKm)
        raceLaps = try container.decode(Int.self, forKey: .raceLaps)
        raceDistanceKm = try container.decode(Double.self, forKey: .raceDistanceKm)
        drsZones = try container.decode(Int.self, forKey: .drsZones)
        trackMapAssetName =
            try container.decodeIfPresent(String.self, forKey: .trackMapAssetName) ??
            container.decode(String.self, forKey: .trackMapAssetUrl)
    }
}

struct CircuitCorner: Identifiable, Decodable {
    let id: String
    let number: Int
    let name: String
    let x: Double
    let y: Double
    let type: String
    let description: String
    let overtakeRating: Int
}

extension CircuitInfo {
    var lapLengthText: String {
        String(format: "%.3f km", lapLengthKm)
    }

    var raceDistanceText: String {
        String(format: "%.3f km", raceDistanceKm)
    }
}

extension CircuitCorner {
    var typeDisplayName: String {
        type
            .replacingOccurrences(of: "-", with: " ")
            .capitalized
    }

    var overtakeLabel: String {
        switch overtakeRating {
        case 4...:
            return "High"
        case 3:
            return "Medium"
        default:
            return "Low"
        }
    }
}

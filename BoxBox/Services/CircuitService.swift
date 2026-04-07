import Foundation

protocol CircuitServicing {
    func fetchCircuitBrowser() async throws -> CircuitBrowserData
}

struct APICircuitService: CircuitServicing {
    private let client: APIClient
    private let homeService: HomeServicing

    init(client: APIClient, homeService: HomeServicing) {
        self.client = client
        self.homeService = homeService
    }

    func fetchCircuitBrowser() async throws -> CircuitBrowserData {
        let catalog = try CircuitLibrary.load()

        do {
            let currentWeekend = try await homeService.fetchCurrentWeekend()
            let weekendID = currentWeekend.grandPrix.id

            do {
                let selectedCircuit: CircuitScreenData =
                    try await client.request(APIEndpoint(path: "api/weekends/\(weekendID)/circuit"))
                return CircuitLibrary.browserData(
                    from: catalog,
                    preferredIdentifier: weekendID,
                    selectedCircuitOverride: selectedCircuit
                )
            } catch {
                return CircuitLibrary.browserData(from: catalog, preferredIdentifier: weekendID)
            }
        } catch {
            return CircuitLibrary.browserData(from: catalog, preferredIdentifier: nil)
        }
    }
}

struct MockCircuitService: CircuitServicing {
    func fetchCircuitBrowser() async throws -> CircuitBrowserData {
        let catalog = try CircuitLibrary.load()
        return CircuitLibrary.browserData(from: catalog, preferredIdentifier: "suzuka")
    }
}

private struct CircuitLibraryEntry: Decodable {
    let aliases: [String]
    let circuit: CircuitInfo
    let corners: [CircuitCorner]

    var screenData: CircuitScreenData {
        CircuitScreenData(circuit: circuit, corners: corners)
    }
}

private enum CircuitLibrary {
    static func load() throws -> [CircuitLibraryEntry] {
        let suzuka = try BundleJSONLoader().load(CircuitScreenData.self, resource: "circuit_suzuka")

        return [
            entry(
                id: "melbourne",
                name: "Albert Park Circuit",
                location: "Melbourne, Australia",
                lapLengthKm: 5.278,
                raceLaps: 58,
                raceDistanceKm: 306.124,
                drsZones: 4,
                trackMapAssetName: "track-melbourne",
                aliases: ["australian-grand-prix", "2026-australian-grand-prix", "melbourne", "albert-park"]
            ),
            entry(
                id: "shanghai",
                name: "Shanghai International Circuit",
                location: "Shanghai, China",
                lapLengthKm: 5.451,
                raceLaps: 56,
                raceDistanceKm: 305.066,
                drsZones: 2,
                trackMapAssetName: "track-shanghai",
                aliases: ["chinese-grand-prix", "2026-chinese-grand-prix", "shanghai"]
            ),
            CircuitLibraryEntry(
                aliases: ["japanese-grand-prix", "2026-japanese-grand-prix", "suzuka"],
                circuit: suzuka.circuit,
                corners: suzuka.corners
            ),
            entry(
                id: "miami",
                name: "Miami International Autodrome",
                location: "Miami, USA",
                lapLengthKm: 5.412,
                raceLaps: 57,
                raceDistanceKm: 308.326,
                drsZones: 3,
                trackMapAssetName: "track-miami",
                aliases: ["miami-grand-prix", "2026-miami-grand-prix", "miami"]
            ),
            entry(
                id: "imola",
                name: "Imola Circuit",
                location: "Imola, Italy",
                lapLengthKm: 4.909,
                raceLaps: 63,
                raceDistanceKm: 309.049,
                drsZones: 1,
                trackMapAssetName: "track-imola",
                aliases: ["emilia-romagna-grand-prix", "2026-emilia-romagna-grand-prix", "imola", "autodromo-enzo-e-dino-ferrari"]
            ),
            entry(
                id: "monaco",
                name: "Circuit de Monaco",
                location: "Monte Carlo, Monaco",
                lapLengthKm: 3.337,
                raceLaps: 78,
                raceDistanceKm: 260.286,
                drsZones: 1,
                trackMapAssetName: "track-monte-carlo",
                aliases: ["monaco-grand-prix", "2026-monaco-grand-prix", "monaco", "monte-carlo"]
            ),
            entry(
                id: "barcelona",
                name: "Circuit de Barcelona-Catalunya",
                location: "Barcelona, Spain",
                lapLengthKm: 4.657,
                raceLaps: 66,
                raceDistanceKm: 307.236,
                drsZones: 2,
                trackMapAssetName: "track-catalunya",
                aliases: ["spanish-grand-prix", "2026-spanish-grand-prix", "barcelona", "catalunya"]
            ),
            entry(
                id: "montreal",
                name: "Circuit Gilles Villeneuve",
                location: "Montreal, Canada",
                lapLengthKm: 4.361,
                raceLaps: 70,
                raceDistanceKm: 305.270,
                drsZones: 3,
                trackMapAssetName: "track-montreal",
                aliases: ["canadian-grand-prix", "2026-canadian-grand-prix", "montreal", "gilles-villeneuve"]
            ),
            entry(
                id: "spielberg",
                name: "Red Bull Ring",
                location: "Spielberg, Austria",
                lapLengthKm: 4.318,
                raceLaps: 71,
                raceDistanceKm: 306.452,
                drsZones: 3,
                trackMapAssetName: "track-spielberg",
                aliases: ["austrian-grand-prix", "2026-austrian-grand-prix", "spielberg", "red-bull-ring"]
            ),
            entry(
                id: "silverstone",
                name: "Silverstone Circuit",
                location: "Silverstone, Great Britain",
                lapLengthKm: 5.891,
                raceLaps: 52,
                raceDistanceKm: 306.198,
                drsZones: 2,
                trackMapAssetName: "track-silverstone",
                aliases: ["british-grand-prix", "2026-british-grand-prix", "silverstone"]
            ),
            entry(
                id: "spa",
                name: "Circuit de Spa-Francorchamps",
                location: "Spa, Belgium",
                lapLengthKm: 7.004,
                raceLaps: 44,
                raceDistanceKm: 308.052,
                drsZones: 2,
                trackMapAssetName: "track-spa",
                aliases: ["belgian-grand-prix", "2026-belgian-grand-prix", "spa", "spa-francorchamps"]
            ),
            entry(
                id: "hungaroring",
                name: "Hungaroring",
                location: "Budapest, Hungary",
                lapLengthKm: 4.381,
                raceLaps: 70,
                raceDistanceKm: 306.630,
                drsZones: 2,
                trackMapAssetName: "track-hungaroring",
                aliases: ["hungarian-grand-prix", "2026-hungarian-grand-prix", "hungaroring"]
            ),
            entry(
                id: "zandvoort",
                name: "Circuit Zandvoort",
                location: "Zandvoort, Netherlands",
                lapLengthKm: 4.259,
                raceLaps: 72,
                raceDistanceKm: 306.587,
                drsZones: 2,
                trackMapAssetName: "track-zandvoort",
                aliases: ["dutch-grand-prix", "2026-dutch-grand-prix", "zandvoort"]
            ),
            entry(
                id: "monza",
                name: "Autodromo Nazionale Monza",
                location: "Monza, Italy",
                lapLengthKm: 5.793,
                raceLaps: 53,
                raceDistanceKm: 306.720,
                drsZones: 2,
                trackMapAssetName: "track-monza",
                aliases: ["italian-grand-prix", "2026-italian-grand-prix", "monza"]
            ),
            entry(
                id: "singapore",
                name: "Marina Bay Street Circuit",
                location: "Singapore",
                lapLengthKm: 4.940,
                raceLaps: 62,
                raceDistanceKm: 306.143,
                drsZones: 4,
                trackMapAssetName: "track-singapore",
                aliases: ["singapore-grand-prix", "2026-singapore-grand-prix", "singapore", "marina-bay"]
            ),
            entry(
                id: "austin",
                name: "Circuit of the Americas",
                location: "Austin, USA",
                lapLengthKm: 5.513,
                raceLaps: 56,
                raceDistanceKm: 308.405,
                drsZones: 2,
                trackMapAssetName: "track-austin",
                aliases: ["united-states-grand-prix", "2026-united-states-grand-prix", "austin", "cota"]
            ),
            entry(
                id: "mexico-city",
                name: "Autodromo Hermanos Rodriguez",
                location: "Mexico City, Mexico",
                lapLengthKm: 4.304,
                raceLaps: 71,
                raceDistanceKm: 305.354,
                drsZones: 3,
                trackMapAssetName: "track-mexico-city",
                aliases: ["mexico-city-grand-prix", "2026-mexico-city-grand-prix", "mexico-city", "autodromo-hermanos-rodriguez"]
            ),
            entry(
                id: "interlagos",
                name: "Interlagos",
                location: "Sao Paulo, Brazil",
                lapLengthKm: 4.309,
                raceLaps: 71,
                raceDistanceKm: 305.879,
                drsZones: 2,
                trackMapAssetName: "track-interlagos",
                aliases: ["sao-paulo-grand-prix", "2026-sao-paulo-grand-prix", "interlagos", "sao-paulo"]
            ),
            entry(
                id: "las-vegas",
                name: "Las Vegas Strip Circuit",
                location: "Las Vegas, USA",
                lapLengthKm: 6.201,
                raceLaps: 50,
                raceDistanceKm: 309.958,
                drsZones: 2,
                trackMapAssetName: "track-las-vegas",
                aliases: ["las-vegas-grand-prix", "2026-las-vegas-grand-prix", "las-vegas"]
            ),
            entry(
                id: "lusail",
                name: "Lusail International Circuit",
                location: "Lusail, Qatar",
                lapLengthKm: 5.419,
                raceLaps: 57,
                raceDistanceKm: 308.611,
                drsZones: 1,
                trackMapAssetName: "track-lusail",
                aliases: ["qatar-grand-prix", "2026-qatar-grand-prix", "lusail", "qatar"]
            ),
            entry(
                id: "yas-marina",
                name: "Yas Marina Circuit",
                location: "Abu Dhabi, UAE",
                lapLengthKm: 5.281,
                raceLaps: 58,
                raceDistanceKm: 306.183,
                drsZones: 2,
                trackMapAssetName: "track-yas-marina",
                aliases: ["abu-dhabi-grand-prix", "2026-abu-dhabi-grand-prix", "yas-marina", "abu-dhabi"]
            ),
            entry(
                id: "baku",
                name: "Baku City Circuit",
                location: "Baku, Azerbaijan",
                lapLengthKm: 6.003,
                raceLaps: 51,
                raceDistanceKm: 306.049,
                drsZones: 2,
                trackMapAssetName: "track-baku",
                aliases: ["azerbaijan-grand-prix", "2026-azerbaijan-grand-prix", "baku"]
            ),
            entry(
                id: "madring",
                name: "Madring",
                location: "Madrid, Spain",
                lapLengthKm: 5.470,
                raceLaps: 56,
                raceDistanceKm: 306.320,
                drsZones: 2,
                trackMapAssetName: "track-madring",
                aliases: ["madrid-grand-prix", "2026-madrid-grand-prix", "madring", "madrid"]
            ),
        ]
    }

    static func browserData(
        from entries: [CircuitLibraryEntry],
        preferredIdentifier: String?,
        selectedCircuitOverride: CircuitScreenData? = nil
    ) -> CircuitBrowserData {
        var circuits = entries.map(\.screenData)

        if let selectedCircuitOverride {
            if let index = circuits.firstIndex(where: { $0.circuit.id == selectedCircuitOverride.circuit.id }) {
                circuits[index] = selectedCircuitOverride
            } else {
                circuits.insert(selectedCircuitOverride, at: 0)
            }
        }

        let defaultCircuitID =
            selectedCircuitOverride?.circuit.id ??
            resolvePreferredCircuitID(in: entries, identifier: preferredIdentifier) ??
            circuits.first?.circuit.id ??
            ""

        let orderedCircuits = rotateCircuits(circuits, soDefaultCircuitIDIsFirst: defaultCircuitID)
        return CircuitBrowserData(circuits: orderedCircuits, defaultCircuitID: defaultCircuitID)
    }

    private static func resolvePreferredCircuitID(
        in entries: [CircuitLibraryEntry],
        identifier: String?
    ) -> String? {
        guard let identifier = identifier?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
              !identifier.isEmpty else {
            return nil
        }

        return entries.first {
            $0.circuit.id.lowercased() == identifier ||
            $0.aliases.map { $0.lowercased() }.contains(identifier)
        }?.circuit.id
    }

    private static func rotateCircuits(
        _ circuits: [CircuitScreenData],
        soDefaultCircuitIDIsFirst defaultCircuitID: String
    ) -> [CircuitScreenData] {
        guard
            let defaultIndex = circuits.firstIndex(where: { $0.circuit.id == defaultCircuitID }),
            defaultIndex > 0
        else {
            return circuits
        }

        return Array(circuits[defaultIndex...]) + circuits[..<defaultIndex]
    }

    private static func entry(
        id: String,
        name: String,
        location: String,
        lapLengthKm: Double,
        raceLaps: Int,
        raceDistanceKm: Double,
        drsZones: Int,
        trackMapAssetName: String,
        aliases: [String]
    ) -> CircuitLibraryEntry {
        CircuitLibraryEntry(
            aliases: aliases,
            circuit: CircuitInfo(
                id: id,
                name: name,
                location: location,
                lapLengthKm: lapLengthKm,
                raceLaps: raceLaps,
                raceDistanceKm: raceDistanceKm,
                drsZones: drsZones,
                trackMapAssetName: trackMapAssetName
            ),
            corners: []
        )
    }
}

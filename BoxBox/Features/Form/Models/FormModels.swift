import Foundation

struct DriverFormResponse: Codable {
    let driver: DriverSummary
    let recentRaceResults: [RaceResult]
    let recentQualifyingResults: [QualifyingResult]
    let insights: FormInsights
}

struct DriverSummary: Codable {
    let id: String
    let name: String
    let team: String
    let points: Int
    let standing: Int
    let teammate: String
}

struct RaceResult: Identifiable, Codable {
    var id: String { grandPrix + "-race" }
    let grandPrix: String
    let position: Int
    let points: Int
    let status: String
}

struct QualifyingResult: Identifiable, Codable {
    var id: String { grandPrix + "-quali" }
    let grandPrix: String
    let position: Int
    let session: String
}

struct FormInsights: Codable {
    let avgRaceFinishLast5: Double
    let avgQualiLast5: Double
    let avgPositionsGained: Double
}

extension DriverSummary {
    var standingText: String {
        "P\(standing) in the standings"
    }

    var pointsText: String {
        "\(points) points"
    }
}

extension RaceResult {
    var positionText: String {
        status.lowercased() == "finished" ? "P\(position)" : status
    }

    var pointsText: String {
        "\(points) pts"
    }

    var isDNF: Bool {
        status.lowercased() != "finished"
    }
}

extension QualifyingResult {
    var positionText: String {
        "P\(position)"
    }
}

extension FormInsights {
    var avgRaceFinishText: String {
        String(format: "%.1f", avgRaceFinishLast5)
    }

    var avgQualiText: String {
        String(format: "%.1f", avgQualiLast5)
    }

    var avgPositionsGainedText: String {
        String(format: "%+.1f", avgPositionsGained)
    }
}

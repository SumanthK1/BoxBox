import Foundation

struct LiveFeedResponse: Codable {
    let session: LiveSession
    let events: [LiveEvent]
}

struct LiveTiresResponse: Codable {
    let sessionId: String
    let drivers: [DriverStintRow]
}

struct LivePitStopsResponse: Codable {
    let fastestStop: FastestPitStop
    let stops: [PitStop]
}

struct LiveRadioResponse: Codable {
    let clips: [RadioClip]
}

struct LiveDashboardData {
    let session: LiveSession
    let events: [LiveEvent]
    let drivers: [DriverStintRow]
    let fastestStop: FastestPitStop
    let pitStops: [PitStop]
    let clips: [RadioClip]
}

struct LiveSession: Codable {
    let id: String
    let status: SessionStatus
    let lap: Int
}

struct LiveEvent: Identifiable, Codable {
    let id: String
    let type: String
    let lap: Int
    let timestampUTC: Date
    let title: String
    let subtitle: String

    enum CodingKeys: String, CodingKey {
        case id
        case type
        case lap
        case timestampUTC = "timestampUtc"
        case title
        case subtitle
    }
}

struct DriverStintRow: Identifiable, Codable {
    let driverId: String
    let driverCode: String
    let position: Int
    let currentCompound: TireCompound
    let stints: [TireStint]

    var id: String { driverId }
}

struct TireStint: Identifiable, Codable {
    let compound: TireCompound
    let lapStart: Int
    let lapEnd: Int

    var id: String { compound.rawValue + "-\(lapStart)-\(lapEnd)" }
}

struct FastestPitStop: Codable {
    let driverCode: String
    let lap: Int
    let durationSeconds: Double
}

struct PitStop: Identifiable, Codable {
    let driverId: String
    let driverCode: String
    let lap: Int
    let durationSeconds: Double
    let fromCompound: TireCompound
    let toCompound: TireCompound

    var id: String { driverId + "-\(lap)" }
}

struct RadioClip: Identifiable, Codable {
    let id: String
    let driverId: String
    let driverCode: String
    let lap: Int
    let timestampUTC: Date
    let title: String
    let audioURL: String
    let transcript: String

    enum CodingKeys: String, CodingKey {
        case id
        case driverId
        case driverCode
        case lap
        case timestampUTC = "timestampUtc"
        case title
        case audioURL = "audioUrl"
        case transcript
    }
}

extension LiveSession {
    var statusDisplayName: String {
        status.rawValue.capitalized
    }

    var displayName: String {
        let trimmedID = id.trimmingCharacters(in: .whitespacesAndNewlines)

        guard trimmedID.contains("-") else {
            return "Session \(trimmedID)"
        }

        return trimmedID
            .split(separator: "-")
            .map { segment in
                let token = String(segment)
                return token.count <= 3 ? token.uppercased() : token.capitalized
            }
            .joined(separator: " ")
    }
}

extension LiveEvent {
    var eventIconName: String {
        switch type {
        case "safety_car":
            return "exclamationmark.triangle.fill"
        case "green_flag":
            return "flag.checkered.2.crossed"
        case "pit_stop":
            return "wrench.and.screwdriver.fill"
        default:
            return "bolt.fill"
        }
    }

    var eventTypeLabel: String {
        switch type {
        case "safety_car":
            return "Safety Car"
        case "green_flag":
            return "Green Flag"
        case "pit_stop":
            return "Pit Event"
        default:
            return "Race Control"
        }
    }
}

extension DriverStintRow {
    var totalLapsCovered: Int {
        max(stints.map { $0.lapEnd }.max() ?? 0, 1)
    }

    var usesDerivedDriverMetadata: Bool {
        driverCode.hasPrefix("DRIVER ")
    }
}

extension TireStint {
    var lapCount: Int {
        max(lapEnd - lapStart + 1, 1)
    }
}

extension FastestPitStop {
    var durationText: String {
        String(format: "%.2fs", durationSeconds)
    }
}

extension PitStop {
    var durationText: String {
        String(format: "%.2fs", durationSeconds)
    }

    var compoundChangeText: String {
        "\(fromCompound.rawValue) to \(toCompound.rawValue)"
    }
}

extension RadioClip {
    private static let unavailableTranscriptPlaceholder = "Transcript unavailable from OpenF1 team radio."

    var timestampText: String {
        timestampUTC.formatted(date: .omitted, time: .shortened)
    }

    var lapLabel: String? {
        lap > 0 ? "Lap \(lap)" : nil
    }

    var hasPlayableAudio: Bool {
        !audioURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var displayTranscript: String? {
        let trimmed = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard
            !trimmed.isEmpty,
            trimmed.caseInsensitiveCompare(Self.unavailableTranscriptPlaceholder) != .orderedSame
        else {
            return nil
        }

        return trimmed
    }
}

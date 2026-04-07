import Foundation

struct HomeScreenData: Codable {
    let grandPrix: GrandPrix
    let nextSession: WeekendSession
    let sessions: [WeekendSession]
}

struct GrandPrix: Codable {
    let id: String
    let name: String
    let circuitName: String
    let country: String
    let round: Int
}

struct WeekendSession: Identifiable, Codable {
    let id: String
    let name: String
    let startTimeUTC: Date
    let endTimeUTC: Date?
    let status: SessionStatus
    let sessionType: String

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case startTimeUTC = "startTimeUtc"
        case endTimeUTC = "endTimeUtc"
        case status
        case sessionType
    }
}

extension HomeScreenData {
    var isSprintWeekend: Bool {
        sessions.contains { $0.isSprintVariant }
    }

    var sortedSessions: [WeekendSession] {
        sessions.sorted { $0.startTimeUTC < $1.startTimeUTC }
    }

    var weekendStatusText: String {
        switch nextSession.status {
        case .live:
            return "Live now"
        case .completed:
            return "Weekend completed"
        case .upcoming, .scheduled:
            return "Up next"
        }
    }
}

extension WeekendSession {
    var isSprintVariant: Bool {
        sessionType.lowercased().contains("sprint")
    }

    var localDateText: String {
        startTimeUTC.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
    }

    var localTimeText: String {
        startTimeUTC.formatted(.dateTime.hour().minute())
    }

    var endLocalTimeText: String? {
        endTimeUTC?.formatted(.dateTime.hour().minute())
    }

    var sessionTypeDisplay: String {
        switch sessionType {
        case "fp1":
            return "Practice"
        case "fp2":
            return "Practice"
        case "fp3":
            return "Practice"
        case "sprint_shootout":
            return "Sprint"
        case "sprint":
            return "Sprint"
        case "qualifying":
            return "Qualifying"
        case "race":
            return "Race"
        default:
            return name
        }
    }
}

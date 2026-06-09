import Foundation

struct StatusResponse: Codable {
    let current:     [String: ZoneCurrentState]
    let history48h:  [String: [SensorEvent]]
    let serverTime:  String
    enum CodingKeys: String, CodingKey {
        case current
        case history48h  = "history_48h"
        case serverTime  = "server_time"
    }
}

struct ZoneCurrentState: Codable {
    let state:       String
    let lastUpdated: String?
    enum CodingKeys: String, CodingKey {
        case state
        case lastUpdated = "last_updated"
    }
    var isActive: Bool { state == "Occupied" || state == "Open" }
    var relativeTime: String {
        guard let raw = lastUpdated, let date = ISO8601DateFormatter().date(from: raw) else { return "No data" }
        return RelativeDateTimeFormatter().localizedString(for: date, relativeTo: .now)
    }
}

struct SensorEvent: Codable, Identifiable {
    var id: String { timestamp }
    let state:     String
    let timestamp: String
    var date: Date? { ISO8601DateFormatter().date(from: timestamp) }
    var isActive: Bool { state == "Occupied" || state == "Open" }
}

enum Zone: String, CaseIterable, Identifiable {
    case bed1, bed2, desk, door
    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .bed1: return "Bed 1"
        case .bed2: return "Bed 2"
        case .desk: return "Desk"
        case .door: return "Door"
        }
    }
    var activeSymbol: String {
        switch self {
        case .bed1, .bed2: return "moon.zzz.fill"
        case .desk: return "lamp.desk.fill"
        case .door: return "door.left.hand.open"
        }
    }
    var idleSymbol: String {
        switch self {
        case .bed1, .bed2: return "bed.double"
        case .desk: return "lamp.desk"
        case .door: return "door.left.hand.closed"
        }
    }
    func statusLabel(isActive: Bool) -> String {
        switch self {
        case .door: return isActive ? "Open" : "Closed"
        default:    return isActive ? "Occupied" : "Empty"
        }
    }
    var showInHistory: Bool { self != .door }
}

struct OccupancyInterval: Identifiable {
    let id = UUID()
    let zone: Zone
    let start: Date
    let end: Date
    var duration: TimeInterval { end.timeIntervalSince(start) }
}

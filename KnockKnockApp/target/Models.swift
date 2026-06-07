// Models.swift
// CozyHome — Data models that decode the /api/status JSON response.
//
// Expected JSON shape:
// {
//   "current": {
//     "bed1": { "state": "Occupied", "last_updated": "2025-06-01T10:30:00+00:00" },
//     ...
//   },
//   "history_48h": {
//     "bed1": [{ "state": "Occupied", "timestamp": "2025-06-01T10:00:00+00:00" }, ...],
//     ...
//   },
//   "server_time": "2025-06-01T12:00:00+00:00"
// }

import Foundation

// MARK: - Top-level response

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

// MARK: - Current state for a single zone

struct ZoneCurrentState: Codable {
    let state:       String        // "Occupied" | "Empty" | "Open" | "Closed"
    let lastUpdated: String?       // ISO-8601 UTC, nil when no events recorded yet

    enum CodingKeys: String, CodingKey {
        case state
        case lastUpdated = "last_updated"
    }

    /// Convenience bool — true when the zone is actively in-use.
    var isActive: Bool {
        state == "Occupied" || state == "Open"
    }

    /// Human-readable relative time string (e.g. "3 min ago").
    var relativeTime: String {
        guard let raw = lastUpdated,
              let date = ISO8601DateFormatter().date(from: raw) else {
            return "No data"
        }
        return RelativeDateTimeFormatter().localizedString(for: date, relativeTo: .now)
    }
}

// MARK: - A single historical event

struct SensorEvent: Codable, Identifiable {
    var id: String { timestamp }   // timestamp is unique enough for list usage

    let state:     String
    let timestamp: String

    /// Parsed Date, returns nil if the string is malformed.
    var date: Date? {
        ISO8601DateFormatter().date(from: timestamp)
    }

    var isActive: Bool {
        state == "Occupied" || state == "Open"
    }
}

// MARK: - Zone metadata (static, used for UI rendering)

enum Zone: String, CaseIterable, Identifiable {
    case bed1 = "bed1"
    case bed2 = "bed2"
    case desk = "desk"
    case door = "door"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .bed1: return "Bed 1"
        case .bed2: return "Bed 2"
        case .desk: return "Desk"
        case .door: return "Door"
        }
    }

    /// SF Symbol name shown in the active/occupied state.
    var activeSymbol: String {
        switch self {
        case .bed1: return "moon.zzz.fill"
        case .bed2: return "moon.zzz.fill"
        case .desk: return "lamp.desk.fill"
        case .door: return "door.left.hand.open"
        }
    }

    /// SF Symbol name shown in the idle/empty state.
    var idleSymbol: String {
        switch self {
        case .bed1: return "bed.double"
        case .bed2: return "bed.double"
        case .desk: return "lamp.desk"
        case .door: return "door.left.hand.closed"
        }
    }

    /// Status verb used in the glanceable text card.
    func statusLabel(isActive: Bool) -> String {
        switch self {
        case .door: return isActive ? "Open"     : "Closed"
        default:    return isActive ? "Occupied" : "Empty"
        }
    }

    /// Determines whether this zone should appear in the 48-hour history chart.
    var showInHistory: Bool { self != .door }
}

// MARK: - Computed Gantt interval
// Built by the ViewModel from the raw SensorEvent array.

struct OccupancyInterval: Identifiable {
    let id   = UUID()
    let zone:  Zone
    let start: Date
    let end:   Date          // If still active, end == now

    var duration: TimeInterval { end.timeIntervalSince(start) }
}

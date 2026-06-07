// HomeViewModel.swift
// CozyHome — ViewModel: network fetching, interval computation, auto-refresh.

import Foundation
import Combine

@MainActor
final class HomeViewModel: ObservableObject {

    // ─────────────────────────────────────────────
    // ← CONFIGURE THIS to your server's local IP ←
    // e.g. "http://192.168.1.50:8000"
    // ─────────────────────────────────────────────
    static let serverBaseURL = "http://192.168.1.100:8000"

    // MARK: - Published state

    @Published var currentStates:  [String: ZoneCurrentState] = [:]
    @Published var ganttIntervals: [OccupancyInterval]        = []
    @Published var serverTime:     Date?
    @Published var isLoading                                   = false
    @Published var error:          String?

    // MARK: - Private

    private var refreshTask: Task<Void, Never>?
    private let refreshInterval: TimeInterval = 10   // Poll every 10 seconds

    // MARK: - Public API

    func startPolling() {
        refreshTask?.cancel()
        refreshTask = Task {
            while !Task.isCancelled {
                await fetchStatus()
                try? await Task.sleep(for: .seconds(refreshInterval))
            }
        }
    }

    func stopPolling() {
        refreshTask?.cancel()
        refreshTask = nil
    }

    // MARK: - Fetch

    private func fetchStatus() async {
        guard let url = URL(string: "\(Self.serverBaseURL)/api/status") else {
            error = "Invalid server URL — check HomeViewModel.serverBaseURL"
            return
        }

        isLoading = (currentStates.isEmpty)   // Only show loader on first fetch
        error     = nil

        do {
            let (data, response) = try await URLSession.shared.data(from: url)

            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                throw URLError(.badServerResponse)
            }

            let decoded = try JSONDecoder().decode(StatusResponse.self, from: data)

            currentStates  = decoded.current
            serverTime     = ISO8601DateFormatter().date(from: decoded.serverTime)
            ganttIntervals = Self.buildIntervals(from: decoded.history48h)

        } catch {
            self.error = "Could not reach server.\n\(error.localizedDescription)"
        }

        isLoading = false
    }

    // MARK: - Gantt interval builder

    /// Converts a list of state-change events into closed [start, end] intervals
    /// suitable for drawing a Gantt / timeline chart.
    private static func buildIntervals(from history: [String: [SensorEvent]]) -> [OccupancyInterval] {
        let now   = Date()
        let start = now.addingTimeInterval(-48 * 3600)
        var result: [OccupancyInterval] = []

        for zone in Zone.allCases where zone.showInHistory {
            let events = history[zone.rawValue] ?? []

            // Filter & sort to the 48-h window
            let sorted = events
                .compactMap { e -> (Date, Bool)? in
                    guard let d = e.date else { return nil }
                    return (d, e.isActive)
                }
                .sorted { $0.0 < $1.0 }

            // Walk events and emit closed intervals for "active" periods
            var intervalStart: Date? = nil

            for (date, active) in sorted {
                if active && intervalStart == nil {
                    intervalStart = max(date, start)
                } else if !active, let s = intervalStart {
                    result.append(OccupancyInterval(zone: zone, start: s, end: date))
                    intervalStart = nil
                }
            }

            // Close any still-open interval up to now
            if let s = intervalStart {
                result.append(OccupancyInterval(zone: zone, start: s, end: now))
            }
        }

        return result
    }

    // MARK: - Convenience helpers

    func state(for zone: Zone) -> ZoneCurrentState {
        currentStates[zone.rawValue] ??
        ZoneCurrentState(state: zone == .door ? "Closed" : "Empty", lastUpdated: nil)
    }

    func isActive(_ zone: Zone) -> Bool {
        state(for: zone).isActive
    }
}

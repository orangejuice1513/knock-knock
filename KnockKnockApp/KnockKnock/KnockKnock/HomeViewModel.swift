import Foundation
import Combine

@MainActor
final class HomeViewModel: ObservableObject {

    // ← SET YOUR SERVER IP HERE
    // static let serverBaseURL = "http://10.27.131.212:8000"
    static let serverBaseURL = "https://catwalk-delicate-osmosis.ngrok-free.dev"
    
    @Published var currentStates:  [String: ZoneCurrentState] = [:]
    @Published var ganttIntervals: [OccupancyInterval]        = []
    @Published var serverTime:     Date?
    @Published var isLoading                                   = false
    @Published var error:          String?

    private var refreshTask: Task<Void, Never>?
    private let refreshInterval: TimeInterval = 10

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

    private func fetchStatus() async {
        guard let url = URL(string: "\(Self.serverBaseURL)/api/status") else {
            error = "Invalid server URL"
            return
        }
        isLoading = currentStates.isEmpty
        error = nil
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

    private static func buildIntervals(from history: [String: [SensorEvent]]) -> [OccupancyInterval] {
        let now   = Date()
        let start = now.addingTimeInterval(-48 * 3600)
        var result: [OccupancyInterval] = []
        for zone in Zone.allCases where zone.showInHistory {
            let events = history[zone.rawValue] ?? []
            let sorted = events.compactMap { e -> (Date, Bool)? in
                guard let d = e.date else { return nil }
                return (d, e.isActive)
            }.sorted { $0.0 < $1.0 }
            var intervalStart: Date? = nil
            for (date, active) in sorted {
                if active && intervalStart == nil {
                    intervalStart = max(date, start)
                } else if !active, let s = intervalStart {
                    result.append(OccupancyInterval(zone: zone, start: s, end: date))
                    intervalStart = nil
                }
            }
            if let s = intervalStart {
                result.append(OccupancyInterval(zone: zone, start: s, end: now))
            }
        }
        return result
    }

    func state(for zone: Zone) -> ZoneCurrentState {
        currentStates[zone.rawValue] ?? ZoneCurrentState(state: zone == .door ? "Closed" : "Empty", lastUpdated: nil)
    }

    func isActive(_ zone: Zone) -> Bool { state(for: zone).isActive }
}

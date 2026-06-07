// HistoryView.swift
// CozyHome — 48-hour occupancy Gantt / timeline chart.
//
// Layout: One horizontal swim-lane per zone (Bed1, Bed2, Desk).
// Each lane is a timeline from 48 hours ago → now.
// Occupied intervals are rendered as rounded capsules coloured by zone accent.

import SwiftUI

struct HistoryView: View {
    @ObservedObject var vm: HomeViewModel

    // The 48-h window bounds, computed once per render
    private var windowEnd:   Date { Date() }
    private var windowStart: Date { windowEnd.addingTimeInterval(-48 * 3600) }

    var body: some View {
        ZStack {
            Color.bg.ignoresSafeArea()

            // Ambient blobs
            Circle()
                .fill(Color.rose.opacity(0.05))
                .frame(width: 300)
                .offset(x: 120, y: -250)
                .blur(radius: 70)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 28) {
                    headerSection
                    timeAxisHeader
                    lanesSection
                    legendSection
                    Spacer(minLength: 40)
                }
                .padding(.horizontal, 20)
                .padding(.top, 60)
            }
        }
    }

    // MARK: - Sections

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("48-Hour History")
                .font(CozyFont.display(24))
                .foregroundStyle(Color.textBase)
            Text("Tap a bar to see duration")
                .font(CozyFont.caption())
                .foregroundStyle(Color.textMuted)
        }
    }

    /// Hour labels across the top of the chart (every 6 hours).
    private var timeAxisHeader: some View {
        GeometryReader { geo in
            let w = geo.size.width
            ZStack(alignment: .leading) {
                // Tick marks at 0, 6, 12, 18, 24, 30, 36, 42, 48 h
                ForEach([0, 6, 12, 18, 24, 30, 36, 42, 48], id: \.self) { hAgo in
                    let x = xOffset(hoursAgo: Double(hAgo), totalWidth: w)
                    VStack(spacing: 4) {
                        Text(hourLabel(hoursAgo: hAgo))
                            .font(CozyFont.caption(10))
                            .foregroundStyle(Color.textMuted)
                        Rectangle()
                            .fill(Color.white.opacity(0.08))
                            .frame(width: 1, height: 6)
                    }
                    .offset(x: x - 12)  // centre-align the label
                }
            }
        }
        .frame(height: 30)
    }

    private var lanesSection: some View {
        VStack(spacing: 16) {
            ForEach(Zone.allCases.filter(\.showInHistory)) { zone in
                swimLane(for: zone)
            }
        }
    }

    private var legendSection: some View {
        HStack(spacing: 20) {
            legendItem(color: .rose.opacity(0.6),   label: "Occupied")
            legendItem(color: .bgOverlay,           label: "Empty")
        }
        .padding(.top, 8)
    }

    private func legendItem(color: Color, label: String) -> some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 4)
                .fill(color)
                .frame(width: 24, height: 12)
                .overlay(
                    RoundedRectangle(cornerRadius: 4)
                        .strokeBorder(Color.white.opacity(0.08), lineWidth: 0.5)
                )
            Text(label)
                .font(CozyFont.caption(12))
                .foregroundStyle(Color.textMuted)
        }
    }

    // MARK: - Swim lane

    private func swimLane(for zone: Zone) -> some View {
        let intervals = vm.ganttIntervals.filter { $0.zone == zone }

        return VStack(alignment: .leading, spacing: 6) {
            // Zone label row
            HStack(spacing: 6) {
                Image(systemName: zone.activeSymbol)
                    .font(.system(size: 12))
                    .foregroundStyle(zone.accentColor)
                Text(zone.displayName)
                    .font(CozyFont.caption(13))
                    .foregroundStyle(Color.textSubtle)
            }

            // Lane track
            GeometryReader { geo in
                let w = geo.size.width
                ZStack(alignment: .leading) {
                    // Background track
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color.bgOverlay)
                        .frame(height: 30)

                    // Occupied intervals
                    ForEach(intervals) { interval in
                        IntervalBar(
                            interval:    interval,
                            windowStart: windowStart,
                            windowEnd:   windowEnd,
                            totalWidth:  w
                        )
                    }

                    // "Now" indicator
                    Rectangle()
                        .fill(Color.textMuted.opacity(0.4))
                        .frame(width: 1.5, height: 34)
                        .offset(x: w - 1)
                }
            }
            .frame(height: 30)
        }
    }

    // MARK: - Coordinate helpers

    /// X position of a point that is `hoursAgo` hours before now.
    private func xOffset(hoursAgo: Double, totalWidth: CGFloat) -> CGFloat {
        let fraction = 1.0 - (hoursAgo / 48.0)
        return totalWidth * fraction
    }

    private func hourLabel(hoursAgo: Int) -> String {
        if hoursAgo == 0 { return "now" }
        let date = Date().addingTimeInterval(-Double(hoursAgo) * 3600)
        let f = DateFormatter()
        f.dateFormat = "ha"
        return f.string(from: date).lowercased()
    }
}

// MARK: - Interval bar

private struct IntervalBar: View {
    let interval:    OccupancyInterval
    let windowStart: Date
    let windowEnd:   Date
    let totalWidth:  CGFloat

    @State private var showPopover = false

    private var startFraction: CGFloat {
        let clamped = max(interval.start, windowStart)
        return CGFloat(clamped.timeIntervalSince(windowStart) / windowEnd.timeIntervalSince(windowStart))
    }

    private var endFraction: CGFloat {
        let clamped = min(interval.end, windowEnd)
        return CGFloat(clamped.timeIntervalSince(windowStart) / windowEnd.timeIntervalSince(windowStart))
    }

    private var barWidth: CGFloat { max((endFraction - startFraction) * totalWidth, 4) }
    private var barOffset: CGFloat { startFraction * totalWidth }

    var body: some View {
        RoundedRectangle(cornerRadius: 6, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [interval.zone.accentColor, interval.zone.accentColor.opacity(0.7)],
                    startPoint: .leading, endPoint: .trailing
                )
            )
            .frame(width: barWidth, height: 26)
            .shadow(color: interval.zone.glowColor, radius: 4)
            .offset(x: barOffset)
            .onTapGesture { showPopover.toggle() }
            .popover(isPresented: $showPopover) {
                durationPopover
                    .padding()
                    .frame(minWidth: 200)
                    .presentationCompactAdaptation(.popover)
            }
    }

    private var durationPopover: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: interval.zone.activeSymbol)
                    .foregroundStyle(interval.zone.accentColor)
                Text(interval.zone.displayName)
                    .font(CozyFont.headline(15))
                    .foregroundStyle(Color.textBase)
            }

            Divider().background(Color.white.opacity(0.1))

            label("Start",    value: interval.start.formatted(date: .omitted, time: .shortened))
            label("End",      value: interval.end.formatted(date: .omitted, time: .shortened))
            label("Duration", value: durationString)
        }
        .background(Color.bgSurface)
    }

    private func label(_ title: String, value: String) -> some View {
        HStack {
            Text(title)
                .font(CozyFont.caption())
                .foregroundStyle(Color.textMuted)
            Spacer()
            Text(value)
                .font(CozyFont.caption())
                .foregroundStyle(Color.textBase)
        }
    }

    private var durationString: String {
        let mins = Int(interval.duration / 60)
        if mins < 60 { return "\(mins)m" }
        let h = mins / 60; let m = mins % 60
        return m == 0 ? "\(h)h" : "\(h)h \(m)m"
    }
}

#Preview {
    HistoryView(vm: HomeViewModel())
        .preferredColorScheme(.dark)
}

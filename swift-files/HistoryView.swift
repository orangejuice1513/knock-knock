import SwiftUI

struct HistoryView: View {
    @ObservedObject var vm: HomeViewModel
    private var windowEnd:   Date { Date() }
    private var windowStart: Date { windowEnd.addingTimeInterval(-48 * 3600) }

    var body: some View {
        ZStack {
            Color.bg.ignoresSafeArea()
            Circle().fill(Color.rose.opacity(0.05)).frame(width: 300).offset(x: 120, y: -250).blur(radius: 70)
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 28) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("48-Hour History").font(CozyFont.display(24)).foregroundStyle(Color.textBase)
                        Text("Tap a bar to see duration").font(CozyFont.caption()).foregroundStyle(Color.textMuted)
                    }
                    timeAxisHeader
                    VStack(spacing: 16) {
                        ForEach(Zone.allCases.filter(\.showInHistory)) { zone in swimLane(for: zone) }
                    }
                    HStack(spacing: 20) {
                        legendItem(color: .rose.opacity(0.6), label: "Occupied")
                        legendItem(color: .bgOverlay,         label: "Empty")
                    }.padding(.top, 8)
                    Spacer(minLength: 40)
                }
                .padding(.horizontal, 20).padding(.top, 60)
            }
        }
    }

    private var timeAxisHeader: some View {
        GeometryReader { geo in
            let w = geo.size.width
            ZStack(alignment: .leading) {
                ForEach([0, 6, 12, 18, 24, 30, 36, 42, 48], id: \.self) { hAgo in
                    let x = xOffset(hoursAgo: Double(hAgo), totalWidth: w)
                    VStack(spacing: 4) {
                        Text(hourLabel(hoursAgo: hAgo)).font(CozyFont.caption(10)).foregroundStyle(Color.textMuted)
                        Rectangle().fill(Color.white.opacity(0.08)).frame(width: 1, height: 6)
                    }.offset(x: x - 12)
                }
            }
        }.frame(height: 30)
    }

    private func swimLane(for zone: Zone) -> some View {
        let intervals = vm.ganttIntervals.filter { $0.zone == zone }
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: zone.activeSymbol).font(.system(size: 12)).foregroundStyle(zone.accentColor)
                Text(zone.displayName).font(CozyFont.caption(13)).foregroundStyle(Color.textSubtle)
            }
            GeometryReader { geo in
                let w = geo.size.width
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.bgOverlay).frame(height: 30)
                    ForEach(intervals) { interval in
                        IntervalBar(interval: interval, windowStart: windowStart, windowEnd: windowEnd, totalWidth: w)
                    }
                    Rectangle().fill(Color.textMuted.opacity(0.4)).frame(width: 1.5, height: 34).offset(x: w - 1)
                }
            }.frame(height: 30)
        }
    }

    private func legendItem(color: Color, label: String) -> some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 4).fill(color).frame(width: 24, height: 12)
                .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(Color.white.opacity(0.08), lineWidth: 0.5))
            Text(label).font(CozyFont.caption(12)).foregroundStyle(Color.textMuted)
        }
    }

    private func xOffset(hoursAgo: Double, totalWidth: CGFloat) -> CGFloat {
        CGFloat(1.0 - (hoursAgo / 48.0)) * totalWidth
    }

    private func hourLabel(hoursAgo: Int) -> String {
        if hoursAgo == 0 { return "now" }
        let date = Date().addingTimeInterval(-Double(hoursAgo) * 3600)
        let f = DateFormatter(); f.dateFormat = "ha"
        return f.string(from: date).lowercased()
    }
}

private struct IntervalBar: View {
    let interval:    OccupancyInterval
    let windowStart: Date
    let windowEnd:   Date
    let totalWidth:  CGFloat
    @State private var showPopover = false

    private var startFraction: CGFloat {
        CGFloat(max(interval.start, windowStart).timeIntervalSince(windowStart) / windowEnd.timeIntervalSince(windowStart))
    }
    private var endFraction: CGFloat {
        CGFloat(min(interval.end, windowEnd).timeIntervalSince(windowStart) / windowEnd.timeIntervalSince(windowStart))
    }
    private var barWidth: CGFloat { max((endFraction - startFraction) * totalWidth, 4) }
    private var barOffset: CGFloat { startFraction * totalWidth }

    var body: some View {
        RoundedRectangle(cornerRadius: 6, style: .continuous)
            .fill(LinearGradient(colors: [interval.zone.accentColor, interval.zone.accentColor.opacity(0.7)], startPoint: .leading, endPoint: .trailing))
            .frame(width: barWidth, height: 26)
            .shadow(color: interval.zone.glowColor, radius: 4)
            .offset(x: barOffset)
            .onTapGesture { showPopover.toggle() }
            .popover(isPresented: $showPopover) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        Image(systemName: interval.zone.activeSymbol).foregroundStyle(interval.zone.accentColor)
                        Text(interval.zone.displayName).font(CozyFont.headline(15)).foregroundStyle(Color.textBase)
                    }
                    Divider().background(Color.white.opacity(0.1))
                    HStack { Text("Start").font(CozyFont.caption()).foregroundStyle(Color.textMuted); Spacer(); Text(interval.start.formatted(date: .omitted, time: .shortened)).font(CozyFont.caption()).foregroundStyle(Color.textBase) }
                    HStack { Text("End").font(CozyFont.caption()).foregroundStyle(Color.textMuted); Spacer(); Text(interval.end.formatted(date: .omitted, time: .shortened)).font(CozyFont.caption()).foregroundStyle(Color.textBase) }
                    HStack { Text("Duration").font(CozyFont.caption()).foregroundStyle(Color.textMuted); Spacer(); Text(durationString).font(CozyFont.caption()).foregroundStyle(Color.textBase) }
                }
                .padding().frame(minWidth: 200).background(Color.bgSurface)
                .presentationCompactAdaptation(.popover)
            }
    }

    private var durationString: String {
        let mins = Int(interval.duration / 60)
        if mins < 60 { return "\(mins)m" }
        let h = mins / 60; let m = mins % 60
        return m == 0 ? "\(h)h" : "\(h)h \(m)m"
    }
}

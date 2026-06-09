import SwiftUI

struct GlanceableStatusCard: View {
    @ObservedObject var vm: HomeViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Image(systemName: "house.fill").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.rose)
                Text("Room Status").font(CozyFont.caption(13)).foregroundStyle(Color.textSubtle)
                Spacer()
                HStack(spacing: 5) {
                    Circle().fill(Color.love).frame(width: 6, height: 6).modifier(PulsingModifier())
                    Text("Live").font(CozyFont.caption(11)).foregroundStyle(Color.textMuted)
                }
            }
            Divider().background(Color.white.opacity(0.08)).padding(.vertical, 10)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(Zone.allCases) { zone in StatusPill(zone: zone, isActive: vm.isActive(zone)) }
            }
        }
        .padding(.horizontal, 20).padding(.vertical, 16)
        .frostedCard(cornerRadius: 26)
        .padding(.horizontal, 16).padding(.bottom, 20)
    }
}

private struct StatusPill: View {
    let zone: Zone
    let isActive: Bool
    var body: some View {
        HStack(spacing: 7) {
            Image(systemName: isActive ? zone.activeSymbol : zone.idleSymbol)
                .font(.system(size: 13)).foregroundStyle(isActive ? zone.accentColor : .textMuted)
            VStack(alignment: .leading, spacing: 1) {
                Text(zone.displayName).font(CozyFont.caption(12)).foregroundStyle(Color.textBase)
                Text(zone.statusLabel(isActive: isActive)).font(CozyFont.caption(11)).foregroundStyle(isActive ? zone.accentColor : .textMuted)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12).padding(.vertical, 9)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(isActive ? zone.accentColor.opacity(0.12) : Color.bgOverlay.opacity(0.6)))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(isActive ? zone.accentColor.opacity(0.3) : Color.white.opacity(0.05), lineWidth: 1))
        .animation(.spring(response: 0.4), value: isActive)
    }
}

private struct PulsingModifier: ViewModifier {
    @State private var scale: CGFloat = 1
    func body(content: Content) -> some View {
        content.scaleEffect(scale).onAppear {
            withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) { scale = 1.5 }
        }
    }
}

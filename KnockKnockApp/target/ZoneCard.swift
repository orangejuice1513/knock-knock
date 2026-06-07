// ZoneCard.swift
// CozyHome — Animated zone tile for the dashboard grid.

import SwiftUI

struct ZoneCard: View {
    let zone:     Zone
    let isActive: Bool
    let lastSeen: String

    // Pulsing animation state
    @State private var pulseScale: CGFloat = 1.0
    @State private var appeared  = false

    var body: some View {
        VStack(spacing: 12) {
            iconLayer
            labelLayer
        }
        .padding(.vertical, 20)
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity)
        .background(cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(cardBorder)
        .shadow(color: isActive ? zone.glowColor : .clear, radius: 18, y: 4)
        .animation(.spring(response: 0.5, dampingFraction: 0.7), value: isActive)
        .onAppear {
            withAnimation(.easeOut(duration: 0.4)) { appeared = true }
            startPulse()
        }
        .onChange(of: isActive) { _ in startPulse() }
    }

    // MARK: - Sub-views

    private var iconLayer: some View {
        ZStack {
            // Glow halo (visible only when active)
            Circle()
                .fill(zone.accentColor.opacity(isActive ? 0.18 : 0))
                .frame(width: 72, height: 72)
                .scaleEffect(pulseScale)

            Image(systemName: isActive ? zone.activeSymbol : zone.idleSymbol)
                .font(.system(size: 32, weight: .light))
                .foregroundStyle(isActive ? zone.accentColor : .textMuted)
                .symbolEffect(.bounce, value: isActive)
                .glowing(color: isActive ? zone.glowColor : .clear, radius: 20)
        }
        .frame(width: 72, height: 72)
    }

    private var labelLayer: some View {
        VStack(spacing: 4) {
            Text(zone.displayName)
                .font(CozyFont.headline(15))
                .foregroundStyle(Color.textBase)

            Text(zone.statusLabel(isActive: isActive))
                .font(CozyFont.caption())
                .foregroundStyle(isActive ? zone.accentColor : .textMuted)
                .padding(.horizontal, 10)
                .padding(.vertical, 3)
                .background(
                    Capsule().fill(isActive ? zone.accentColor.opacity(0.15) : Color.bgOverlay)
                )

            Text(lastSeen)
                .font(CozyFont.caption(11))
                .foregroundStyle(Color.textMuted)
                .lineLimit(1)
        }
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 22, style: .continuous)
            .fill(
                LinearGradient(
                    colors: isActive
                        ? [Color.bgOverlay, zone.accentColor.opacity(0.08)]
                        : [Color.bgSurface, Color.bgSurface],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
    }

    private var cardBorder: some View {
        RoundedRectangle(cornerRadius: 22, style: .continuous)
            .strokeBorder(
                isActive
                    ? zone.accentColor.opacity(0.35)
                    : Color.white.opacity(0.06),
                lineWidth: 1
            )
    }

    // MARK: - Pulse animation (only when active)

    private func startPulse() {
        guard isActive else {
            withAnimation(.easeOut(duration: 0.3)) { pulseScale = 1.0 }
            return
        }
        withAnimation(
            .easeInOut(duration: 1.8).repeatForever(autoreverses: true)
        ) {
            pulseScale = 1.12
        }
    }
}

#Preview {
    HStack {
        ZoneCard(zone: .desk, isActive: true,  lastSeen: "2 min ago")
        ZoneCard(zone: .bed1, isActive: false, lastSeen: "1 hr ago")
    }
    .padding()
    .background(Color.bg)
}

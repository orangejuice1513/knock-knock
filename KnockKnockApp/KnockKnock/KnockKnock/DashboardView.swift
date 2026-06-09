// DashboardView.swift
// CozyHome — Main dashboard: stylised room map + summary pill.

import SwiftUI

struct DashboardView: View {
    @ObservedObject var vm: HomeViewModel
    @State private var headerAppeared = false

    var body: some View {
        ZStack(alignment: .bottom) {
            backgroundLayer

            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    headerSection.padding(.top, 60)
                    roomMapSection
                    Spacer(minLength: 100)
                }
            }

            // Single-line summary pill pinned above tab bar
            summaryBar
                .padding(.bottom, 90)

            if let error = vm.error {
                ErrorBanner(message: error)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(10)
            }
        }
        .ignoresSafeArea(edges: .bottom)
    }

    // MARK: - Summary bar

    private var summaryBar: some View {
        Text(summaryText)
            .font(CozyFont.caption(13))
            .foregroundStyle(Color.textBase)
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .background(
                Capsule()
                    .fill(.ultraThinMaterial)
                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.10), lineWidth: 1))
            )
            .shadow(color: .black.opacity(0.2), radius: 8, y: 2)
            .animation(.easeInOut(duration: 0.4), value: summaryText)
    }

    /// Builds a concise one-line room summary.
    private var summaryText: String {
        let occupied = Zone.allCases.filter { zone in
            zone != .door && vm.isActive(zone)
        }.map(\.displayName)

        let doorOpen = vm.isActive(.door)

        var parts: [String] = []

        if occupied.isEmpty {
            parts.append("Room empty")
        } else if occupied.count == Zone.allCases.filter({ $0 != .door }).count {
            parts.append("Room occupied")
        } else {
            parts.append(occupied.joined(separator: " & ") + " occupied")
        }

        if doorOpen { parts.append("door open") }

        return parts.joined(separator: " · ")
    }

    // MARK: - Layers

    private var backgroundLayer: some View {
        ZStack {
            Color.bg
            Circle().fill(Color.iris.opacity(0.06)).frame(width: 350, height: 350).offset(x: -80, y: -200).blur(radius: 60)
            Circle().fill(Color.rose.opacity(0.07)).frame(width: 300, height: 300).offset(x: 130, y: 100).blur(radius: 70)
            Circle().fill(Color.gold.opacity(0.04)).frame(width: 200, height: 200).offset(x: -60, y: 250).blur(radius: 50)
        }.ignoresSafeArea()
    }

    private var headerSection: some View {
        VStack(spacing: 4) {
            Text("our room 🌙")
                .font(CozyFont.display(30))
                .foregroundStyle(
                    LinearGradient(colors: [Color.textBase, Color.rose], startPoint: .leading, endPoint: .trailing)
                )
            if let serverTime = vm.serverTime {
                Text("Last updated \(serverTime, formatter: timeFormatter)")
                    .font(CozyFont.caption()).foregroundStyle(Color.textMuted)
            }
        }
        .frame(maxWidth: .infinity)
        .opacity(headerAppeared ? 1 : 0).offset(y: headerAppeared ? 0 : -8)
        .onAppear { withAnimation(.easeOut(duration: 0.5).delay(0.1)) { headerAppeared = true } }
    }

    private var roomMapSection: some View {
        VStack(spacing: 14) {
            HStack {
                Text("Room")
                    .font(CozyFont.caption()).foregroundStyle(Color.textMuted)
                    .padding(.horizontal, 10).padding(.vertical, 4)
                    .background(Capsule().fill(Color.bgOverlay))
                Spacer()
            }.padding(.horizontal, 20)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                ForEach(Zone.allCases) { zone in
                    ZoneCard(
                        zone:     zone,
                        isActive: vm.isActive(zone),
                        lastSeen: vm.state(for: zone).relativeTime
                    )
                    .padding(.horizontal, 2)
                }
            }.padding(.horizontal, 16)
        }
    }
}

// MARK: - Error banner

private struct ErrorBanner: View {
    let message: String
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "wifi.exclamationmark").foregroundStyle(Color.love)
            Text(message).font(CozyFont.caption(12)).foregroundStyle(Color.textBase).lineLimit(2)
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .frostedCard(cornerRadius: 16)
        .padding(.horizontal, 20).padding(.top, 60)
        .frame(maxWidth: .infinity, alignment: .top)
    }
}

private let timeFormatter: DateFormatter = {
    let f = DateFormatter(); f.timeStyle = .short; return f
}()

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
                    Spacer(minLength: 140)
                }
            }
            VStack(spacing: 0) {
                LinearGradient(colors: [Color.bg.opacity(0), Color.bg.opacity(0.95)], startPoint: .top, endPoint: .bottom)
                    .frame(height: 48).allowsHitTesting(false)
                GlanceableStatusCard(vm: vm).background(Color.bg)
            }
            if let error = vm.error {
                ErrorBanner(message: error).transition(.move(edge: .top).combined(with: .opacity)).zIndex(10)
            }
        }
        .ignoresSafeArea(edges: .bottom)
    }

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
            Text("cozy home 🌙")
                .font(CozyFont.display(30))
                .foregroundStyle(LinearGradient(colors: [Color.textBase, Color.rose], startPoint: .leading, endPoint: .trailing))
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
                Text("Room").font(CozyFont.caption()).foregroundStyle(Color.textMuted)
                    .padding(.horizontal, 10).padding(.vertical, 4)
                    .background(Capsule().fill(Color.bgOverlay))
                Spacer()
            }.padding(.horizontal, 20)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                ForEach(Zone.allCases) { zone in
                    ZoneCard(zone: zone, isActive: vm.isActive(zone), lastSeen: vm.state(for: zone).relativeTime)
                        .padding(.horizontal, 2)
                }
            }.padding(.horizontal, 16)
        }
    }
}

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

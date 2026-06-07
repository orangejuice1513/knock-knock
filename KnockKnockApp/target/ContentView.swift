// ContentView.swift
// CozyHome — Root tab view that wires the Dashboard and History tabs.

import SwiftUI

struct ContentView: View {
    @StateObject private var vm = HomeViewModel()
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView(vm: vm)
                .tabItem {
                    Label("Home", systemImage: selectedTab == 0 ? "house.fill" : "house")
                }
                .tag(0)

            HistoryView(vm: vm)
                .tabItem {
                    Label("History", systemImage: "chart.bar.fill")
                }
                .tag(1)
        }
        .tint(Color.rose)
        // Force dark mode for the cozy aesthetic
        .preferredColorScheme(.dark)
        .onAppear { vm.startPolling() }
        .onDisappear { vm.stopPolling() }
        // Tab bar tinted to match the palette
        .toolbarBackground(Color.bgSurface.opacity(0.95), for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
    }
}

@main
struct CozyHomeApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

#Preview {
    ContentView()
}

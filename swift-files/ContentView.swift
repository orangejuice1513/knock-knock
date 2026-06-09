import SwiftUI

struct ContentView: View {
    @StateObject private var vm = HomeViewModel()
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView(vm: vm)
                .tabItem { Label("Home", systemImage: selectedTab == 0 ? "house.fill" : "house") }
                .tag(0)
            HistoryView(vm: vm)
                .tabItem { Label("History", systemImage: "chart.bar.fill") }
                .tag(1)
        }
        .tint(Color.rose)
        .preferredColorScheme(.dark)
        .onAppear { vm.startPolling() }
        .onDisappear { vm.stopPolling() }
    }
}

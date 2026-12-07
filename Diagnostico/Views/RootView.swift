import SwiftUI

struct RootView: View {
    var body: some View {
        TabView {
            NavigationStack { DashboardView() }
                .tabItem { Label("Painel", systemImage: "gauge.with.dots.needle.50percent") }

            NavigationStack { CleanupView() }
                .tabItem { Label("Limpeza", systemImage: "sparkles") }

            NavigationStack { StorageView() }
                .tabItem { Label("Armazenamento", systemImage: "internaldrive") }

            NavigationStack { BatteryChecklistView() }
                .tabItem { Label("Bateria", systemImage: "battery.75percent") }
        }
    }
}

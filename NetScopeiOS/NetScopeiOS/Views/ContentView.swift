import SwiftUI

struct ContentView: View {
    @StateObject private var service = NetworkService()

    var body: some View {
        TabView {
            NavigationStack {
                CellularView(service: service)
            }
            .tabItem {
                Label("蜂窝网络", systemImage: "antenna.radiowaves.left.and.right")
            }

            NavigationStack {
                WifiView(service: service)
            }
            .tabItem {
                Label("Wi-Fi", systemImage: "wifi")
            }

            NavigationStack {
                SpeedTestView(service: service)
            }
            .tabItem {
                Label("测速", systemImage: "speedometer")
            }

            NavigationStack {
                ProtocolsView(service: service)
            }
            .tabItem {
                Label("通信协议", systemImage: "network")
            }
        }
        .tint(Theme.accent)
        .preferredColorScheme(.dark)
        .background(Theme.background.ignoresSafeArea())
    }
}

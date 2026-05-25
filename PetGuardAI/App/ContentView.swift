import SwiftUI

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedTab: Tab = .home

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView()
                .tabItem {
                    Label("Home", systemImage: "house")
                }
                .tag(Tab.home)

            AnalyzeView()
                .tabItem {
                    Label("Analyze", systemImage: "stethoscope")
                }
                .tag(Tab.analyze)

            JournalView()
                .tabItem {
                    Label("Journal", systemImage: "book")
                }
                .tag(Tab.journal)

            CareView()
                .tabItem {
                    Label("Care", systemImage: "cross.case")
                }
                .tag(Tab.care)

            ProfileView()
                .tabItem {
                    Label("Profile", systemImage: "person.crop.circle")
                }
                .tag(Tab.profile)
        }
        .tint(appState.accentColor)
        .environmentObject(appState.subscriptionState)
        .sheet(isPresented: $appState.subscriptionState.showPaywall) {
            PaywallView(subscriptionState: appState.subscriptionState)
        }
    }
}

enum Tab: Hashable {
    case home
    case analyze
    case journal
    case care
    case profile
}

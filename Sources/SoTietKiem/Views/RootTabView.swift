import SwiftUI

struct RootTabView: View {
    @Environment(LedgerStore.self) private var store

    enum TabID: Hashable {
        case week
        case accounts
        case debts
        case settings
    }

    @State private var selectedTab: TabID = .week

    var body: some View {
        TabView(selection: $selectedTab) {
            WeeklyOverviewView()
                .tabItem {
                    Label("Tuần này", systemImage: "calendar")
                }
                .tag(TabID.week)

            AccountsView()
                .tabItem {
                    Label("Tài khoản", systemImage: "building.columns")
                }
                .tag(TabID.accounts)

            DebtsView()
                .tabItem {
                    Label("Sổ nợ", systemImage: "person.2")
                }
                .tag(TabID.debts)

            SettingsView()
                .tabItem {
                    Label("Cài đặt", systemImage: "gearshape")
                }
                .tag(TabID.settings)
        }
        .tint(Theme.accent)
        .sensoryFeedback(.selection, trigger: selectedTab)
    }
}

import SwiftUI

@main
struct SoTietKiemApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var store = LedgerStore()

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environment(store)
                .onOpenURL { url in
                    store.handleIncomingURL(url)
                }
                .onChange(of: scenePhase) { _, newPhase in
                    if newPhase == .active {
                        store.reloadFromDisk()
                    }
                }
        }
    }
}

import SwiftUI

@main
struct BloomYourBodyApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var store = MissionStore()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active { store.checkAndResetIfNewDay() }
                }
                .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
                    store.checkAndResetIfNewDay()
                }
        }
    }
}

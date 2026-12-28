import SwiftUI

@main
struct BloomYourBodyApp: App {
    @StateObject private var store = MissionStore()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
        }
    }
}

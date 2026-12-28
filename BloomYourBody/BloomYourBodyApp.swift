import CoreText
import SwiftUI

@main
struct BloomYourBodyApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var store = MissionStore()
    @StateObject private var intro = IntroAcceptanceStore()

    init() {
        if let url = Bundle.main.url(forResource: "VT323-Regular", withExtension: "ttf") {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
    
    var body: some Scene {
        WindowGroup {
            Group {
                if intro.accepted {
                    ContentView()
                        .environmentObject(store)
                        .onChange(of: scenePhase) { _, phase in
                            if phase == .active { store.checkAndResetIfNewDay() }
                        }
                        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
                            store.checkAndResetIfNewDay()
                        }
                } else {
                    IntroView {
                        intro.markAccepted()
                    }
                }
            }
        }
    }
}

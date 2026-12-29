import CoreText
import SwiftUI

@main
struct BloomYourBodyApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var store = MissionStore()
    @StateObject private var intro = IntroAcceptanceStore()
    @StateObject private var heroStore = HeroStore()
    @StateObject private var notifications = MiniNotificationStore()

    init() {
        if let url = Bundle.main.url(forResource: "VT323-Regular", withExtension: "ttf") {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if !intro.accepted {
                    IntroView {
                        intro.markAccepted()
                    }
                } else if !heroStore.isCreated {
                    HeroCreatorView()
                        .environmentObject(heroStore)
                } else if !store.onboardingCompleted {
                    HabitOnboardingView()
                        .environmentObject(store)
                } else {
                    ContentView()
                        .environmentObject(store)
                        .environmentObject(heroStore)
                        .environmentObject(notifications)
                        .onChange(of: scenePhase) { _, phase in
                            if phase == .active { store.checkAndResetIfNewDay() }
                        }
                        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
                            store.checkAndResetIfNewDay()
                        }
                }
            }
        }
    }
}

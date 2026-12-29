import Foundation

@main
struct IntroAcceptanceChecks {
    @MainActor
    static func main() {
        let suite = "com.adri.BloomYourBody.intro.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }

        let store = IntroAcceptanceStore(defaults: defaults)
        precondition(!store.accepted, "La intro debe mostrarse antes de aceptar")
        store.markAccepted()
        precondition(store.accepted)

        let reopened = IntroAcceptanceStore(defaults: defaults)
        precondition(reopened.accepted, "Aceptar debe persistir y no repetir la intro")
        print("PASS: intro acceptance persists only after accept")
    }
}

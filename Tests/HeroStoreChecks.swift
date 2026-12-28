import Foundation

@main
struct HeroStoreChecks {
    @MainActor
    static func main() {
        let suite = "com.adri.BloomYourBody.hero.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }

        let store = HeroStore(defaults: defaults)
        precondition(!store.isCreated)
        precondition(!store.saveCreated(name: "   "))
        store.updateDraft(Hero(name: "Luz", skin: 2, hair: 3, hairColor: 4, eyes: 1, glasses: 1, clothes: 2))
        precondition(!store.isCreated)
        precondition(store.saveCreated(name: "Luz"))
        precondition(store.isCreated && store.hero.clothes == 2)

        let reopened = HeroStore(defaults: defaults)
        precondition(reopened.isCreated && reopened.hero.name == "Luz" && reopened.hero.hair == 3)
        precondition(BloomStage(level: 1) == .seed)
        precondition(BloomStage(level: 2) == .sprout && BloomStage(level: 3) == .sprout)
        precondition(BloomStage(level: 4) == .bud && BloomStage(level: 5) == .bud)
        precondition(BloomStage(level: 6) == .flower)
        print("PASS: hero creator persistence and flower brooch stages")
    }
}

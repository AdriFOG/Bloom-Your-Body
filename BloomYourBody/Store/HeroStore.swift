import Combine
import Foundation

@MainActor
final class HeroStore: ObservableObject {
    @Published private(set) var hero: Hero
    @Published private(set) var created: Bool

    private let defaults: UserDefaults
    private let heroKey = "bloom_hero_v1"
    private let createdKey = "bloom_hero_created_v1"

    var isCreated: Bool { created && hero.isCreated }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let loaded: Hero
        if let data = defaults.data(forKey: heroKey),
           let saved = try? JSONDecoder().decode(Hero.self, from: data) {
            loaded = saved
        } else {
            loaded = .empty
        }
        hero = loaded
        created = defaults.bool(forKey: createdKey) && loaded.isCreated
    }

    func updateDraft(_ hero: Hero) {
        self.hero = hero
        saveHero()
    }

    func saveCreated(name: String) -> Bool {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        var next = hero
        next.name = String(trimmed.prefix(16))
        hero = next
        created = true
        defaults.set(true, forKey: createdKey)
        saveHero()
        return true
    }

    private func saveHero() {
        if let data = try? JSONEncoder().encode(hero) {
            defaults.set(data, forKey: heroKey)
        }
    }
}

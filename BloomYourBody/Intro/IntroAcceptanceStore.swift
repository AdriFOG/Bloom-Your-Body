import Foundation
import Combine

@MainActor
final class IntroAcceptanceStore: ObservableObject {
    @Published private(set) var accepted: Bool

    private let defaults: UserDefaults
    private let key = "bloom_intro_accepted_v1"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        accepted = defaults.bool(forKey: key)
    }

    func markAccepted() {
        guard !accepted else { return }
        accepted = true
        defaults.set(true, forKey: key)
    }
}

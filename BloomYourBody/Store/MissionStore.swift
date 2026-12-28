import Foundation
import Combine

// Saved in the same v1 snapshot as missions and XP. Dates are local civil
// dates, independent of the clock used to measure a gesture.
struct SpellProgress: Codable, Equatable {
    var victories: [String] = []
    var lastVictory = 0
    var pageID: String?
    var offset = 0
    var hearts = 3
    var faults = 0
    var misses = 0
    var failed = false
    var reviewing = false
    var postponed = 0

    static func dayKey(_ date: Date, zone: TimeZone = .current) -> Int {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return (parts.year ?? 0) * 10000 + (parts.month ?? 0) * 100 + (parts.day ?? 0)
    }
}

@MainActor
class MissionStore: ObservableObject {
    @Published private(set) var missions: [Mission] = []
    @Published private(set) var totalXP: Int = 0
    
    @Published private(set) var spell = SpellProgress()
    @Published private(set) var spellDay = 0

    private struct Progress: Codable {
        let missions: [Mission]
        let totalXP: Int
        let day: Date
        let spell: SpellProgress?
    }

    private let defaults: UserDefaults
    private let now: () -> Date
    private let progressKey = "bloom_progress_v1"
    private var day: Date

    var level: Int {
        (totalXP / 100) + 1
    }
    
    var xpInCurrentLevel: Int {
        totalXP % 100
    }
    
    init(defaults: UserDefaults = .standard, now: @escaping () -> Date = Date.init) {
        self.defaults = defaults
        self.now = now
        day = now()

        let decoder = JSONDecoder()
        if let data = defaults.data(forKey: progressKey),
           let progress = try? decoder.decode(Progress.self, from: data) {
            missions = progress.missions
            totalXP = progress.totalXP
            day = progress.day
            spell = progress.spell ?? SpellProgress()
        } else {
            // Conserva el progreso de las instalaciones anteriores.
            totalXP = defaults.integer(forKey: "bloom_total_xp")
            if let data = defaults.data(forKey: "bloom_missions"),
               let saved = try? decoder.decode([Mission].self, from: data) {
                missions = saved
                day = defaults.object(forKey: "bloom_last_reset") as? Date ?? day
            } else {
                missions = defaultMissions()
            }
            save()
        }
        checkAndResetIfNewDay()
    }

    func addXP(_ amount: Int) {
        guard amount > 0 else { return }
        totalXP += amount
        save()
    }

    // Award only on the transition to a new victory, in one save with XP.
    @discardableResult
    func recordSpell(_ updated: SpellProgress, winning pageID: String? = nil) -> Bool {
        guard updated.victories == spell.victories, updated.lastVictory == spell.lastVictory else { return false }
        var next = updated
        if let pageID {
            let today = SpellProgress.dayKey(now())
            guard pageID == spell.pageID, spell.lastVictory < today,
                  !spell.victories.contains(pageID) else { return false }
            next.victories.append(pageID)
            next.lastVictory = today
            totalXP += 30
        }
        spell = next
        save()
        return true
    }

    func toggleMission(_ mission: Mission) {
        checkAndResetIfNewDay()
        // Ignora eventos repetidos de una fila que ya cambió o pertenece a ayer.
        guard let index = missions.firstIndex(of: mission) else { return }
        missions[index].isCompleted.toggle()
        totalXP = max(0, totalXP + (missions[index].isCompleted ? 10 : -10))
        save()
    }

    func checkAndResetIfNewDay() {
        let current = now()
        let localDay = SpellProgress.dayKey(current)
        if spellDay != localDay { spellDay = localDay }
        guard Calendar.current.compare(day, to: current, toGranularity: .day) == .orderedAscending else {
            return
        }
        day = current
        missions = defaultMissions()
        save()
    }

    private func defaultMissions() -> [Mission] {
        [
            Mission(title: "Beber un vaso de agua", category: .salud),
            Mission(title: "Dar un paseo corto", category: .salud),
            Mission(title: "Comer una fruta", category: .salud),
            Mission(title: "Lavarse la cara", category: .higiene),
            Mission(title: "Cepillarse los dientes", category: .higiene),
            Mission(title: "Lavarse las manos", category: .higiene),
            Mission(title: "Hacer la cama", category: .tareas),
            Mission(title: "Abrir la ventana un momento", category: .tareas),
            Mission(title: "Guardar una cosa en su sitio", category: .tareas),
            Mission(title: "Saludar a Mini al empezar el día", category: .tareas)
        ]
    }
    
    private func save() {
        let progress = Progress(missions: missions, totalXP: totalXP, day: day, spell: spell)
        if let data = try? JSONEncoder().encode(progress) {
            defaults.set(data, forKey: progressKey)
        }
    }
}

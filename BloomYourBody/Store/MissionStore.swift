import Foundation
import Combine

@MainActor
class MissionStore: ObservableObject {
    @Published private(set) var missions: [Mission] = []
    @Published private(set) var totalXP: Int = 0
    
    private struct Progress: Codable {
        let missions: [Mission]
        let totalXP: Int
        let day: Date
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
        guard Calendar.current.compare(day, to: current, toGranularity: .day) == .orderedAscending else {
            return
        }
        day = current
        missions = defaultMissions()
        save()
    }

    private func defaultMissions() -> [Mission] {
        [
            Mission(title: "Beber 2 litros de agua", category: .salud),
            Mission(title: "Caminar 30 minutos", category: .salud),
            Mission(title: "Comer una fruta", category: .salud),
            Mission(title: "Ducharse", category: .higiene),
            Mission(title: "Cepillarse los dientes (mañana y noche)", category: .higiene),
            Mission(title: "Lavarse las manos antes de comer", category: .higiene),
            Mission(title: "Hacer la cama", category: .tareas),
            Mission(title: "Ordenar el escritorio", category: .tareas),
            Mission(title: "Preparar la ropa para mañana", category: .tareas)
        ]
    }
    
    private func save() {
        let progress = Progress(missions: missions, totalXP: totalXP, day: day)
        if let data = try? JSONEncoder().encode(progress) {
            defaults.set(data, forKey: progressKey)
        }
    }
}

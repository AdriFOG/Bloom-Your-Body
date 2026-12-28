import Foundation
import Combine

@MainActor
class MissionStore: ObservableObject {
    @Published var missions: [Mission] = []
    @Published var totalXP: Int = 0
    
    private let missionsKey = "bloom_missions"
    private let xpKey = "bloom_total_xp"
    private let lastResetKey = "bloom_last_reset"
    
    var level: Int {
        (totalXP / 100) + 1
    }
    
    var xpInCurrentLevel: Int {
        totalXP % 100
    }
    
    init() {
        load()
        checkAndResetIfNewDay()
    }
    
    func toggleMission(_ mission: Mission) {
        guard let index = missions.firstIndex(where: { $0.id == mission.id }) else { return }
        
        let wasCompleted = missions[index].isCompleted
        missions[index].isCompleted.toggle()
        
        if missions[index].isCompleted && !wasCompleted {
            totalXP += 10
        } else if !missions[index].isCompleted && wasCompleted {
            totalXP = max(0, totalXP - 10)
        }
        
        save()
    }
    
    private func checkAndResetIfNewDay() {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        if let lastResetData = UserDefaults.standard.object(forKey: lastResetKey) as? Date {
            let lastReset = calendar.startOfDay(for: lastResetData)
            if lastReset < today {
                resetMissions()
            }
        } else {
            // Primera vez
            resetMissions()
        }
    }
    
    private func resetMissions() {
        missions = defaultMissions()
        UserDefaults.standard.set(Date(), forKey: lastResetKey)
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
        if let encoded = try? JSONEncoder().encode(missions) {
            UserDefaults.standard.set(encoded, forKey: missionsKey)
        }
        UserDefaults.standard.set(totalXP, forKey: xpKey)
    }
    
    private func load() {
        if let data = UserDefaults.standard.data(forKey: missionsKey),
           let decoded = try? JSONDecoder().decode([Mission].self, from: data) {
            missions = decoded
        } else {
            missions = defaultMissions()
        }
        
        totalXP = UserDefaults.standard.integer(forKey: xpKey)
    }
}

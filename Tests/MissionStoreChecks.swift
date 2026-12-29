import Foundation

@main
struct MissionStoreChecks {
    @MainActor
    static func main() throws {
        let suite = CommandLine.arguments[1]
        let defaults = UserDefaults(suiteName: suite)!
        let calendar = Calendar.current
        var time = calendar.date(from: DateComponents(year: 2026, month: 12, day: 31, hour: 23, minute: 59))!
        let tomorrow = calendar.date(byAdding: .minute, value: 1, to: time)!

        if CommandLine.arguments[2] == "write" {
            let store = MissionStore(defaults: defaults) { time }
            store.skipOnboarding()
            precondition(store.catalog.count == 20)
            precondition(store.activeHabits.count == 6)
            store.applyAssignedHabits([
                "salud.agua", "higiene.bucal", "autoestima.micrologros",
                "salud.sueno", "higiene.piel", "psicologia.emocion"
            ])
            precondition(store.totalXP == 0)
            precondition(store.level == 1)
            store.completeHabit("salud.agua", minimum: false)
            store.completeHabit("salud.agua", minimum: false)
            precondition(store.totalXP == 10)
            store.uncompleteHabit("salud.agua")
            store.uncompleteHabit("salud.agua")
            precondition(store.totalXP == 0)
            store.completeHabit("salud.agua", minimum: true)
            store.completeHabit("higiene.bucal", minimum: false)
            store.completeHabit("autoestima.micrologros", minimum: false)
            store.toggleMission(store.missions[0])
            precondition(store.totalXP == 40)
            precondition(defaults.synchronize())
            print("PASS: unique XP, minimum version and six starter habits")
            return
        }

        defer { defaults.removePersistentDomain(forName: suite) }
        let store = MissionStore(defaults: defaults) { time }
        precondition(store.totalXP == 40 && store.level == 1)
        precondition(store.isHabitCompletedNow("salud.agua"))
        print("PASS: restore in another process")

        time = tomorrow
        store.checkAndResetIfNewDay()
        precondition(!store.isHabitCompletedNow("salud.agua"))
        store.completeHabit("salud.agua", minimum: false)
        precondition(store.totalXP == 50 && store.level == 1)
        let reopened = MissionStore(defaults: defaults) { time }
        precondition(reopened.totalXP == 50)
        time = calendar.date(byAdding: .day, value: 3, to: time)!
        reopened.checkAndResetIfNewDay()
        precondition(reopened.totalXP == 50 && reopened.level == 1)
        print("PASS: midnight and skipped days keep the level")

        defaults.removePersistentDomain(forName: suite)
        let legacyMissions = [
            Mission(title: "Beber un vaso de agua", category: .salud, isCompleted: true),
            Mission(title: "Dar un paseo corto", category: .salud, isCompleted: false),
            Mission(title: "Comer una fruta", category: .salud, isCompleted: false),
            Mission(title: "Lavarse la cara", category: .higiene, isCompleted: false),
            Mission(title: "Cepillarse los dientes", category: .higiene, isCompleted: true),
            Mission(title: "Lavarse las manos", category: .higiene, isCompleted: false),
            Mission(title: "Hacer la cama", category: .tareas, isCompleted: false),
            Mission(title: "Abrir la ventana un momento", category: .tareas, isCompleted: false),
            Mission(title: "Guardar una cosa en su sitio", category: .tareas, isCompleted: false),
            Mission(title: "Saludar a Mini al empezar el día", category: .tareas, isCompleted: true)
        ]
        struct LegacyProgress: Codable {
            let missions: [Mission]
            let totalXP: Int
            let day: Date
        }
        defaults.set(try JSONEncoder().encode(LegacyProgress(missions: legacyMissions, totalXP: 190, day: time)), forKey: "bloom_progress_v1")
        let migrated = MissionStore(defaults: defaults) { time }
        precondition(migrated.totalXP == 190 && migrated.level == 2)
        precondition(migrated.onboardingCompleted)
        precondition(migrated.isHabitCompletedNow("salud.agua"))
        migrated.completeHabit("salud.agua", minimum: false)
        precondition(migrated.totalXP == 190)
        migrated.toggleMission(migrated.missions[0])
        precondition(migrated.totalXP == 180)
        print("PASS: legacy XP is preserved and mapped habits never pay twice")
    }
}

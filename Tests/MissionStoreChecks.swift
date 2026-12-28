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
            precondition(store.missions.count == 10 && store.totalXP == 0)
            precondition(store.level == 1)
            let first = store.missions[0]
            store.toggleMission(first)
            store.toggleMission(first)
            precondition(store.totalXP == 10 && store.missions[0].isCompleted)
            let done = store.missions[0]
            store.toggleMission(done)
            store.toggleMission(done)
            precondition(store.totalXP == 0 && !store.missions[0].isCompleted)
            for mission in store.missions { store.toggleMission(mission) }
            precondition(store.totalXP == 100 && store.level == 2)
            precondition(defaults.synchronize())
            print("PASS: repeated events and XP")
            return
        }

        defer { defaults.removePersistentDomain(forName: suite) }
        let store = MissionStore(defaults: defaults) { time }
        let yesterday = store.missions
        precondition(yesterday.count == 10 && yesterday.allSatisfy { $0.isCompleted })
        precondition(store.totalXP == 100 && store.level == 2)
        print("PASS: restore in another process")

        time = tomorrow
        store.checkAndResetIfNewDay()
        precondition(store.missions.count == 10 && !store.missions.contains { $0.isCompleted })
        store.toggleMission(yesterday[0])
        precondition(store.totalXP == 100 && store.level == 2)
        store.toggleMission(store.missions[0])
        store.checkAndResetIfNewDay()
        precondition(store.totalXP == 110 && store.level == 2 && store.xpInCurrentLevel == 10)
        let reopened = MissionStore(defaults: defaults) { time }
        precondition(reopened.missions == store.missions && reopened.totalXP == 110)
        time = calendar.date(byAdding: .day, value: 3, to: time)!
        reopened.toggleMission(reopened.missions[0])
        precondition(reopened.totalXP == 110 && reopened.level == 2 && !reopened.missions.contains { $0.isCompleted })
        print("PASS: midnight, stale taps, skipped days keep the level")

        defaults.removePersistentDomain(forName: suite)
        defaults.set(try JSONEncoder().encode(yesterday), forKey: "bloom_missions")
        defaults.set(190, forKey: "bloom_total_xp")
        defaults.set(time, forKey: "bloom_last_reset")
        let migrated = MissionStore(defaults: defaults) { time }
        precondition(migrated.missions == yesterday && migrated.totalXP == 190 && migrated.level == 2)
        time = calendar.date(byAdding: .day, value: 1, to: time)!
        let next = MissionStore(defaults: defaults) { time }
        precondition(next.totalXP == 190 && next.level == 2 && !next.missions.contains { $0.isCompleted })
        print("PASS: legacy progress and cold launch on a new day")
    }
}

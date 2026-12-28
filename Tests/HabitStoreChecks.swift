import Foundation

final class TestClock {
    var time: Date
    init(_ time: Date) { self.time = time }
}

@main
struct HabitStoreChecks {
    @MainActor
    static func main() {
        let suite = "com.adri.BloomYourBody.habits.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }

        let calendar = Calendar.current
        let clock = TestClock(calendar.date(from: DateComponents(year: 2026, month: 6, day: 10, hour: 9))!)
        let store = MissionStore(defaults: defaults, now: { clock.time }, calendar: calendar)

        precondition(HabitCatalog.chains.count == 20)
        precondition(Set(HabitCatalog.chains.map(\.id)).count == 20)
        precondition(HabitCatalog.chains.allSatisfy { $0.steps.count == 3 })
        precondition(Set(HabitCatalog.chains.map(\.pillar)).count == 5)
        precondition(GardenFlower.all.count == 20)
        precondition(Set(GardenFlower.all.map(\.shape)).count == 20)
        precondition(store.activeHabits.count == 6)
        precondition(!store.onboardingCompleted)
        store.skipOnboarding()
        precondition(store.onboardingCompleted)
        precondition(store.activeHabits.count == 6)
        store.applyAssignedHabits([
            "salud.agua", "higiene.bucal", "autoestima.micrologros",
            "economia.ahorro", "economia.organizacion", "psicologia.respiracion"
        ])
        print("PASS: catalog of 20 chains, five pillars and six starter habits")

        store.completeHabit("salud.agua", minimum: false)
        precondition(store.totalXP == 10)
        store.completeHabit("salud.agua", minimum: false)
        precondition(store.totalXP == 10)
        print("PASS: a habit pays XP only once per period")

        precondition(store.setActive("economia.ahorro", active: true))
        precondition(store.eventHabits().contains { $0.id == "economia.ahorro" })
        precondition(!store.weeklyHabits().contains { $0.id == "economia.ahorro" })
        store.completeHabit("economia.ahorro", minimum: false)
        precondition(store.totalXP == 20)
        clock.time = calendar.date(byAdding: .day, value: 1, to: clock.time)!
        store.checkAndResetIfNewDay()
        precondition(!store.isHabitCompletedNow("economia.ahorro"))
        precondition(store.cadenceStatus(for: HabitCatalog.chain(id: "economia.ahorro")!) == "Cuando ocurra")
        print("PASS: event habits stay on demand and never become daily debt")

        precondition(store.setActive("economia.organizacion", active: true))
        let weekly = HabitCatalog.chain(id: "economia.organizacion")!
        precondition(store.currentStep(for: weekly).cadence == .semanal)
        store.completeHabit("economia.organizacion", minimum: false)
        let xpAfterWeekly = store.totalXP
        clock.time = calendar.date(byAdding: .day, value: 1, to: clock.time)!
        store.checkAndResetIfNewDay()
        precondition(store.isHabitCompletedNow("economia.organizacion"))
        store.completeHabit("economia.organizacion", minimum: false)
        precondition(store.totalXP == xpAfterWeekly)
        precondition(store.cadenceStatus(for: weekly) == "Hecho esta semana")
        print("PASS: weekly habits use a weekly window, not a missed daily task")

        for offset in 0..<5 {
            clock.time = calendar.date(byAdding: .day, value: offset == 0 ? 0 : 1, to: clock.time)!
            store.checkAndResetIfNewDay()
            if !store.isHabitCompletedNow("higiene.bucal") {
                store.completeHabit("higiene.bucal", minimum: true)
            }
        }
        precondition(store.accumulatedCount(for: "higiene.bucal", stage: .facil) >= 5)
        precondition(store.invitation(for: "higiene.bucal") != nil)
        store.postponeEvolution("higiene.bucal")
        precondition(store.progress(for: "higiene.bucal")?.currentStage == .facil)
        precondition(store.invitation(for: "higiene.bucal") == nil)
        for _ in 0..<5 {
            clock.time = calendar.date(byAdding: .day, value: 1, to: clock.time)!
            store.checkAndResetIfNewDay()
            store.completeHabit("higiene.bucal", minimum: true)
        }
        precondition(store.invitation(for: "higiene.bucal") != nil)
        store.acceptEvolution("higiene.bucal")
        precondition(store.progress(for: "higiene.bucal")?.pendingStage == .moderado)
        clock.time = calendar.date(byAdding: .day, value: 1, to: clock.time)!
        store.checkAndResetIfNewDay()
        precondition(store.progress(for: "higiene.bucal")?.currentStage == .moderado)
        store.returnToStage("higiene.bucal", stage: .facil)
        precondition(store.progress(for: "higiene.bucal")?.currentStage == .facil)
        precondition(store.progress(for: "higiene.bucal")?.highestStage == .moderado)
        print("PASS: evolution is invited, postponed, applied next day and reversible")

        let levelBeforeSkip = store.level
        let xpBeforeSkip = store.totalXP
        clock.time = calendar.date(byAdding: .day, value: 4, to: clock.time)!
        store.checkAndResetIfNewDay()
        precondition(store.totalXP == xpBeforeSkip && store.level == levelBeforeSkip)
        print("PASS: missing days never drops XP or level")

        print("PASS: skipped days keep progress")

        _ = store.setActive("higiene.bucal", active: false)
        precondition(store.progress(for: "higiene.bucal")?.isActive == false)
        precondition(store.totalXP == xpBeforeSkip)
        _ = store.setActive("higiene.bucal", active: true)
        print("PASS: pausing a chain keeps XP")

        // Master salud.agua by walking stages with accumulated completions.
        master(store: store, chainID: "salud.agua", calendar: calendar, clock: clock)
        precondition(store.masteredFlowers.contains { $0.chainID == "salud.agua" })
        precondition(store.cosmeticRewards.contains(GardenFlower.rewardID(for: "salud.agua")))
        print("PASS: a conquered habit plants its distinct garden flower")

        let xpBeforeTalk = store.totalXP
        let flowersBeforeTalk = store.cosmeticRewards
        store.applyAssignedHabits(HabitAssigner.assign(.skip))
        precondition(store.totalXP == xpBeforeTalk)
        precondition(store.cosmeticRewards == flowersBeforeTalk)
        precondition(store.activeHabits.count == 6)
        precondition(store.setActive("salud.sueno", active: true) || store.activeHabits.contains { $0.chainID == "salud.sueno" })
        var activated = store.activeHabits.count
        for chain in HabitCatalog.chains where activated < HabitCatalog.maxActive {
            if store.setActive(chain.id, active: true) {
                activated = store.activeHabits.count
            }
        }
        precondition(store.activeHabits.count == 8)
        precondition(!store.setActive(HabitCatalog.chains.first { chain in
            !store.activeHabits.contains { $0.chainID == chain.id }
        }!.id, active: true))
        print("PASS: reopening Mini talk keeps XP and flowers, and the active cap is 8")
    }

    @MainActor
    private static func master(store: MissionStore, chainID: String, calendar: Calendar, clock: TestClock) {
        func completeNeeded(_ count: Int) {
            var done = 0
            while done < count {
                store.checkAndResetIfNewDay()
                if !store.isHabitCompletedNow(chainID) {
                    store.completeHabit(chainID, minimum: true)
                    done += 1
                }
                clock.time = calendar.date(byAdding: .day, value: 1, to: clock.time)!
            }
        }

        if store.progress(for: chainID)?.currentStage == .facil {
            completeNeeded(5)
            store.acceptEvolution(chainID)
            clock.time = calendar.date(byAdding: .day, value: 1, to: clock.time)!
            store.checkAndResetIfNewDay()
        }
        if store.progress(for: chainID)?.currentStage == .moderado {
            completeNeeded(10)
            store.acceptEvolution(chainID)
            clock.time = calendar.date(byAdding: .day, value: 1, to: clock.time)!
            store.checkAndResetIfNewDay()
        }
        store.checkAndResetIfNewDay()
        if !store.isHabitCompletedNow(chainID) {
            store.completeHabit(chainID, minimum: false)
        }
    }
}

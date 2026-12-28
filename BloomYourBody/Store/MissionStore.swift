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
    @Published private(set) var habits: [HabitProgress] = []
    @Published private(set) var completions: [HabitCompletion] = []
    @Published private(set) var cosmeticRewards: [String] = []
    @Published private(set) var onboardingCompleted = false
    @Published private(set) var welcomeBackMessage: String?
    @Published private(set) var spell = SpellProgress()
    @Published private(set) var spellDay = 0

    private struct LegacyProgress: Codable {
        let missions: [Mission]
        let totalXP: Int
        let day: Date
        let spell: SpellProgress?
    }

    private let defaults: UserDefaults
    private let now: () -> Date
    private let calendar: Calendar
    private let progressKey = "bloom_progress_v1"
    private let habitsKey = "bloom_habits_v1"
    private var day: Date
    private var state: HabitState
    private var ledgerKeys: Set<String> = []

    var level: Int { (totalXP / 100) + 1 }
    var xpInCurrentLevel: Int { totalXP % 100 }
    var catalog: [HabitChain] { HabitCatalog.chains }
    var activeHabits: [HabitProgress] { habits.filter(\.isActive) }
    var masteredFlowers: [GardenFlower] {
        cosmeticRewards.compactMap { reward in
            GardenFlower.all.first { $0.id == reward }
        }
    }

    init(defaults: UserDefaults = .standard, now: @escaping () -> Date = Date.init, calendar: Calendar = .current) {
        self.defaults = defaults
        self.now = now
        self.calendar = calendar
        day = now()
        state = HabitState(
            schemaVersion: 1,
            totalXP: 0,
            habits: HabitCatalog.defaultProgress(),
            completions: [],
            cosmeticRewards: [],
            ledger: [],
            onboardingCompleted: false,
            lastInvitationDay: nil,
            lastSeenDay: nil,
            migratedFromV1: false,
            leftoverTareaDays: []
        )
        loadOrMigrate()
        publish()
        checkAndResetIfNewDay()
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
            state.totalXP = totalXP
        }
        spell = next
        saveHabits()
        saveLegacySnapshot()
        publish()
        return true
    }

    func addXP(_ amount: Int) {
        guard amount > 0 else { return }
        totalXP += amount
        state.totalXP = totalXP
        saveHabits()
        saveLegacySnapshot()
    }

    func toggleMission(_ mission: Mission) {
        checkAndResetIfNewDay()
        guard let index = missions.firstIndex(of: mission) else { return }
        let today = HabitCalendar.dayString(now(), calendar: calendar)
        let key = leftoverKey(for: today)

        if missions[index].isCompleted {
            missions[index].isCompleted = false
            if ledgerKeys.contains(key) {
                let awarded = state.ledger.first { $0.key == key }?.xp ?? 10
                removeLedger(key)
                totalXP = max(0, totalXP - awarded)
            }
        } else {
            missions[index].isCompleted = true
            if grantXP(key: key, amount: 10, day: today) {
                // Unique daily XP for the leftover Tareas greeting.
            }
        }
        state.totalXP = totalXP
        state.leftoverTareaDays = missions[index].isCompleted ? [today] : []
        saveHabits()
        saveLegacySnapshot()
        publish()
    }

    func checkAndResetIfNewDay() {
        let current = now()
        let localDay = SpellProgress.dayKey(current)
        if spellDay != localDay { spellDay = localDay }
        applyPendingStages(on: current)
        let today = HabitCalendar.dayString(current, calendar: calendar)
        if let lastSeen = state.lastSeenDay, lastSeen != today {
            if daysBetween(lastSeen, today) >= 2 {
                welcomeBackMessage = "Mini: Qué gusto verte de nuevo. Tu camino sigue aquí."
            }
        }
        state.lastSeenDay = today

        if Calendar.current.compare(day, to: current, toGranularity: .day) == .orderedAscending
            || calendar.compare(day, to: current, toGranularity: .day) == .orderedAscending {
            day = current
            missions = leftoverMissions(completed: state.leftoverTareaDays.contains(today))
        } else {
            missions = leftoverMissions(completed: isLeftoverCompleteToday())
        }
        saveHabits()
        saveLegacySnapshot()
        publish()
    }

    func completeOnboarding(selectedIDs: [String]) {
        applyAssignedHabits(selectedIDs)
        onboardingCompleted = true
        state.onboardingCompleted = true
        saveHabits()
        publish()
    }

    func skipOnboarding() {
        completeOnboarding(selectedIDs: HabitAssigner.assign(.skip))
    }

    func applyAssignedHabits(_ selectedIDs: [String]) {
        let unique = selectedIDs.filter { HabitCatalog.chain(id: $0) != nil }
        var chosen: [String] = []
        for id in unique where !chosen.contains(id) {
            chosen.append(id)
        }
        if chosen.isEmpty {
            chosen = HabitAssigner.assign(.skip)
        }
        chosen = Array(chosen.prefix(HabitCatalog.maxActive))
        for index in habits.indices {
            habits[index].isActive = chosen.contains(habits[index].chainID)
        }
        state.habits = habits
        saveHabits()
        publish()
    }

    func setActive(_ chainID: String, active: Bool) -> Bool {
        guard let index = habits.firstIndex(where: { $0.chainID == chainID }) else { return false }
        if active {
            if habits[index].isActive { return true }
            guard activeHabits.count < HabitCatalog.maxActive else { return false }
            habits[index].isActive = true
        } else {
            habits[index].isActive = false
        }
        state.habits = habits
        saveHabits()
        publish()
        return true
    }

    func swapActive(pause chainToPause: String, activate chainToActivate: String) -> Bool {
        guard chainToPause != chainToActivate else { return false }
        guard habits.contains(where: { $0.chainID == chainToPause && $0.isActive }) else { return false }
        guard habits.contains(where: { $0.chainID == chainToActivate && !$0.isActive }) else { return false }
        _ = setActive(chainToPause, active: false)
        return setActive(chainToActivate, active: true)
    }

    func updateCue(_ chainID: String, cue: String) {
        guard let index = habits.firstIndex(where: { $0.chainID == chainID }) else { return }
        habits[index].customCue = cue
        state.habits = habits
        saveHabits()
        publish()
    }

    func updatePreferredWeekday(_ chainID: String, weekday: Int) {
        guard let index = habits.firstIndex(where: { $0.chainID == chainID }) else { return }
        habits[index].preferredWeekday = weekday
        state.habits = habits
        saveHabits()
        publish()
    }

    func completeHabit(_ chainID: String, minimum: Bool) {
        checkAndResetIfNewDay()
        guard let progress = progress(for: chainID), progress.isActive,
              let chain = HabitCatalog.chain(id: chainID) else { return }
        let step = chain.step(for: progress.currentStage)
        let today = HabitCalendar.dayString(now(), calendar: calendar)
        let period = HabitCalendar.periodKey(for: step.cadence, on: now(), calendar: calendar)
        let key = ledgerKey(chainID: chainID, period: period)
        guard !isCompleted(chainID: chainID, period: period) else { return }

        let awarded = grantXP(key: key, amount: 10, day: today)
        let completion = HabitCompletion(
            chainID: chainID,
            periodKey: period,
            day: today,
            stage: progress.currentStage,
            usedMinimumVersion: minimum,
            xp: awarded ? 10 : 0
        )
        completions.append(completion)
        state.completions = completions
        if progress.currentStage == .avanzado {
            plantFlower(for: chainID)
        }
        state.totalXP = totalXP
        saveHabits()
        saveLegacySnapshot()
        publish()
    }

    func uncompleteHabit(_ chainID: String) {
        checkAndResetIfNewDay()
        guard let progress = progress(for: chainID),
              let chain = HabitCatalog.chain(id: chainID) else { return }
        let step = chain.step(for: progress.currentStage)
        let period = HabitCalendar.periodKey(for: step.cadence, on: now(), calendar: calendar)
        guard let index = completions.firstIndex(where: { $0.chainID == chainID && $0.periodKey == period }) else { return }
        let completion = completions.remove(at: index)
        let key = ledgerKey(chainID: chainID, period: period)
        if ledgerKeys.contains(key) {
            let awarded = state.ledger.first { $0.key == key }?.xp ?? completion.xp
            removeLedger(key)
            totalXP = max(0, totalXP - awarded)
        }
        state.completions = completions
        state.totalXP = totalXP
        saveHabits()
        saveLegacySnapshot()
        publish()
    }

    func acceptEvolution(_ chainID: String) {
        guard invitation(for: chainID) != nil,
              let index = habits.firstIndex(where: { $0.chainID == chainID }),
              let next = habits[index].currentStage.next else { return }
        let today = HabitCalendar.dayString(now(), calendar: calendar)
        habits[index].pendingStage = next
        habits[index].pendingFromDay = today
        habits[index].deferredAtCount = nil
        state.habits = habits
        state.lastInvitationDay = today
        saveHabits()
        publish()
    }

    func postponeEvolution(_ chainID: String) {
        guard let index = habits.firstIndex(where: { $0.chainID == chainID }) else { return }
        habits[index].deferredAtCount = accumulatedCount(for: chainID, stage: habits[index].currentStage)
        state.habits = habits
        state.lastInvitationDay = HabitCalendar.dayString(now(), calendar: calendar)
        saveHabits()
        publish()
    }

    func returnToStage(_ chainID: String, stage: HabitStage) {
        guard let index = habits.firstIndex(where: { $0.chainID == chainID }) else { return }
        guard stage <= habits[index].highestStage else { return }
        habits[index].currentStage = stage
        habits[index].pendingStage = nil
        habits[index].pendingFromDay = nil
        state.habits = habits
        saveHabits()
        publish()
    }

    func progress(for chainID: String) -> HabitProgress? {
        habits.first { $0.chainID == chainID }
    }

    func cue(for chain: HabitChain) -> String {
        progress(for: chain.id)?.customCue ?? chain.defaultCue
    }

    func currentStep(for chain: HabitChain) -> HabitStep {
        let stage = progress(for: chain.id)?.currentStage ?? .facil
        return chain.step(for: stage)
    }

    func isHabitCompletedNow(_ chainID: String) -> Bool {
        guard let chain = HabitCatalog.chain(id: chainID) else { return false }
        let step = currentStep(for: chain)
        let period = HabitCalendar.periodKey(for: step.cadence, on: now(), calendar: calendar)
        return isCompleted(chainID: chainID, period: period)
    }

    func accumulatedCount(for chainID: String, stage: HabitStage) -> Int {
        Set(completions.filter { $0.chainID == chainID && $0.stage == stage }.map(\.periodKey)).count
    }

    func requiredCompletions(for chainID: String) -> Int? {
        guard let progress = progress(for: chainID), let chain = HabitCatalog.chain(id: chainID) else { return nil }
        let cadence = chain.step(for: progress.currentStage).cadence
        switch progress.currentStage {
        case .facil: return cadence.usesGentleThreshold ? 3 : 5
        case .moderado: return cadence.usesGentleThreshold ? 3 : 10
        case .avanzado: return nil
        }
    }

    func invitation(for chainID: String) -> String? {
        guard let progress = progress(for: chainID), progress.isActive,
              progress.pendingStage == nil,
              let needed = requiredCompletions(for: chainID) else { return nil }
        let count = accumulatedCount(for: chainID, stage: progress.currentStage)
        if let deferred = progress.deferredAtCount {
            let extra = (HabitCatalog.chain(id: chainID).map { $0.step(for: progress.currentStage).cadence.usesGentleThreshold } ?? false) ? 3 : 5
            guard count >= deferred + extra else { return nil }
        } else {
            guard count >= needed else { return nil }
        }
        let today = HabitCalendar.dayString(now(), calendar: calendar)
        if let last = state.lastInvitationDay, last == today, progress.deferredAtCount == nil {
            // Still allow showing the invitation card for this habit if it was already offered today.
        }
        return "Mini: ¿Listo para evolucionar este hábito? Ya lo hiciste varios días. Podemos probar el siguiente paso cuando quieras."
    }

    func visibleHabits(moment: HabitMoment) -> [HabitChain] {
        visibleActiveChains().filter { currentStep(for: $0).moment == moment && currentStep(for: $0).cadence == .diaria }
    }

    func weeklyHabits() -> [HabitChain] {
        visibleActiveChains().filter { currentStep(for: $0).cadence == .semanal }
    }

    func monthlyHabits() -> [HabitChain] {
        visibleActiveChains().filter { currentStep(for: $0).cadence == .mensual }
    }

    func eventHabits() -> [HabitChain] {
        visibleActiveChains().filter { currentStep(for: $0).cadence == .acontecimiento }
    }

    func isVisibleToday(_ chain: HabitChain) -> Bool {
        guard let progress = progress(for: chain.id), progress.isActive else { return false }
        let step = chain.step(for: progress.currentStage)
        switch step.cadence {
        case .diaria, .acontecimiento:
            return true
        case .semanal, .mensual:
            return true
        }
    }

    func cadenceStatus(for chain: HabitChain) -> String {
        let step = currentStep(for: chain)
        if isHabitCompletedNow(chain.id) {
            switch step.cadence {
            case .diaria: return "Hecho hoy"
            case .semanal: return "Hecho esta semana"
            case .mensual: return "Hecho este mes"
            case .acontecimiento: return "Registrado hoy"
            }
        }
        switch step.cadence {
        case .diaria: return "Hoy"
        case .semanal: return "Ventana de esta semana"
        case .mensual: return "Revisión de este mes"
        case .acontecimiento: return "Cuando ocurra"
        }
    }

    func durationLabel(for step: HabitStep) -> String {
        if step.estimatedSeconds < 60 { return "\(step.estimatedSeconds) s" }
        let minutes = max(1, Int((Double(step.estimatedSeconds) / 60.0).rounded()))
        return "\(minutes) min"
    }

    private func visibleActiveChains() -> [HabitChain] {
        catalog.filter { isVisibleToday($0) }
    }

    private func loadOrMigrate() {
        let decoder = JSONDecoder()
        if let data = defaults.data(forKey: habitsKey),
           let saved = try? decoder.decode(HabitState.self, from: data) {
            state = saved
            reconcileCatalog()
            day = now()
            missions = leftoverMissions(completed: isLeftoverCompleteToday())
            loadSpellFromLegacySnapshot()
            return
        }

        var xp = 0
        var legacyMissions: [Mission] = []
        var legacyDay = now()
        var migrated = false

        if let data = defaults.data(forKey: progressKey),
           let progress = try? decoder.decode(LegacyProgress.self, from: data) {
            xp = progress.totalXP
            legacyMissions = progress.missions
            legacyDay = progress.day
            spell = progress.spell ?? SpellProgress()
            migrated = true
        } else {
            xp = defaults.integer(forKey: "bloom_total_xp")
            if let data = defaults.data(forKey: "bloom_missions"),
               let saved = try? decoder.decode([Mission].self, from: data) {
                legacyMissions = saved
                legacyDay = defaults.object(forKey: "bloom_last_reset") as? Date ?? legacyDay
                migrated = true
            }
        }

        state.totalXP = xp
        state.habits = HabitCatalog.defaultProgress()
        state.migratedFromV1 = migrated
        state.onboardingCompleted = migrated
        day = legacyDay

        if migrated {
            applyLegacyMapping(legacyMissions, legacyDay: legacyDay)
        }

        missions = leftoverMissions(completed: leftoverCompleted(in: legacyMissions, on: legacyDay))
        if leftoverCompleted(in: legacyMissions, on: legacyDay),
           calendar.isDate(legacyDay, inSameDayAs: now()) {
            let today = HabitCalendar.dayString(now(), calendar: calendar)
            let key = leftoverKey(for: today)
            if !state.ledger.contains(where: { $0.key == key }) {
                state.ledger.append(XPLedgerEntry(key: key, xp: 10, day: today))
            }
            state.leftoverTareaDays = [today]
        }

        saveHabits()
        saveLegacySnapshot()
    }

    private func applyLegacyMapping(_ legacyMissions: [Mission], legacyDay: Date) {
        let sameDay = calendar.isDate(legacyDay, inSameDayAs: now())
        var mappedActive: [String] = []
        for mission in legacyMissions {
            guard let chain = HabitCatalog.chain(forLegacyTitle: mission.title) else { continue }
            if !mappedActive.contains(chain.id) {
                mappedActive.append(chain.id)
            }
            if sameDay && mission.isCompleted {
                markMigratedCompletion(chainID: chain.id)
            }
        }

        if !mappedActive.isEmpty {
            let selected = Array(mappedActive.prefix(HabitCatalog.maxActive))
            for index in state.habits.indices {
                state.habits[index].isActive = selected.contains(state.habits[index].chainID)
            }
        }
    }

    private func markMigratedCompletion(chainID: String) {
        guard let chain = HabitCatalog.chain(id: chainID) else { return }
        let step = chain.step(for: .facil)
        let today = HabitCalendar.dayString(now(), calendar: calendar)
        let period = HabitCalendar.periodKey(for: step.cadence, on: now(), calendar: calendar)
        let key = ledgerKey(chainID: chainID, period: period)
        guard !state.completions.contains(where: { $0.chainID == chainID && $0.periodKey == period }) else { return }
        state.completions.append(
            HabitCompletion(
                chainID: chainID,
                periodKey: period,
                day: today,
                stage: .facil,
                usedMinimumVersion: false,
                xp: 0
            )
        )
        if !state.ledger.contains(where: { $0.key == key }) {
            state.ledger.append(XPLedgerEntry(key: key, xp: 0, day: today))
        }
    }

    private func leftoverCompleted(in missions: [Mission], on day: Date) -> Bool {
        calendar.isDate(day, inSameDayAs: now())
            && missions.contains { $0.title == HabitCatalog.leftoverTareaTitle && $0.isCompleted }
    }

    private func reconcileCatalog() {
        let existing = Set(state.habits.map(\.chainID))
        for chain in HabitCatalog.chains where !existing.contains(chain.id) {
            state.habits.append(
                HabitProgress(
                    chainID: chain.id,
                    currentStage: .facil,
                    highestStage: .facil,
                    customCue: nil,
                    isActive: false,
                    preferredWeekday: 2,
                    deferredAtCount: nil,
                    pendingStage: nil,
                    pendingFromDay: nil
                )
            )
        }
    }

    private func applyPendingStages(on date: Date) {
        let today = HabitCalendar.dayString(date, calendar: calendar)
        for index in state.habits.indices {
            guard let pending = state.habits[index].pendingStage,
                  let from = state.habits[index].pendingFromDay,
                  from < today else { continue }
            state.habits[index].currentStage = pending
            if pending > state.habits[index].highestStage {
                state.habits[index].highestStage = pending
            }
            state.habits[index].pendingStage = nil
            state.habits[index].pendingFromDay = nil
        }
        habits = state.habits
    }

    private func plantFlower(for chainID: String) {
        let reward = GardenFlower.rewardID(for: chainID)
        guard !state.cosmeticRewards.contains(reward) else { return }
        state.cosmeticRewards.append(reward)
        cosmeticRewards = state.cosmeticRewards
    }

    private func grantXP(key: String, amount: Int, day: String) -> Bool {
        if ledgerKeys.contains(key) || state.ledger.contains(where: { $0.key == key }) {
            return false
        }
        state.ledger.append(XPLedgerEntry(key: key, xp: amount, day: day))
        ledgerKeys.insert(key)
        if amount > 0 {
            totalXP += amount
        }
        return amount > 0
    }

    private func removeLedger(_ key: String) {
        state.ledger.removeAll { $0.key == key }
        ledgerKeys.remove(key)
    }

    private func isCompleted(chainID: String, period: String) -> Bool {
        completions.contains { $0.chainID == chainID && $0.periodKey == period }
    }

    private func ledgerKey(chainID: String, period: String) -> String {
        "habit:\(chainID)|\(period)"
    }

    private func leftoverKey(for day: String) -> String {
        "\(HabitCatalog.leftoverTareaKeyPrefix)|\(day)"
    }

    private func leftoverMissions(completed: Bool) -> [Mission] {
        [Mission(id: leftoverMissionID, title: HabitCatalog.leftoverTareaTitle, category: .tareas, isCompleted: completed)]
    }

    private var leftoverMissionID: UUID {
        UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEE1") ?? UUID()
    }

    private func isLeftoverCompleteToday() -> Bool {
        let today = HabitCalendar.dayString(now(), calendar: calendar)
        return state.leftoverTareaDays.contains(today) || ledgerKeys.contains(leftoverKey(for: today))
    }

    private func daysBetween(_ start: String, _ end: String) -> Int {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.dateFormat = "yyyy-MM-dd"
        guard let from = formatter.date(from: start), let to = formatter.date(from: end) else { return 0 }
        return calendar.dateComponents([.day], from: from, to: to).day ?? 0
    }

    private func publish() {
        totalXP = state.totalXP
        habits = state.habits
        completions = state.completions
        cosmeticRewards = state.cosmeticRewards
        onboardingCompleted = state.onboardingCompleted
        ledgerKeys = Set(state.ledger.map(\.key))
        missions = leftoverMissions(completed: isLeftoverCompleteToday())
    }

    private func saveHabits() {
        if let data = try? JSONEncoder().encode(state) {
            defaults.set(data, forKey: habitsKey)
        }
    }

    private func loadSpellFromLegacySnapshot() {
        let decoder = JSONDecoder()
        if let data = defaults.data(forKey: progressKey),
           let progress = try? decoder.decode(LegacyProgress.self, from: data) {
            spell = progress.spell ?? SpellProgress()
        }
    }

    private func saveLegacySnapshot() {
        let progress = LegacyProgress(missions: missions, totalXP: totalXP, day: day, spell: spell)
        if let data = try? JSONEncoder().encode(progress) {
            defaults.set(data, forKey: progressKey)
        }
    }
}

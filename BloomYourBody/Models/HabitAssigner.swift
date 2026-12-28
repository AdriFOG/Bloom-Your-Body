import Foundation

struct MiniTalkAnswers: Equatable {
    var areas: [String]
    var momento: String
    var energia: String
    var anclas: [String]
    var situaciones: [String]
    var ritmo: String

    static let skip = MiniTalkAnswers(
        areas: ["todo"],
        momento: "variable",
        energia: "normal",
        anclas: ["ninguna"],
        situaciones: ["ninguna"],
        ritmo: "mini"
    )
}

enum HabitAssigner {
    static let starterCount = 6
    static let maxChanges = 2
    static let alternativeCount = 3

    private static let areaOrder = HabitPillar.allCases.map(\.rawValue)

    private static let anchorBonus: [String: [String: Int]] = [
        "levantar": ["higiene.habitacion": 3, "salud.agua": 1],
        "comer": ["salud.agua": 3, "salud.alimentos": 2, "higiene.manos": 2],
        "noche": ["higiene.bucal": 3, "salud.sueno": 2, "higiene.piel": 2],
        "sentado": ["salud.movimiento": 3, "psicologia.atencion": 2],
        "cerrar": ["autoestima.micrologros": 3, "psicologia.emocion": 2, "economia.gastos": 2],
        "ninguna": ["salud.agua": 1, "higiene.bucal": 1, "autoestima.micrologros": 1]
    ]

    private static let situationBonus: [String: [String: Int]] = [
        "critica": ["autoestima.compasion": 4, "autoestima.dialogo": 3],
        "peticion": ["autoestima.limites": 4],
        "compra": ["economia.compras": 4],
        "pantallas": ["psicologia.atencion": 4],
        "tension": ["psicologia.respiracion": 4, "psicologia.estres": 3],
        "dinero": ["economia.ahorro": 4, "economia.organizacion": 2]
    ]

    static func dailyTarget(for answers: MiniTalkAnswers) -> Int {
        if answers.energia == "poca" { return 3 }
        if answers.ritmo == "diarios" { return 4 }
        return 3
    }

    static func assign(_ answers: MiniTalkAnswers) -> [String] {
        let ranked = rankedChains(answers)
        let scores = Dictionary(uniqueKeysWithValues: ranked.map { ($0.id, score(for: $0, answers: answers)) })
        let quotas = areaQuotas(answers: answers, scores: scores)
        let target = dailyTarget(for: answers)
        var selected: [HabitChain] = []

        let quotaAreas = quotas.keys.sorted { lhs, rhs in
            let leftQuota = quotas[lhs] ?? 0
            let rightQuota = quotas[rhs] ?? 0
            if leftQuota != rightQuota { return leftQuota > rightQuota }
            let leftScore = areaScore(lhs, scores: scores)
            let rightScore = areaScore(rhs, scores: scores)
            if leftScore != rightScore { return leftScore > rightScore }
            return areaIndex(lhs) < areaIndex(rhs)
        }

        for (offset, area) in quotaAreas.enumerated() {
            let pendingAreas = quotaAreas.count - offset
            let remainingDailySlots = target - dailyCount(selected)
            let preferNonDaily = remainingDailySlots < pendingAreas
            if let pick = bestChain(
                in: area,
                ranked: ranked,
                excluding: Set(selected.map(\.id)),
                preferNonDaily: preferNonDaily,
                preferDaily: false,
                forceCadence: false
            ) {
                selected.append(pick)
            }
        }

        for area in quotaAreas {
            let needed = (quotas[area] ?? 0) - selected.filter { $0.pillar.rawValue == area }.count
            for _ in 0..<max(0, needed) {
                let preferDaily = dailyCount(selected) < target
                if let pick = bestChain(
                    in: area,
                    ranked: ranked,
                    excluding: Set(selected.map(\.id)),
                    preferNonDaily: !preferDaily,
                    preferDaily: preferDaily,
                    forceCadence: true
                ) {
                    selected.append(pick)
                }
            }
        }

        selected = repairCadence(
            selected,
            ranked: ranked,
            scores: scores,
            target: target,
            chosenAreas: chosenAreas(answers)
        )

        return selected
            .sorted { catalogIndex($0.id) < catalogIndex($1.id) }
            .map(\.id)
    }

    static func alternatives(
        answers: MiniTalkAnswers,
        selected: [String],
        discarded: [String]
    ) -> [String] {
        let blocked = Set(selected).union(discarded)
        return rankedChains(answers)
            .filter { !blocked.contains($0.id) }
            .prefix(alternativeCount)
            .map(\.id)
    }

    static func score(for chain: HabitChain, answers: MiniTalkAnswers) -> Int {
        let step = chain.step(for: .facil)
        var value = 0
        let areas = Set(answers.areas)
        if areas.contains("todo") || areas.isEmpty {
            value += 3
        } else if areas.contains(chain.pillar.rawValue) {
            value += 6
        }

        switch answers.momento {
        case "manana" where step.moment == .manana: value += 2
        case "tarde" where step.moment == .tarde: value += 2
        case "noche" where step.moment == .noche: value += 2
        default: break
        }

        if answers.energia == "poca", step.estimatedSeconds <= 40 { value += 1 }
        if answers.energia == "muchas", step.cadence == .diaria { value += 1 }

        for anchor in answers.anclas {
            value += anchorBonus[anchor]?[chain.id] ?? 0
        }
        for situation in answers.situaciones where situation != "ninguna" {
            value += situationBonus[situation]?[chain.id] ?? 0
        }

        let daily = step.cadence == .diaria
        switch answers.ritmo {
        case "mezcla" where !daily: value += 2
        case "diarios" where daily: value += 2
        case "mini" where !daily: value += 1
        default: break
        }
        return value
    }

    static func isDaily(_ chainID: String) -> Bool {
        HabitCatalog.chain(id: chainID)?.step(for: .facil).cadence == .diaria
    }

    private static func rankedChains(_ answers: MiniTalkAnswers) -> [HabitChain] {
        HabitCatalog.chains.sorted { lhs, rhs in
            let left = score(for: lhs, answers: answers)
            let right = score(for: rhs, answers: answers)
            if left != right { return left > right }
            let leftSecs = lhs.step(for: .facil).estimatedSeconds
            let rightSecs = rhs.step(for: .facil).estimatedSeconds
            if leftSecs != rightSecs { return leftSecs < rightSecs }
            return catalogIndex(lhs.id) < catalogIndex(rhs.id)
        }
    }

    private static func areaQuotas(answers: MiniTalkAnswers, scores: [String: Int]) -> [String: Int] {
        let chosen = chosenAreas(answers)
        var quotas: [String: Int] = [:]

        if answers.areas.contains("todo") || chosen.isEmpty || chosen.count == 5 {
            for area in areaOrder { quotas[area] = 1 }
            let extra = areaOrder.max { lhs, rhs in
                let left = areaScore(lhs, scores: scores)
                let right = areaScore(rhs, scores: scores)
                if left != right { return left < right }
                return areaIndex(lhs) > areaIndex(rhs)
            } ?? areaOrder[0]
            quotas[extra, default: 0] += 1
            return quotas
        }

        if chosen.count == 1 {
            let main = chosen[0]
            quotas[main] = 3
            let others = otherAreas(excluding: chosen, scores: scores)
            if others.indices.contains(0) { quotas[others[0]] = 2 }
            if others.indices.contains(1) { quotas[others[1]] = 1 }
            return quotas
        }

        if chosen.count == 2 {
            for area in chosen { quotas[area] = 2 }
            let others = otherAreas(excluding: chosen, scores: scores)
            if others.indices.contains(0) { quotas[others[0]] = 1 }
            if others.indices.contains(1) { quotas[others[1]] = 1 }
            return quotas
        }

        if chosen.count == 3 {
            for area in chosen { quotas[area] = 2 }
            return quotas
        }

        for area in chosen { quotas[area] = 1 }
        let best = chosen.sorted { lhs, rhs in
            let left = areaScore(lhs, scores: scores)
            let right = areaScore(rhs, scores: scores)
            if left != right { return left > right }
            return areaIndex(lhs) < areaIndex(rhs)
        }
        if best.indices.contains(0) { quotas[best[0], default: 0] += 1 }
        if best.indices.contains(1) { quotas[best[1], default: 0] += 1 }
        return quotas
    }

    private static func chosenAreas(_ answers: MiniTalkAnswers) -> [String] {
        areaOrder.filter { answers.areas.contains($0) }
    }

    private static func otherAreas(excluding chosen: [String], scores: [String: Int]) -> [String] {
        areaOrder
            .filter { !chosen.contains($0) }
            .sorted { lhs, rhs in
                let left = areaScore(lhs, scores: scores)
                let right = areaScore(rhs, scores: scores)
                if left != right { return left > right }
                return areaIndex(lhs) < areaIndex(rhs)
            }
    }

    private static func areaScore(_ area: String, scores: [String: Int]) -> Int {
        HabitCatalog.chains
            .filter { $0.pillar.rawValue == area }
            .compactMap { scores[$0.id] }
            .max() ?? 0
    }

    private static func bestChain(
        in area: String,
        ranked: [HabitChain],
        excluding: Set<String>,
        preferNonDaily: Bool,
        preferDaily: Bool,
        forceCadence: Bool
    ) -> HabitChain? {
        let candidates = ranked.filter { $0.pillar.rawValue == area && !excluding.contains($0.id) }
        if forceCadence {
            if preferDaily, let daily = candidates.first(where: { $0.step(for: .facil).cadence == .diaria }) {
                return daily
            }
            if preferNonDaily, let other = candidates.first(where: { $0.step(for: .facil).cadence != .diaria }) {
                return other
            }
        } else if preferNonDaily, let other = candidates.first(where: { $0.step(for: .facil).cadence != .diaria }) {
            return other
        }
        return candidates.first
    }

    private static func repairCadence(
        _ selected: [HabitChain],
        ranked: [HabitChain],
        scores: [String: Int],
        target: Int,
        chosenAreas: [String]
    ) -> [HabitChain] {
        var current = selected
        while dailyCount(current) > target {
            let dailies = current
                .filter { $0.step(for: .facil).cadence == .diaria }
                .sorted { lhs, rhs in
                    let left = scores[lhs.id] ?? 0
                    let right = scores[rhs.id] ?? 0
                    if left != right { return left < right }
                    let leftSecs = lhs.step(for: .facil).estimatedSeconds
                    let rightSecs = rhs.step(for: .facil).estimatedSeconds
                    if leftSecs != rightSecs { return leftSecs > rightSecs }
                    return catalogIndex(lhs.id) > catalogIndex(rhs.id)
                }
            guard let weakest = dailies.first else { break }
            let selectedIDs = Set(current.map(\.id))
            let sameArea = ranked.first {
                $0.pillar == weakest.pillar
                    && $0.step(for: .facil).cadence != .diaria
                    && !selectedIDs.contains($0.id)
            }
            let replacement = sameArea ?? ranked.first { candidate in
                guard candidate.step(for: .facil).cadence != .diaria, !selectedIDs.contains(candidate.id) else {
                    return false
                }
                var next = current.filter { $0.id != weakest.id }
                next.append(candidate)
                let areas = Set(next.map(\.pillar.rawValue))
                let keepsChosen = chosenAreas.allSatisfy { areas.contains($0) }
                return keepsChosen && areas.count >= 3
            }
            guard let replacement else { break }
            current.removeAll { $0.id == weakest.id }
            current.append(replacement)
        }
        return current
    }

    private static func dailyCount(_ chains: [HabitChain]) -> Int {
        chains.filter { $0.step(for: .facil).cadence == .diaria }.count
    }

    private static func catalogIndex(_ id: String) -> Int {
        HabitCatalog.chains.firstIndex { $0.id == id } ?? Int.max
    }

    private static func areaIndex(_ area: String) -> Int {
        areaOrder.firstIndex(of: area) ?? Int.max
    }
}

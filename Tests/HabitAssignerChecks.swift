import Foundation

@main
struct HabitAssignerChecks {
    static func main() {
        let skip = MiniTalkAnswers.skip
        let first = HabitAssigner.assign(skip)
        let second = HabitAssigner.assign(skip)
        precondition(first == second)
        precondition(first.count == 6)
        precondition(Set(first).count == 6)
        assertCoverage(first, answers: skip)
        assertDailyCap(first, answers: skip)
        print("PASS: skip answers are deterministic and assign 6 balanced habits")

        let samples: [MiniTalkAnswers] = [
            skip,
            MiniTalkAnswers(areas: ["salud"], momento: "manana", energia: "poca", anclas: ["levantar"], situaciones: ["ninguna"], ritmo: "diarios"),
            MiniTalkAnswers(areas: ["salud", "higiene"], momento: "noche", energia: "normal", anclas: ["noche", "comer"], situaciones: ["tension"], ritmo: "mezcla"),
            MiniTalkAnswers(areas: ["autoestima", "economia", "psicologia"], momento: "tarde", energia: "muchas", anclas: ["cerrar"], situaciones: ["critica", "compra"], ritmo: "mini"),
            MiniTalkAnswers(areas: ["salud", "higiene", "autoestima", "economia"], momento: "variable", energia: "poca", anclas: ["ninguna"], situaciones: ["dinero", "pantallas"], ritmo: "diarios"),
            MiniTalkAnswers(areas: ["todo"], momento: "noche", energia: "muchas", anclas: ["cerrar", "noche"], situaciones: ["peticion"], ritmo: "diarios")
        ]

        for answers in samples {
            let assigned = HabitAssigner.assign(answers)
            precondition(assigned == HabitAssigner.assign(answers))
            precondition(assigned.count == 6 && Set(assigned).count == 6)
            assertCoverage(assigned, answers: answers)
            assertDailyCap(assigned, answers: answers)
        }
        print("PASS: assignment always returns 6 habits, chosen areas and daily caps")

        let pocaDiarios = MiniTalkAnswers(areas: ["todo"], momento: "variable", energia: "poca", anclas: ["ninguna"], situaciones: ["ninguna"], ritmo: "diarios")
        precondition(HabitAssigner.dailyTarget(for: pocaDiarios) == 3)
        precondition(HabitAssigner.assign(pocaDiarios).filter { HabitAssigner.isDaily($0) }.count <= 3)

        let masDiarios = MiniTalkAnswers(areas: ["todo"], momento: "manana", energia: "normal", anclas: ["levantar"], situaciones: ["ninguna"], ritmo: "diarios")
        precondition(HabitAssigner.dailyTarget(for: masDiarios) == 4)
        precondition(HabitAssigner.assign(masDiarios).filter { HabitAssigner.isDaily($0) }.count <= 4)
        print("PASS: dailyTarget stays at 3 unless ritmo is diarios and energy is not poca")

        var selected = HabitAssigner.assign(skip)
        var discarded: [String] = []
        let alternatives = HabitAssigner.alternatives(answers: skip, selected: selected, discarded: discarded)
        precondition(alternatives.count == 3)
        precondition(Set(alternatives).isDisjoint(with: Set(selected)))
        let replaced = selected[0]
        selected[0] = alternatives[0]
        discarded.append(replaced)
        let secondAlternatives = HabitAssigner.alternatives(answers: skip, selected: selected, discarded: discarded)
        precondition(secondAlternatives.count == 3)
        precondition(!secondAlternatives.contains(replaced))
        precondition(Set(secondAlternatives).isDisjoint(with: Set(selected)))
        print("PASS: up to two changes offer three unused alternatives")

        precondition(HabitCatalog.maxActive == 8)
        print("PASS: active habit cap is 8")
    }

    private static func assertCoverage(_ assigned: [String], answers: MiniTalkAnswers) {
        let areas = Set(assigned.compactMap { HabitCatalog.chain(id: $0)?.pillar.rawValue })
        precondition(areas.count >= 3)
        if !answers.areas.contains("todo") {
            for area in answers.areas where area != "todo" {
                precondition(areas.contains(area))
            }
        }
    }

    private static func assertDailyCap(_ assigned: [String], answers: MiniTalkAnswers) {
        let daily = assigned.filter { HabitAssigner.isDaily($0) }.count
        precondition(daily <= HabitAssigner.dailyTarget(for: answers))
        precondition(assigned.count - daily >= 2)
    }
}

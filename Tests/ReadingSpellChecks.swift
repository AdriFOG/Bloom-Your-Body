import Foundation

@main
struct ReadingSpellChecks {
    static func main() {
        var engine = ReadingSpellEngine(now: 0)
        engine.speed = .calm
        let firstCount = engine.words.count
        precondition(firstCount > 3)

        // Un avance normal ilumina la primera palabra.
        let ok = engine.move(to: 0, now: 0.4)
        precondition(ok == "Mini: Así, muy bien…" && engine.nextWord == 1 && engine.paragraphIndex == 0)

        // Ir demasiado rápido hace fallar y repite SOLO el párrafo actual.
        var rushed = ReadingSpellEngine(now: 0)
        rushed.speed = .calm
        _ = rushed.move(to: 0, now: 0.01)
        var failed = false
        for index in 1..<rushed.words.count {
            if rushed.move(to: index, now: 0.01 + Double(index) * 0.01)?.contains("falló") == true {
                failed = true
                break
            }
        }
        precondition(failed)
        precondition(rushed.paragraphIndex == 0 && rushed.nextWord == 0)
        print("PASS: failed spell repeats only the current paragraph")
    }
}

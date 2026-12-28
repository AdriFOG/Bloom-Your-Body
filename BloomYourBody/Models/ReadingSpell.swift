import Foundation

enum ReadingSpeed: String, CaseIterable, Identifiable {
    case calm = "Calma"
    case normal = "Normal"
    case agile = "Ágil"

    var id: String { rawValue }

    var wordsPerSecond: Double {
        switch self {
        case .calm: return 2
        case .normal: return 3.5
        case .agile: return 5
        }
    }
}

struct ReadingSpellEngine {
    static let paragraphs = [
        "Cada gran viaje empieza con un paso pequeño. No necesitas hacerlo todo hoy, solo necesitas empezar.",
        "La fuerza no llega de golpe. Crece en silencio cada vez que cumples la promesa que te hiciste.",
        "Si un día caes, respira y vuelve al camino. Un héroe no es quien nunca falla, sino quien regresa."
    ]

    static let quizPrompt = "Mini: Último golpe. Según el texto, ¿quién es un héroe?"
    static let quizOptions: [(String, Bool)] = [
        ("Quien nunca falla", false),
        ("Quien regresa al camino", true),
        ("Quien corre más", false)
    ]

    var paragraphIndex = 0
    var nextWord = 0
    var credit = 2.0
    var lastTime: TimeInterval
    var speed: ReadingSpeed = .normal
    var failed = false
    var finishedParagraphs = false

    var words: [String] {
        guard paragraphIndex < Self.paragraphs.count else { return [] }
        return Self.paragraphs[paragraphIndex].split(separator: " ").map(String.init)
    }

    var lifePercent: Double {
        max(0, 100 - Double(paragraphIndex) * 100 / Double(Self.paragraphs.count))
    }

    init(now: TimeInterval = Date().timeIntervalSince1970) {
        lastTime = now
    }

    mutating func loadParagraph(now: TimeInterval) {
        nextWord = 0
        credit = 2
        lastTime = now
        failed = false
    }

    mutating func fail(now: TimeInterval) {
        failed = true
        loadParagraph(now: now)
        failed = true
    }

    /// Returns a status message. Failure repeats only the current paragraph.
    mutating func move(to index: Int, now: TimeInterval) -> String? {
        guard !finishedParagraphs else { return nil }
        guard index >= nextWord, index <= nextWord + 1 else { return nil }

        credit = min(2, credit + (now - lastTime) * speed.wordsPerSecond)
        lastTime = now
        credit -= Double(index - nextWord + 1)

        if credit < -3 {
            fail(now: now)
            return "El hechizo falló. Mini: respira y repite este párrafo."
        }

        while nextWord <= index {
            nextWord += 1
        }

        if nextWord >= words.count {
            paragraphIndex += 1
            if paragraphIndex >= Self.paragraphs.count {
                finishedParagraphs = true
                return "Mini: Último golpe. Según el texto, ¿quién es un héroe?"
            }
            loadParagraph(now: now)
            return "¡Rayo lanzado!"
        }

        return credit < -1 ? "Mini: ¡Más despacio!" : "Mini: Así, muy bien…"
    }
}

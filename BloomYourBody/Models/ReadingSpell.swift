import CoreGraphics
import Foundation

enum ReadingSpeed: String, CaseIterable, Identifiable {
    case calm = "Calma"
    case normal = "Normal"
    case agile = "Ágil"

    var id: String { rawValue }

    // Upper bounds only. A reader can stop indefinitely at every setting.
    var wordsPerSecond: Double {
        switch self {
        case .calm: return 5.5
        case .normal: return 7.5
        case .agile: return 10
        }
    }
}

struct ReadingSpellEngine {
    enum Result: Equatable {
        case ignored
        case advance(Int)
        case tooFast
    }

    // A burst can spend ten words in addition to the selected sustained rate.
    // Only successful, previously unread words spend credit. A long pause
    // refills it but cannot buy a swipe through the rest of the page.
    private static let burst = 10.0
    private var credit = Self.burst
    private var lastAdvance: TimeInterval?
    private var anchor: Int?

    mutating func lift() { anchor = nil }

    mutating func move(to point: CGPoint, frames: [Int: CGRect], nextWord: Int,
                       now: TimeInterval, speed: ReadingSpeed) -> Result {
        guard now.isFinite, now >= (lastAdvance ?? now), point.x.isFinite, point.y.isFinite,
              let expected = frames[nextWord],
              let hit = frames.first(where: { $0.value.insetBy(dx: -2, dy: -2).contains(point) }),
              hit.key >= nextWord else { lift(); return .ignored }

        // Only interpolate over a short, continuous run on the SAME rendered
        // line. Landing ahead after a lift, a wrap or a diagonal never skips.
        if hit.key != nextWord {
            guard anchor == nextWord - 1, hit.key - nextWord <= 2,
                  let previous = frames[nextWord - 1],
                  previous.midY == expected.midY,
                  (nextWord...hit.key).allSatisfy({ index in
                      guard let rect = frames[index], let before = frames[index - 1] else { return false }
                      return rect.midY == expected.midY && rect.minX >= before.maxX
                  })
            else { lift(); return .ignored }
        }
        let elapsed = now - (lastAdvance ?? now)
        let count = hit.key - nextWord + 1
        credit = min(Self.burst, credit + elapsed * speed.wordsPerSecond) - Double(count)
        lastAdvance = now
        anchor = hit.key
        if credit < -0.000001 {
            self = Self()
            return .tooFast
        }
        return .advance(count)
    }
}

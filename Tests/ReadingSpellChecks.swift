import CoreGraphics
import Foundation

@main
struct ReadingSpellChecks {
    static func main() {
        var frames: [Int: CGRect] = [:]
        for i in 0..<100 {
            frames[i] = CGRect(x: (i % 5) * 54, y: (i / 5) * 38, width: 48, height: 32)
        }
        var engine = ReadingSpellEngine()
        func move(_ index: Int, expecting next: Int, at time: Double,
                  speed: ReadingSpeed = .normal) -> ReadingSpellEngine.Result {
            let rect = frames[index]!
            return engine.move(to: CGPoint(x: rect.midX, y: rect.midY), frames: frames,
                               nextWord: next, now: time, speed: speed)
        }
        precondition(move(4, expecting: 0, at: 0) == .ignored)
        precondition(move(0, expecting: 0, at: 0) == .advance(1))
        precondition(move(3, expecting: 1, at: 0.2) == .advance(3))
        precondition(move(5, expecting: 4, at: 0.3) == .ignored) // diagonal wrap
        precondition(move(4, expecting: 4, at: 0.4) == .advance(1))
        precondition(move(6, expecting: 5, at: 0.5) == .ignored)
        precondition(move(5, expecting: 5, at: 0.6) == .advance(1))
        engine.lift()
        precondition(move(7, expecting: 6, at: 0.61) == .ignored)
        for i in 0..<1000 {
            precondition(move(i % 6, expecting: 6, at: 0.62) == .ignored) // reread
            precondition(engine.move(to: CGPoint(x: -10, y: 0), frames: frames, nextWord: 6,
                                     now: 0.62, speed: .calm) == .ignored)
        }
        precondition(move(6, expecting: 6, at: -1) == .ignored)
        precondition(move(6, expecting: 6, at: .nan) == .ignored)
        precondition(move(6, expecting: 6, at: 86400) == .advance(1))
        print("PASS geometry, gaps, lift, wraps, rereading, invalid clock, indefinite pause")

        for speed in ReadingSpeed.allCases {
            engine = ReadingSpellEngine()
            for i in 0..<100 {
                let time = Double(i) / speed.wordsPerSecond
                precondition(move(i, expecting: i, at: time, speed: speed) == .advance(1))
                engine.lift()
            }
            engine = ReadingSpellEngine()
            for i in 0..<10 {
                precondition(move(i, expecting: i, at: 0, speed: speed) == .advance(1))
                engine.lift()
            }
            precondition(move(10, expecting: 10, at: 1, speed: speed) == .advance(1))
            engine = ReadingSpellEngine()
            for i in 0..<10 {
                precondition(move(i, expecting: i, at: Double(i)/1000, speed: speed) == .advance(1))
                engine.lift()
            }
            precondition(move(10, expecting: 10, at: 0.01, speed: speed) == .tooFast)
            precondition(move(0, expecting: 0, at: 0.02, speed: speed) == .advance(1))
        }
        print("PASS three configurable ceilings, short bursts, repeated taps, speed failure and retry")
    }
}

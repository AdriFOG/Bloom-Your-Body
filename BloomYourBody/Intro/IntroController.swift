import Combine
import Foundation
import SwiftUI

@MainActor
final class IntroController: ObservableObject {
    static let miniLines = [
        "Mini: ¡Por fin despiertas! Soy Mini, tu nueva amiga. ▼",
        "Mini: Has reencarnado en Oz. Tu antiguo yo firmó un contrato… ▼",
        "Mini: El Rey Demonio ataca el reino Esmeralda. ▼",
        "Mini: Cada hábito te hará más fuerte. Algún día lo derrotaremos juntos. ▼",
        "Mini: ¡Gracias por aceptar! Ahora cuéntame de ti, héroe. ▼"
    ]

    @Published var caption = "Toca para empezar"
    @Published var muted = false
    @Published var showTitle = false
    @Published var titleStartedAt: Date?
    @Published var askPrompt: String?
    @Published var flash = 0.0
    @Published var beam = 0.0
    @Published var talk = -1
    @Published var yesAt: Double?
    @Published var noAt: Double?
    @Published var shakeOffset = CGSize.zero
    @Published var shakeScale = 1.0
    @Published var finished = false

    private let audio = IntroAudio()
    private let haptics = IntroHaptics()
    private var startedAt: Date?
    private var tasks: [Task<Void, Never>] = []
    private var typeTask: Task<Void, Never>?
    private var shakeTask: Task<Void, Never>?
    private var accepted = false

    var sceneState: (Double) -> IntroSceneState {
        { now in
            IntroSceneState(
                now: now,
                flash: self.flash,
                beam: self.beam,
                talk: self.talk,
                yesAt: self.yesAt,
                noAt: self.noAt
            )
        }
    }

    func tick() {
        if beam > 0 && beam < 1 {
            beam = min(1, beam + 0.008)
        }
        if flash > 0 {
            flash = max(0, flash - 0.04)
        }
    }

    func toggleMute() {
        muted.toggle()
        audio.setMuted(muted)
    }

    func skip() {
        if startedAt == nil { start() }
        enterMini()
    }

    func tapStage(now: Date = Date()) {
        if finished { return }
        if askPrompt != nil { return }
        if let noAt {
            if now.timeIntervalSince1970 * 1000 - noAt > 6500 {
                self.noAt = nil
                showTitle = true
                audio.restoreSongAfterRefuse()
                ask("La luz aún puede volver. ¿Aceptas entrar al mundo de Oz?")
            }
            return
        }
        if startedAt == nil {
            start()
            return
        }
        if talk >= 0 {
            if talk >= Self.miniLines.count - 1 {
                completeIntro()
            } else {
                talk += 1
                say(Self.miniLines[talk])
            }
        }
    }

    func accept() {
        guard askPrompt != nil else { return }
        accepted = true
        askPrompt = nil
        yesAt = Date().timeIntervalSince1970 * 1000
        beam = 0
        showTitle = false
        typeTask?.cancel()
        caption = ""
        let notes = [392.0, 523, 659, 784, 1047, 1319]
        for (index, note) in notes.enumerated() {
            schedule(Double(index) * 0.13) { [weak self] in
                self?.audio.tone(note, duration: 0.9, wave: .triangle, volume: 0.07)
            }
        }
        audio.raiseSongForAccept()
        schedule(4) { [weak self] in
            self?.enterMini()
        }
    }

    func refuse() {
        guard askPrompt != nil else { return }
        accepted = false
        askPrompt = nil
        noAt = Date().timeIntervalSince1970 * 1000
        showTitle = false
        typeTask?.cancel()
        caption = ""
        audio.fadeSongOut()
        audio.tone(110, duration: 3, wave: .sawtooth, volume: 0.08, endFrequency: 30)
        audio.noise(duration: 3, volume: 0.5, cutoff: 150)
        schedule(2.2) { [weak self] in
            self?.say("Entonces el Rey Demonio ganó… y toda la luz se perdió.", speed: 70)
        }
    }

    func start() {
        cancelTasks()
        startedAt = Date()
        talk = -1
        beam = 0
        flash = 0
        yesAt = nil
        noAt = nil
        accepted = false
        showTitle = false
        titleStartedAt = nil
        askPrompt = nil
        caption = ""
        shakeOffset = .zero
        shakeScale = 1
        audio.prepareStart()

        schedule(1) { [weak self] in
            self?.thunder(0.5)
            self?.say("Dicen que los héroes no nacen…", speed: 80)
        }
        schedule(6) { [weak self] in
            self?.thunder(1)
            self?.audio.tone(90, duration: 0.6, wave: .sine, volume: 0.4, endFrequency: 40)
            self?.say("…SE CREAN.", speed: 120)
        }
        schedule(9) { [weak self] in
            self?.explode()
        }
        schedule(11.5) { [weak self] in
            guard let self else { return }
            self.flash = 1.5
            self.audio.startSong()
            self.playTitle()
        }
        schedule(14.5) { [weak self] in
            self?.ask("¿Aceptas entrar al mundo de Oz?")
        }
    }

    private func explode() {
        beam = 0.01
        audio.fadeDarkForExplosion()
        flash = 1.2
        audio.noise(duration: 2.5, volume: 1, cutoff: 250)
        audio.tone(90, duration: 1.4, wave: .sine, volume: 0.6, endFrequency: 28)
        caption = ""
        typeTask?.cancel()
        audio.tone(220, duration: 2.5, wave: .triangle, volume: 0.08, endFrequency: 1320)
        haptics.playExplosion()
        runShake()
    }

    private func playTitle() {
        showTitle = true
        titleStartedAt = Date()
        let letters = Array("¡BIENVENIDO AL MUNDO DE OZ!".replacingOccurrences(of: " ", with: ""))
        for (index, _) in letters.enumerated() {
            schedule(Double(index) * 0.065) { [weak self] in
                self?.audio.tone(700 + Double(index) * 55, duration: 0.3, wave: .triangle, volume: 0.06, endFrequency: 1400 + Double(index) * 55)
            }
        }
    }

    private func enterMini() {
        cancelTasks()
        audio.startSong()
        audio.duckSongForMini()
        showTitle = false
        titleStartedAt = nil
        beam = 0
        if yesAt == nil { yesAt = 1 }
        noAt = nil
        askPrompt = nil
        talk = 0
        accepted = true
        audio.tone(660, duration: 0.1)
        schedule(0.1) { [weak self] in
            self?.audio.tone(990, duration: 0.15)
        }
        say(Self.miniLines[0])
    }

    private func completeIntro() {
        guard accepted else { return }
        cancelTasks()
        audio.stopAll()
        finished = true
    }

    private func thunder(_ volume: Double) {
        flash = 1
        audio.noise(duration: 2, volume: volume, cutoff: 400)
    }

    private func ask(_ prompt: String) {
        typeTask?.cancel()
        caption = ""
        askPrompt = prompt
    }

    private func say(_ text: String, speed: Double = 45) {
        typeTask?.cancel()
        caption = ""
        typeTask = Task { [weak self] in
            guard let self else { return }
            for index in 1...text.count {
                if Task.isCancelled { return }
                self.caption = String(text.prefix(index))
                if index % 2 == 1 {
                    self.audio.tone(520, duration: 0.03, wave: .square, volume: 0.02)
                }
                try? await Task.sleep(nanoseconds: UInt64(speed * 1_000_000))
            }
        }
    }

    private func runShake() {
        shakeTask?.cancel()
        let frames: [(CGSize, Double)] = (0..<30).map { index in
            let k = index < 29 ? 14 * (1 - Double(index) / 29) : 0
            let dx = (Double.random(in: 0...1) - 0.5) * k * 2
            let dy = (Double.random(in: 0...1) - 0.5) * k * 2
            return (CGSize(width: dx, height: dy), 1 + k / 110)
        }
        shakeTask = Task { [weak self] in
            for frame in frames {
                if Task.isCancelled { return }
                self?.shakeOffset = frame.0
                self?.shakeScale = frame.1
                try? await Task.sleep(nanoseconds: 60_000_000)
            }
            self?.shakeOffset = .zero
            self?.shakeScale = 1
        }
    }

    private func schedule(_ seconds: Double, _ work: @escaping () -> Void) {
        let task = Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            guard !Task.isCancelled else { return }
            work()
        }
        tasks.append(task)
    }

    private func cancelTasks() {
        tasks.forEach { $0.cancel() }
        tasks.removeAll()
        typeTask?.cancel()
        shakeTask?.cancel()
        shakeOffset = .zero
        shakeScale = 1
    }
}

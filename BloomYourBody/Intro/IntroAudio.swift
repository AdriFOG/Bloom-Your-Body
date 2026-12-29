import AVFoundation
import Foundation

enum IntroWave {
    case square, sine, triangle, sawtooth
}

@MainActor
final class IntroAudio {
    private let engine = AVAudioEngine()
    private let synth = AVAudioPlayerNode()
    private var songPlayer: AVAudioPlayer?
    private var darkPlayer: AVAudioPlayer?
    private var fadeTimers: [ObjectIdentifier: Timer] = [:]
    private var darkPauseWork: DispatchWorkItem?
    private var songStarted = false
    private(set) var muted = false
    private let sampleRate: Double = 44_100
    private let format: AVAudioFormat

    init() {
        format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        configureSession()
        engine.attach(synth)
        engine.connect(synth, to: engine.mainMixerNode, format: format)
        songPlayer = makePlayer(named: "music")
        darkPlayer = makePlayer(named: "dark")
        songPlayer?.numberOfLoops = -1
        darkPlayer?.numberOfLoops = -1
        songPlayer?.volume = 0
        darkPlayer?.volume = 0
        try? engine.start()
        synth.play()
    }

    func setMuted(_ muted: Bool) {
        self.muted = muted
        if muted {
            songPlayer?.volume = 0
            darkPlayer?.volume = 0
            engine.mainMixerNode.outputVolume = 0
            synth.stop()
        } else {
            engine.mainMixerNode.outputVolume = 1
            restoreTrackVolumes()
            if engine.isRunning { synth.play() }
        }
    }

    func prepareStart() {
        darkPauseWork?.cancel()
        songStarted = false
        songPlayer?.stop()
        songPlayer?.currentTime = 0
        songPlayer?.volume = 0
        darkPlayer?.stop()
        darkPlayer?.currentTime = 0
        darkPlayer?.volume = 0
        fade(darkPlayer, to: 0.7, duration: 2)
        darkPlayer?.play()
        noise(duration: 9, volume: 0.06, cutoff: 1500)
    }

    func fadeDarkForExplosion() {
        fade(darkPlayer, to: 0, duration: 2.4)
    }

    func startSong() {
        guard let songPlayer else { return }
        if songStarted {
            songPlayer.volume = muted ? 0 : songVolumeMemory
            return
        }
        songStarted = true
        fade(darkPlayer, to: 0, duration: 0.8)
        darkPauseWork?.cancel()
        let pause = DispatchWorkItem { [weak self] in
            guard let self, self.songStarted else { return }
            self.darkPlayer?.pause()
        }
        darkPauseWork = pause
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9, execute: pause)
        fade(songPlayer, to: 0.6, duration: 3)
        songPlayer.play()
    }

    func duckSongForMini() {
        fade(songPlayer, to: 0.35, duration: 2)
    }

    func raiseSongForAccept() {
        fade(songPlayer, to: 0.7, duration: 1)
    }

    func restoreSongAfterRefuse() {
        fade(songPlayer, to: 0.6, duration: 2)
        songPlayer?.play()
    }

    func fadeSongOut() {
        fade(songPlayer, to: 0, duration: 2)
    }

    func stopAll() {
        darkPauseWork?.cancel()
        fadeTimers.values.forEach { $0.invalidate() }
        fadeTimers.removeAll()
        songPlayer?.stop()
        darkPlayer?.stop()
        synth.stop()
    }

    func tone(_ frequency: Double, duration: Double, wave: IntroWave = .square, volume: Double = 0.05, endFrequency: Double? = nil) {
        guard !muted else { return }
        schedule(buffer: makeTone(frequency: frequency, duration: duration, wave: wave, volume: volume, endFrequency: endFrequency))
    }

    func noise(duration: Double, volume: Double, cutoff: Double) {
        guard !muted else { return }
        schedule(buffer: makeNoise(duration: duration, volume: volume, cutoff: cutoff))
    }

    private var songVolumeMemory: Float = 0
    private var darkVolumeMemory: Float = 0

    private func restoreTrackVolumes() {
        songPlayer?.volume = songVolumeMemory
        darkPlayer?.volume = darkVolumeMemory
    }

    private func configureSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)
    }

    private func makePlayer(named name: String) -> AVAudioPlayer? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "mp3") else { return nil }
        let player = try? AVAudioPlayer(contentsOf: url)
        player?.prepareToPlay()
        return player
    }

    private func fade(_ player: AVAudioPlayer?, to target: Float, duration: TimeInterval) {
        guard let player else { return }
        let id = ObjectIdentifier(player)
        fadeTimers[id]?.invalidate()
        if player === songPlayer { songVolumeMemory = target }
        if player === darkPlayer { darkVolumeMemory = target }
        if muted {
            player.volume = 0
            return
        }
        if duration <= 0 {
            player.volume = target
            return
        }
        let start = player.volume
        let started = Date()
        let timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30.0, repeats: true) { [weak self, weak player] timer in
            Task { @MainActor in
                guard let self, let player else {
                    timer.invalidate()
                    return
                }
                let t = min(1, Date().timeIntervalSince(started) / duration)
                player.volume = self.muted ? 0 : start + (target - start) * Float(t)
                if t >= 1 {
                    timer.invalidate()
                    self.fadeTimers[id] = nil
                }
            }
        }
        fadeTimers[id] = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func schedule(buffer: AVAudioPCMBuffer) {
        if !engine.isRunning { try? engine.start() }
        if !synth.isPlaying { synth.play() }
        synth.scheduleBuffer(buffer, completionHandler: nil)
    }

    private func makeTone(frequency: Double, duration: Double, wave: IntroWave, volume: Double, endFrequency: Double?) -> AVAudioPCMBuffer {
        let frames = AVAudioFrameCount(max(1, duration * sampleRate))
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames)!
        buffer.frameLength = frames
        let data = buffer.floatChannelData![0]
        var phase = 0.0
        for i in 0..<Int(frames) {
            let t = Double(i) / sampleRate
            let progress = min(1, t / max(duration, 0.0001))
            let freq: Double
            if let endFrequency, frequency > 0, endFrequency > 0 {
                freq = frequency * pow(endFrequency / frequency, progress)
            } else {
                freq = frequency
            }
            phase += freq / sampleRate
            let cycle = phase - floor(phase)
            let sample: Double
            switch wave {
            case .square: sample = cycle < 0.5 ? 1 : -1
            case .sine: sample = sin(phase * 2 * .pi)
            case .triangle: sample = 1 - 4 * abs(cycle - 0.5)
            case .sawtooth: sample = 2 * cycle - 1
            }
            let envelope = exp(-3.0 * progress) * volume
            data[i] = Float(sample * envelope)
        }
        return buffer
    }

    private func makeNoise(duration: Double, volume: Double, cutoff: Double) -> AVAudioPCMBuffer {
        let frames = AVAudioFrameCount(max(1, duration * sampleRate))
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames)!
        buffer.frameLength = frames
        let data = buffer.floatChannelData![0]
        let rc = 1 / (2 * Double.pi * cutoff)
        let dt = 1 / sampleRate
        let alpha = dt / (rc + dt)
        var filtered = 0.0
        for i in 0..<Int(frames) {
            let white = Double.random(in: -1...1) * (1 - Double(i) / Double(frames))
            filtered += alpha * (white - filtered)
            data[i] = Float(filtered * volume)
        }
        return buffer
    }
}

import AVFoundation

enum SoundEffect {
    case drag, submit, reveal, bullseye, miss, tick, join, start
}

final class SoundService {
    static let shared = SoundService()

    private let engine = AVAudioEngine()
    private let mixer: AVAudioMixerNode
    private var muted = false
    private var lastDragPos: Double = -999

    private init() {
        mixer = engine.mainMixerNode
        try? engine.start()
    }

    func play(_ effect: SoundEffect) {
        guard !muted else { return }
        let (freq, wave, duration, volume): (Double, WaveType, Double, Float) = {
            switch effect {
            case .drag:     return (440,  .sine,     0.06, 0.3)
            case .submit:   return (523,  .sine,     0.15, 0.5)
            case .reveal:   return (659,  .sine,     0.2,  0.5)
            case .bullseye: return (880,  .sine,     0.25, 0.6)
            case .miss:     return (220,  .sine,     0.2,  0.4)
            case .tick:     return (800,  .square,   0.05, 0.3)
            case .join:     return (392,  .triangle, 0.15, 0.4)
            case .start:    return (523,  .triangle, 0.2,  0.5)
            }
        }()
        playTone(frequency: freq, wave: wave, duration: duration, volume: volume)
    }

    func playDrag(position: Double) {
        let snapped = (position / 5).rounded() * 5
        guard abs(snapped - lastDragPos) >= 5 else { return }
        lastDragPos = snapped
        play(.drag)
    }

    func playScore(_ score: Int) {
        switch score {
        case 5:    play(.bullseye)
        case 3, 4: play(.reveal)
        default:   play(.miss)
        }
    }

    var isMuted: Bool { muted }
    func setMuted(_ value: Bool) { muted = value }
    func toggleMute() { muted.toggle() }

    // MARK: - Synthesis

    private enum WaveType { case sine, square, triangle }

    private func playTone(frequency: Double, wave: WaveType, duration: Double, volume: Float) {
        let sampleRate: Double = 44100
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!

        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return }
        buffer.frameLength = frameCount

        let channelData = buffer.floatChannelData![0]
        for i in 0..<Int(frameCount) {
            let t = Double(i) / sampleRate
            let phase = 2 * Double.pi * frequency * t
            let raw: Double = {
                switch wave {
                case .sine:     return sin(phase)
                case .square:   return sin(phase) >= 0 ? 1 : -1
                case .triangle: return (2 / Double.pi) * asin(sin(phase))
                }
            }()
            // Envelope: quick attack, exponential decay
            let env = min(1.0, t / 0.005) * exp(-t * 8)
            channelData[i] = Float(raw * env)
        }

        let playerNode = AVAudioPlayerNode()
        engine.attach(playerNode)
        engine.connect(playerNode, to: mixer, format: format)
        playerNode.volume = volume

        if !engine.isRunning { try? engine.start() }

        playerNode.scheduleBuffer(buffer) {
            DispatchQueue.main.asyncAfter(deadline: .now() + duration + 0.1) {
                self.engine.detach(playerNode)
            }
        }
        playerNode.play()
    }
}

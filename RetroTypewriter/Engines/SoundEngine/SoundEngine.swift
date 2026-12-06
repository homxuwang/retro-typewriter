import AVFoundation
import Foundation
import UIKit

enum TypewriterSoundCue: String, CaseIterable, Sendable {
    case keyStrike
    case space
    case backspace
    case carriageReturn
    case marginBell
    case platenRoll
    case paperEject
    case waxSealStamp
}

/// Low-latency polyphonic mechanical sound engine backed by `AVAudioEngine`.
/// Configures `.ambient` + `.mixWithOthers` so users' background music/podcasts are never interrupted.
@MainActor
final class TypewriterSoundEngine {
    var isEnabled: Bool = true
    var volume: Float = 0.8 {
        didSet {
            let clamped = max(0.0, min(1.0, volume))
            audioEngine.mainMixerNode.outputVolume = clamped
        }
    }

    private let audioEngine = AVAudioEngine()
    private var playerNodes: [AVAudioPlayerNode] = []
    private var nextNodeIndex: Int = 0
    private var buffers: [TypewriterSoundCue: [AVAudioPCMBuffer]] = [:]
    private var lastKeyVariantIndex: Int = -1
    private var isConfigured = false
    private let audioFormat: AVAudioFormat

    init(poolSize: Int = 8) {
        self.audioFormat = AVAudioFormat(
            standardFormatWithSampleRate: MechanicalSoundSynthesizer.sampleRate,
            channels: 1
        )!
        setupAudioGraph(poolSize: max(4, poolSize))
        preloadSoundPack()
        observeLifecycleNotifications()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
        audioEngine.stop()
    }

    func prepareIfNeeded() {
        configureAudioSession()
        if !audioEngine.isRunning {
            do {
                try audioEngine.start()
            } catch {
                // Gracefully remain silent if audio hardware is temporarily unavailable (e.g. simulator/call).
            }
        }
    }

    func play(_ cue: TypewriterSoundCue, volumeScale: Float = 1.0) {
        guard isEnabled, volume > 0.001 else { return }
        guard let variants = buffers[cue], !variants.isEmpty else { return }

        prepareIfNeeded()
        guard audioEngine.isRunning, !playerNodes.isEmpty else { return }

        let buffer: AVAudioPCMBuffer
        if cue == .keyStrike && variants.count > 1 {
            var idx = Int.random(in: 0..<variants.count)
            if idx == lastKeyVariantIndex {
                idx = (idx + 1) % variants.count
            }
            lastKeyVariantIndex = idx
            buffer = variants[idx]
        } else {
            buffer = variants[0]
        }

        let node = playerNodes[nextNodeIndex]
        nextNodeIndex = (nextNodeIndex + 1) % playerNodes.count

        // Subtle organic loudness jitter so rapid typing feels mechanical rather than synthetic.
        let organicGain: Float = cue == .keyStrike ? Float.random(in: 0.88...1.0) : 1.0
        node.volume = max(0.0, min(1.0, volumeScale * organicGain))
        node.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        if !node.isPlaying {
            node.play()
        }
    }

    func pauseForBackground() {
        if audioEngine.isRunning {
            audioEngine.pause()
        }
    }

    func resumeFromForeground() {
        guard isEnabled else { return }
        prepareIfNeeded()
    }

    // MARK: - Private Setup

    private func setupAudioGraph(poolSize: Int) {
        for _ in 0..<poolSize {
            let node = AVAudioPlayerNode()
            audioEngine.attach(node)
            audioEngine.connect(node, to: audioEngine.mainMixerNode, format: audioFormat)
            playerNodes.append(node)
        }
        audioEngine.mainMixerNode.outputVolume = volume
        audioEngine.prepare()
    }

    private func preloadSoundPack() {
        // First attempt to load bundled real recorded samples from Resources/Sounds if present;
        // otherwise load the pre-decoded procedural mechanical pack.
        var loaded = MechanicalSoundSynthesizer.buildDefaultBuffers(format: audioFormat)

        let keyURLs = (1...6).compactMap { index -> URL? in
            let name = String(format: "key_%02d", index)
            return Bundle.main.url(forResource: name, withExtension: "caf", subdirectory: "Sounds")
                ?? Bundle.main.url(forResource: name, withExtension: "wav", subdirectory: "Sounds")
                ?? Bundle.main.url(forResource: name, withExtension: "caf")
        }
        let decodedKeys = keyURLs.compactMap { decodeAudioFile(at: $0) }
        if !decodedKeys.isEmpty {
            loaded[.keyStrike] = decodedKeys
        }

        let singleMapping: [(TypewriterSoundCue, String)] = [
            (.space, "space"),
            (.backspace, "backspace"),
            (.carriageReturn, "carriage_return"),
            (.marginBell, "margin_bell"),
            (.platenRoll, "platen_roll"),
            (.paperEject, "paper_eject")
        ]

        for (cue, name) in singleMapping {
            let url = Bundle.main.url(forResource: name, withExtension: "caf", subdirectory: "Sounds")
                ?? Bundle.main.url(forResource: name, withExtension: "wav", subdirectory: "Sounds")
                ?? Bundle.main.url(forResource: name, withExtension: "caf")
            if let url, let decoded = decodeAudioFile(at: url) {
                loaded[cue] = [decoded]
            }
        }

        self.buffers = loaded
    }

    private func decodeAudioFile(at url: URL) -> AVAudioPCMBuffer? {
        guard let file = try? AVAudioFile(forReading: url) else { return nil }
        let frameCount = AVAudioFrameCount(file.length)
        guard let sourceBuffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: frameCount) else {
            return nil
        }
        do {
            try file.read(into: sourceBuffer)
        } catch {
            return nil
        }

        if file.processingFormat == audioFormat {
            return sourceBuffer
        }

        guard let converter = AVAudioConverter(from: file.processingFormat, to: audioFormat) else {
            return nil
        }
        let ratio = audioFormat.sampleRate / file.processingFormat.sampleRate
        let outFrames = AVAudioFrameCount(Double(sourceBuffer.frameLength) * ratio) + 64
        guard let outputBuffer = AVAudioPCMBuffer(pcmFormat: audioFormat, frameCapacity: outFrames) else {
            return nil
        }

        var error: NSError?
        var consumed = false
        converter.convert(to: outputBuffer, error: &error) { _, outStatus in
            if consumed {
                outStatus.pointee = .endOfStream
                return nil
            }
            consumed = true
            outStatus.pointee = .haveData
            return sourceBuffer
        }
        return error == nil ? outputBuffer : nil
    }

    private func configureAudioSession() {
        guard !isConfigured else { return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try session.setActive(true, options: [])
            isConfigured = true
        } catch {
            isConfigured = false
        }
    }

    private func observeLifecycleNotifications() {
        let center = NotificationCenter.default
        center.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let userInfo = notification.userInfo,
                  let rawType = userInfo[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: rawType) else { return }
            Task { @MainActor in
                switch type {
                case .began:
                    self?.pauseForBackground()
                case .ended:
                    self?.isConfigured = false
                    self?.resumeFromForeground()
                @unknown default:
                    break
                }
            }
        }

        center.addObserver(
            forName: UIApplication.didEnterBackgroundNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.pauseForBackground()
            }
        }

        center.addObserver(
            forName: UIApplication.willEnterForegroundNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.resumeFromForeground()
            }
        }
    }
}

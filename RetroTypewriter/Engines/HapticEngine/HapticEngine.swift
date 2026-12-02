import CoreHaptics
import Foundation
import UIKit

enum TypewriterHapticCue: Sendable {
    case keyStrike
    case space
    case backspace
    case carriageReturn
    case marginBell
    case completion
}

/// Tactile feedback engine using Core Haptics when supported by device hardware,
/// automatically falling back to UIKit Feedback Generators on unsupported devices/simulators.
@MainActor
final class TypewriterHapticEngine {
    var isEnabled: Bool = true

    private var chEngine: CHHapticEngine?
    private let supportsCoreHaptics: Bool
    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let mediumImpact = UIImpactFeedbackGenerator(style: .medium)
    private let rigidImpact = UIImpactFeedbackGenerator(style: .rigid)
    private let notificationGenerator = UINotificationFeedbackGenerator()

    init() {
        self.supportsCoreHaptics = CHHapticEngine.capabilitiesForHardware().supportsHaptics
        prepareGenerators()
        if supportsCoreHaptics {
            setupCoreHaptics()
        }
    }

    func play(_ cue: TypewriterHapticCue) {
        guard isEnabled else { return }

        if supportsCoreHaptics, playCoreHaptic(cue) {
            return
        }
        playUIKitFallback(cue)
    }

    func prepareGenerators() {
        lightImpact.prepare()
        mediumImpact.prepare()
        rigidImpact.prepare()
        notificationGenerator.prepare()
    }

    // MARK: - Core Haptics

    private func setupCoreHaptics() {
        do {
            let engine = try CHHapticEngine()
            engine.isAutoShutdownEnabled = true
            engine.resetHandler = { [weak self] in
                Task { @MainActor in
                    try? self?.chEngine?.start()
                }
            }
            engine.stoppedHandler = { _ in }
            try engine.start()
            self.chEngine = engine
        } catch {
            self.chEngine = nil
        }
    }

    private func playCoreHaptic(_ cue: TypewriterHapticCue) -> Bool {
        guard let chEngine else { return false }
        let events: [CHHapticEvent]

        switch cue {
        case .keyStrike:
            events = [
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.55),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.72)
                    ],
                    relativeTime: 0
                )
            ]
        case .space:
            events = [
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.68),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.35)
                    ],
                    relativeTime: 0
                )
            ]
        case .backspace:
            events = [
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.45),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.85)
                    ],
                    relativeTime: 0
                )
            ]
        case .carriageReturn:
            events = [
                CHHapticEvent(
                    eventType: .hapticContinuous,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.35),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.30)
                    ],
                    relativeTime: 0,
                    duration: 0.14
                ),
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.82),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.58)
                    ],
                    relativeTime: 0.16
                )
            ]
        case .marginBell:
            events = [
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.40),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.95)
                    ],
                    relativeTime: 0
                )
            ]
        case .completion:
            events = [
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.70),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.50)
                    ],
                    relativeTime: 0
                ),
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.50),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.80)
                    ],
                    relativeTime: 0.10
                )
            ]
        }

        do {
            try chEngine.start()
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try chEngine.makePlayer(withPattern: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
            return true
        } catch {
            return false
        }
    }

    private func playUIKitFallback(_ cue: TypewriterHapticCue) {
        switch cue {
        case .keyStrike:
            lightImpact.impactOccurred(intensity: 0.72)
        case .space:
            mediumImpact.impactOccurred(intensity: 0.65)
        case .backspace:
            rigidImpact.impactOccurred(intensity: 0.52)
        case .carriageReturn:
            mediumImpact.impactOccurred(intensity: 0.90)
        case .marginBell:
            lightImpact.impactOccurred(intensity: 0.45)
        case .completion:
            notificationGenerator.notificationOccurred(.success)
        }
    }
}

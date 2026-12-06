import Foundation
import Observation

/// Configuration contract allowing Journal, Letter, and Postcard modules
/// to reuse the single unified `TypewriterEngine` without duplicating editors.
struct DocumentEditingConfiguration: Equatable, Sendable {
    let documentType: DocumentType
    let showsTitleField: Bool
    let marginBellColumn: Int

    static let standard = DocumentEditingConfiguration(
        documentType: .journal,
        showsTitleField: true,
        marginBellColumn: TextDiffAnalyzer.defaultMarginBellColumn
    )
}

/// Unified orchestrator tying together text events, mechanical animations,
/// low-latency sound playback, and haptic feedback.
@MainActor
@Observable
final class TypewriterEngine {
    let animationState = TypewriterAnimationState()
    let soundEngine: TypewriterSoundEngine
    let hapticEngine: TypewriterHapticEngine
    let themeCatalog: ThemeCatalog

    init(
        soundEngine: TypewriterSoundEngine? = nil,
        hapticEngine: TypewriterHapticEngine? = nil,
        themeCatalog: ThemeCatalog = .shared
    ) {
        self.soundEngine = soundEngine ?? TypewriterSoundEngine()
        self.hapticEngine = hapticEngine ?? TypewriterHapticEngine()
        self.themeCatalog = themeCatalog
    }

    func applySettings(_ settings: UserSettings) {
        soundEngine.isEnabled = settings.soundEnabled
        soundEngine.volume = Float(settings.soundVolume)
        hapticEngine.isEnabled = settings.hapticsEnabled
        let theme = themeCatalog.typewriter(id: settings.selectedTypewriterID)
        applyTypewriterTheme(theme)
    }

    func applyTypewriterTheme(_ theme: TypewriterThemeManifest) {
        soundEngine.pitchShiftCents = Float(theme.pitchShiftCents)
    }

    func handleInputEvents(_ events: [TypewriterInputEvent], reduceMotion: Bool) {
        for event in events {
            switch event {
            case let .keyStrike(character, column):
                animationState.triggerKeyStrike(column: column, character: character, reduceMotion: reduceMotion)
                soundEngine.play(.keyStrike)
                hapticEngine.play(.keyStrike)

            case let .space(column):
                animationState.triggerSpace(column: column, reduceMotion: reduceMotion)
                soundEngine.play(.space)
                hapticEngine.play(.space)

            case let .backspace(column):
                animationState.triggerBackspace(column: column, reduceMotion: reduceMotion)
                soundEngine.play(.backspace)
                hapticEngine.play(.backspace)

            case .carriageReturn:
                animationState.triggerCarriageReturn(reduceMotion: reduceMotion)
                soundEngine.play(.carriageReturn)
                hapticEngine.play(.carriageReturn)

            case .marginBell:
                animationState.triggerMarginBell(reduceMotion: reduceMotion)
                soundEngine.play(.marginBell, volumeScale: 0.9)
                hapticEngine.play(.marginBell)

            case .batchPaste:
                // Never stall the UI with per-character animations on large pastes.
                soundEngine.play(.platenRoll, volumeScale: 0.85)
                hapticEngine.play(.space)
            }
        }
    }

    func triggerPaperLoad(reduceMotion: Bool) {
        animationState.triggerPaperLoad(reduceMotion: reduceMotion)
        soundEngine.play(.platenRoll, volumeScale: 0.75)
    }

    func triggerPaperEject(reduceMotion: Bool) {
        animationState.triggerPaperEject(reduceMotion: reduceMotion)
        soundEngine.play(.paperEject, volumeScale: 0.85)
        hapticEngine.play(.completion)
    }
}

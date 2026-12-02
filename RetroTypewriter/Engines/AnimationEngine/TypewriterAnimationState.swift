import CoreGraphics
import Foundation
import Observation
import SwiftUI

/// Non-blocking, interruptible mechanical animation state for the 2.5D layered typewriter.
/// Text input never waits on these animations.
@MainActor
@Observable
final class TypewriterAnimationState {
    var typebarStrikeProgress: CGFloat = 0.0
    var activeTypebarAngleDegrees: Double = 0.0
    var ribbonLiftOffset: CGFloat = 0.0
    var carriageShiftX: CGFloat = 0.0
    var platenRotationDegrees: Double = 0.0
    var returnLeverAngle: Double = 0.0
    var paperInsertionOffsetY: CGFloat = 0.0
    var bellPulseOpacity: Double = 0.0

    private var strikeResetTask: Task<Void, Never>?
    private var leverResetTask: Task<Void, Never>?
    private var bellResetTask: Task<Void, Never>?

    func triggerKeyStrike(column: Int, character: Character?, reduceMotion: Bool) {
        // Compute a subtle carriage shift across the paper width without destabilizing readability.
        let clampedColumn = min(max(column, 0), 46)
        let targetCarriageShift = reduceMotion ? 0 : CGFloat(23 - clampedColumn) * 0.28

        if reduceMotion {
            carriageShiftX = 0
            return
        }

        let charHash = character.map { Int($0.unicodeScalars.first?.value ?? 65) } ?? 65
        let angle = Double((charHash % 15) - 7) * 5.2

        activeTypebarAngleDegrees = angle
        withAnimation(.easeOut(duration: 0.042)) {
            typebarStrikeProgress = 1.0
            ribbonLiftOffset = -4.5
            carriageShiftX = targetCarriageShift
        }

        strikeResetTask?.cancel()
        strikeResetTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 48_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.068)) {
                self?.typebarStrikeProgress = 0.0
                self?.ribbonLiftOffset = 0.0
            }
        }
    }

    func triggerSpace(column: Int, reduceMotion: Bool) {
        guard !reduceMotion else { return }
        let clampedColumn = min(max(column, 0), 46)
        withAnimation(.easeOut(duration: 0.065)) {
            carriageShiftX = CGFloat(23 - clampedColumn) * 0.28
        }
    }

    func triggerBackspace(column: Int, reduceMotion: Bool) {
        guard !reduceMotion else { return }
        let clampedColumn = min(max(column, 0), 46)
        withAnimation(.easeOut(duration: 0.065)) {
            carriageShiftX = CGFloat(23 - clampedColumn) * 0.28
        }
    }

    func triggerCarriageReturn(reduceMotion: Bool) {
        if reduceMotion {
            carriageShiftX = 0
            return
        }

        withAnimation(.spring(response: 0.26, dampingFraction: 0.78)) {
            carriageShiftX = 6.5
            platenRotationDegrees += 24.0
            returnLeverAngle = 22.0
        }

        leverResetTask?.cancel()
        leverResetTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 220_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                self?.returnLeverAngle = 0.0
            }
        }
    }

    func triggerMarginBell(reduceMotion: Bool) {
        withAnimation(.easeOut(duration: 0.08)) {
            bellPulseOpacity = reduceMotion ? 0.5 : 1.0
        }
        bellResetTask?.cancel()
        bellResetTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 280_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.24)) {
                self?.bellPulseOpacity = 0.0
            }
        }
    }

    func triggerPaperLoad(reduceMotion: Bool) {
        guard !reduceMotion else {
            paperInsertionOffsetY = 0
            return
        }
        paperInsertionOffsetY = 42
        withAnimation(.easeOut(duration: 0.36)) {
            paperInsertionOffsetY = 0
            platenRotationDegrees += 54
        }
    }

    func triggerPaperEject(reduceMotion: Bool) {
        guard !reduceMotion else { return }
        withAnimation(.easeIn(duration: 0.28)) {
            paperInsertionOffsetY = -48
            platenRotationDegrees += 72
        }
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: 310_000_000)
            self?.paperInsertionOffsetY = 0
        }
    }
}

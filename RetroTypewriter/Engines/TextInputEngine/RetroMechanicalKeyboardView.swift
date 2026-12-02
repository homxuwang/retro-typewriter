import SwiftUI
import UIKit

/// Custom vintage English QWERTY mechanical keyboard mounted as a `UIInputView`
/// on `UITextView.inputView`, enabling instant switching to and from the iOS System Keyboard
/// without losing cursor position or document state.
@MainActor
final class RetroKeyboardInputView: UIInputView {
    private let hostingController: UIHostingController<RetroMechanicalKeyboardDeck>

    init(
        theme: TypewriterThemeManifest,
        onInsertText: @escaping (String) -> Void,
        onDeleteBackward: @escaping () -> Void,
        onReturn: @escaping () -> Void,
        onSwitchToSystemKeyboard: @escaping () -> Void,
        onDismissKeyboard: @escaping () -> Void
    ) {
        let deck = RetroMechanicalKeyboardDeck(
            theme: theme,
            onInsertText: onInsertText,
            onDeleteBackward: onDeleteBackward,
            onReturn: onReturn,
            onSwitchToSystemKeyboard: onSwitchToSystemKeyboard,
            onDismissKeyboard: onDismissKeyboard
        )
        self.hostingController = UIHostingController(rootView: deck)
        let height: CGFloat = UIDevice.current.userInterfaceIdiom == .pad ? 286 : 254
        super.init(frame: CGRect(x: 0, y: 0, width: UIScreen.main.bounds.width, height: height), inputViewStyle: .keyboard)
        allowsSelfSizing = true
        autoresizingMask = [.flexibleWidth]
        backgroundColor = UIColor(hex: theme.chassisSecondaryHex)

        hostingController.view.backgroundColor = .clear
        hostingController.view.translatesAutoresizingMaskIntoConstraints = false
        addSubview(hostingController.view)

        NSLayoutConstraint.activate([
            hostingController.view.leadingAnchor.constraint(equalTo: leadingAnchor),
            hostingController.view.trailingAnchor.constraint(equalTo: trailingAnchor),
            hostingController.view.topAnchor.constraint(equalTo: topAnchor),
            hostingController.view.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var intrinsicContentSize: CGSize {
        let height: CGFloat = UIDevice.current.userInterfaceIdiom == .pad ? 286 : 254
        return CGSize(width: UIView.noIntrinsicMetric, height: height)
    }
}

private enum MechanicalKeyboardLayer {
    case letters
    case numbers
    case symbols
}

private enum ShiftMode {
    case off
    case shifted
    case capsLock
}

private struct RetroMechanicalKeyboardDeck: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let theme: TypewriterThemeManifest
    let onInsertText: (String) -> Void
    let onDeleteBackward: () -> Void
    let onReturn: () -> Void
    let onSwitchToSystemKeyboard: () -> Void
    let onDismissKeyboard: () -> Void

    @State private var layer: MechanicalKeyboardLayer = .letters
    @State private var shiftMode: ShiftMode = .off
    @State private var lastShiftTapTime: Date = .distantPast
    @State private var repeatDeleteTask: Task<Void, Never>?

    private let row1Letters = ["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"]
    private let row2Letters = ["a", "s", "d", "f", "g", "h", "j", "k", "l"]
    private let row3Letters = ["z", "x", "c", "v", "b", "n", "m"]

    private let row1Numbers = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]
    private let row2Numbers = ["-", "/", ":", ";", "(", ")", "$", "&", "@", "\""]
    private let row3Numbers = [".", ",", "?", "!", "'", "—", "…"]

    private let row1Symbols = ["[", "]", "{", "}", "#", "%", "^", "*", "+", "="]
    private let row2Symbols = ["_", "\\", "|", "~", "<", ">", "€", "£", "¥", "•"]
    private let row3Symbols = [".", ",", "?", "!", "'", "`", "§"]

    var body: some View {
        VStack(spacing: 9) {
            // Row 1
            HStack(spacing: 5) {
                ForEach(currentRow1, id: \.self) { key in
                    characterKey(key)
                }
            }

            // Row 2
            HStack(spacing: 5) {
                if layer == .letters {
                    Spacer(minLength: 10)
                }
                ForEach(currentRow2, id: \.self) { key in
                    characterKey(key)
                }
                if layer == .letters {
                    Spacer(minLength: 10)
                }
            }

            // Row 3 (Shift/Symbols + keys + Repeat Backspace)
            HStack(spacing: 5) {
                leftModifierKey
                ForEach(currentRow3, id: \.self) { key in
                    characterKey(key)
                }
                backspaceKey
            }

            // Row 4 (123 + System Keyboard Switch + Spacebar + Return + Dismiss)
            HStack(spacing: 6) {
                layerSwitchKey
                systemKeyboardKey
                spaceKey
                returnKey
                dismissKey
            }
        }
        .padding(.horizontal, 6)
        .padding(.top, 10)
        .padding(.bottom, 12)
        .background(
            LinearGradient(
                colors: [
                    Color(hex: theme.chassisSecondaryHex),
                    Color(hex: theme.chassisPrimaryHex).opacity(0.95)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .onDisappear {
            repeatDeleteTask?.cancel()
        }
    }

    private var currentRow1: [String] {
        switch layer {
        case .letters: return row1Letters.map(applyCase)
        case .numbers: return row1Numbers
        case .symbols: return row1Symbols
        }
    }

    private var currentRow2: [String] {
        switch layer {
        case .letters: return row2Letters.map(applyCase)
        case .numbers: return row2Numbers
        case .symbols: return row2Symbols
        }
    }

    private var currentRow3: [String] {
        switch layer {
        case .letters: return row3Letters.map(applyCase)
        case .numbers: return row3Numbers
        case .symbols: return row3Symbols
        }
    }

    private func applyCase(_ key: String) -> String {
        shiftMode == .off ? key : key.uppercased()
    }

    private func characterKey(_ label: String) -> some View {
        VintageMechanicalKeycap(
            label: label,
            theme: theme,
            isCircular: theme.keycapStyle == .vintageRoundRing,
            isHighlighted: false,
            reduceMotion: reduceMotion
        ) {
            onInsertText(label)
            if shiftMode == .shifted {
                shiftMode = .off
            }
        }
    }

    private var leftModifierKey: some View {
        let label: String
        let highlighted: Bool
        switch layer {
        case .letters:
            label = shiftMode == .capsLock ? "⇪" : "⇧"
            highlighted = shiftMode != .off
        case .numbers:
            label = "#+="
            highlighted = false
        case .symbols:
            label = "123"
            highlighted = false
        }

        return VintageMechanicalKeycap(
            label: label,
            theme: theme,
            isCircular: false,
            isHighlighted: highlighted,
            minWidth: 44,
            reduceMotion: reduceMotion
        ) {
            switch layer {
            case .letters:
                let now = Date()
                if shiftMode == .shifted && now.timeIntervalSince(lastShiftTapTime) < 0.35 {
                    shiftMode = .capsLock
                } else if shiftMode == .off {
                    shiftMode = .shifted
                } else {
                    shiftMode = .off
                }
                lastShiftTapTime = now
            case .numbers:
                layer = .symbols
            case .symbols:
                layer = .numbers
            }
        }
    }

    private var backspaceKey: some View {
        BackspaceHoldKeycap(
            theme: theme,
            reduceMotion: reduceMotion,
            onSingleDelete: onDeleteBackward,
            onStartRepeat: {
                repeatDeleteTask?.cancel()
                repeatDeleteTask = Task {
                    try? await Task.sleep(nanoseconds: 340_000_000)
                    while !Task.isCancelled {
                        await MainActor.run { onDeleteBackward() }
                        try? await Task.sleep(nanoseconds: 78_000_000)
                    }
                }
            },
            onEndRepeat: {
                repeatDeleteTask?.cancel()
                repeatDeleteTask = nil
            }
        )
    }

    private var layerSwitchKey: some View {
        VintageMechanicalKeycap(
            label: layer == .letters ? "123" : "ABC",
            theme: theme,
            isCircular: false,
            isHighlighted: layer != .letters,
            minWidth: 48,
            reduceMotion: reduceMotion
        ) {
            layer = (layer == .letters) ? .numbers : .letters
        }
    }

    private var systemKeyboardKey: some View {
        VintageMechanicalKeycap(
            systemImage: "globe",
            theme: theme,
            isCircular: false,
            isHighlighted: false,
            minWidth: 44,
            reduceMotion: reduceMotion,
            action: onSwitchToSystemKeyboard
        )
        .accessibilityLabel(Text("editor.keyboard.system"))
    }

    private var spaceKey: some View {
        VintageMechanicalKeycap(
            label: "SPACE",
            theme: theme,
            isCircular: false,
            isHighlighted: false,
            expands: true,
            reduceMotion: reduceMotion
        ) {
            onInsertText(" ")
        }
    }

    private var returnKey: some View {
        VintageMechanicalKeycap(
            label: "RETURN",
            theme: theme,
            isCircular: false,
            isHighlighted: true,
            minWidth: 74,
            reduceMotion: reduceMotion,
            action: onReturn
        )
    }

    private var dismissKey: some View {
        VintageMechanicalKeycap(
            systemImage: "keyboard.chevron.compact.down",
            theme: theme,
            isCircular: false,
            isHighlighted: false,
            minWidth: 40,
            reduceMotion: reduceMotion,
            action: onDismissKeyboard
        )
    }
}

private struct VintageMechanicalKeycap: View {
    var label: String?
    var systemImage: String?
    let theme: TypewriterThemeManifest
    let isCircular: Bool
    let isHighlighted: Bool
    var minWidth: CGFloat = 28
    var expands: Bool = false
    let reduceMotion: Bool
    let action: () -> Void

    @State private var isPressed = false

    var body: some View {
        ZStack {
            keyShape
                .fill(isHighlighted ? Color(hex: theme.accentStripeHex) : Color(hex: theme.keycapFillHex))
                .overlay(
                    keyShape
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color(hex: theme.keycapRingHex).opacity(0.95),
                                    Color(hex: theme.keycapRingHex).opacity(0.45)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 1.5
                        )
                )
                .shadow(
                    color: Color.black.opacity(isPressed ? 0.14 : 0.42),
                    radius: isPressed ? 0.5 : 2.2,
                    x: 0,
                    y: isPressed ? 0.5 : 2.8
                )

            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Color(hex: theme.keycapLegendHex))
            } else if let label {
                Text(label)
                    .font(.system(size: label.count > 2 ? 11 : 16, weight: .medium, design: .monospaced))
                    .foregroundStyle(Color(hex: theme.keycapLegendHex))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
        .frame(minWidth: minWidth, maxWidth: expands ? .infinity : 44, minHeight: 42, maxHeight: 44)
        .offset(y: isPressed && !reduceMotion ? 2.4 : 0)
        .scaleEffect(isPressed && !reduceMotion ? 0.96 : 1.0)
        .animation(DesignTokens.Motion.keyPress(reduceMotion: reduceMotion), value: isPressed)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if !isPressed {
                        isPressed = true
                        action()
                    }
                }
                .onEnded { _ in
                    isPressed = false
                }
        )
    }

    private var keyShape: AnyShape {
        if isCircular {
            AnyShape(Circle())
        } else {
            AnyShape(RoundedRectangle(cornerRadius: DesignTokens.Radii.keycap, style: .continuous))
        }
    }
}

private struct BackspaceHoldKeycap: View {
    let theme: TypewriterThemeManifest
    let reduceMotion: Bool
    let onSingleDelete: () -> Void
    let onStartRepeat: () -> Void
    let onEndRepeat: () -> Void

    @State private var isPressed = false

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: DesignTokens.Radii.keycap, style: .continuous)
                .fill(Color(hex: theme.keycapFillHex))
                .overlay(
                    RoundedRectangle(cornerRadius: DesignTokens.Radii.keycap, style: .continuous)
                        .stroke(Color(hex: theme.keycapRingHex).opacity(0.75), lineWidth: 1.4)
                )
                .shadow(
                    color: Color.black.opacity(isPressed ? 0.14 : 0.40),
                    radius: isPressed ? 0.5 : 2.2,
                    y: isPressed ? 0.5 : 2.8
                )

            Image(systemName: "delete.left")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Color(hex: theme.keycapLegendHex))
        }
        .frame(minWidth: 44, maxWidth: 52, minHeight: 42, maxHeight: 44)
        .offset(y: isPressed && !reduceMotion ? 2.4 : 0)
        .animation(DesignTokens.Motion.keyPress(reduceMotion: reduceMotion), value: isPressed)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if !isPressed {
                        isPressed = true
                        onSingleDelete()
                        onStartRepeat()
                    }
                }
                .onEnded { _ in
                    isPressed = false
                    onEndRepeat()
                }
        )
        .accessibilityLabel(Text("Delete"))
    }
}

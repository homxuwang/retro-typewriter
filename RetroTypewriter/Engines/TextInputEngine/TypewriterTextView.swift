import CoreText
import SwiftUI
import UIKit

/// Weakly-bound imperative command bridge so external mechanical controls
/// (e.g., tapping the Carriage Return lever or dismissing the keyboard) can mutate
/// the authoritative `UITextView` cleanly.
@MainActor
final class TypewriterTextController {
    fileprivate weak var textView: InkBackedTypewriterTextView?

    func insertCarriageReturn() {
        guard let textView else { return }
        if !textView.isFirstResponder {
            textView.becomeFirstResponder()
        }
        textView.insertText("\n")
    }

    func focusEditor() {
        textView?.becomeFirstResponder()
    }

    func dismissKeyboard() {
        textView?.resignFirstResponder()
    }
}

/// Authoritative `UITextView` SwiftUI bridge that preserves full native iOS IME (Chinese Pinyin,
/// Kana, Hangul), external hardware keyboards, selection, undo/redo, and copy/paste,
/// while rendering pixel-locked deterministic ink via `InkOverlayView`.
struct TypewriterTextView: UIViewRepresentable {
    @Binding var text: String
    let renderSeed: UInt64
    let typewriterTheme: TypewriterThemeManifest
    let inkTheme: InkThemeManifest
    let fontScheme: FontSchemeManifest
    let keyboardMode: KeyboardMode
    let realisticModeEnabled: Bool
    let controller: TypewriterTextController
    let onInputEvents: ([TypewriterInputEvent]) -> Void
    let onRequestSystemKeyboard: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> InkBackedTypewriterTextView {
        let textView = InkBackedTypewriterTextView()
        textView.delegate = context.coordinator
        textView.backgroundColor = .clear
        textView.isScrollEnabled = true
        textView.alwaysBounceVertical = true
        textView.keyboardDismissMode = .interactive
        textView.autocorrectionType = .default
        textView.smartQuotesType = .no
        textView.smartDashesType = .no
        textView.textContainerInset = UIEdgeInsets(top: 26, left: 26, bottom: 140, right: 26)
        textView.textContainer.lineFragmentPadding = 0

        controller.textView = textView
        context.coordinator.configure(textView: textView, with: self, forceReloadText: true)
        return textView
    }

    func updateUIView(_ textView: InkBackedTypewriterTextView, context: Context) {
        context.coordinator.parent = self
        controller.textView = textView
        context.coordinator.configure(textView: textView, with: self, forceReloadText: false)
    }

    // MARK: - Coordinator

    @MainActor
    final class Coordinator: NSObject, UITextViewDelegate {
        var parent: TypewriterTextView
        private var lastCommittedText: String
        private var currentKeyboardMode: KeyboardMode?
        private var currentTypewriterID: String?
        private var currentInkID: String?
        private var currentFontID: String?
        private var currentRenderSeed: UInt64?
        private var isApplyingProgrammaticUpdate = false

        init(parent: TypewriterTextView) {
            self.parent = parent
            self.lastCommittedText = parent.text
            super.init()
        }

        func configure(
            textView: InkBackedTypewriterTextView,
            with config: TypewriterTextView,
            forceReloadText: Bool
        ) {
            let inkUIColor = UIColor(hex: config.inkTheme.hexColor)
            textView.tintColor = inkUIColor

            let font = FontSchemeResolver.resolveFont(for: config.fontScheme)
            let paragraphStyle = FontSchemeResolver.paragraphStyle(for: config.fontScheme)

            // Committed text is rendered by InkOverlayView; UITextView keeps transparent foreground
            // for committed characters so selection highlight & caret stay pixel-aligned without doubling.
            textView.typingAttributes = [
                .font: font,
                .paragraphStyle: paragraphStyle,
                .foregroundColor: UIColor.clear
            ]
            // Marked IME composition text (e.g. Chinese Pinyin) stays natively visible with underline.
            textView.markedTextStyle = [
                .font: font,
                .paragraphStyle: paragraphStyle,
                .foregroundColor: inkUIColor.withAlphaComponent(0.76),
                .underlineStyle: NSUnderlineStyle.single.rawValue,
                .underlineColor: inkUIColor.withAlphaComponent(0.55)
            ]

            let styleChanged = currentInkID != config.inkTheme.id
                || currentFontID != config.fontScheme.id
                || currentRenderSeed != config.renderSeed

            let textExternallyChanged = textView.markedTextRange == nil && textView.text != config.text

            if forceReloadText || styleChanged || textExternallyChanged {
                isApplyingProgrammaticUpdate = true
                let savedSelection = textView.selectedRange
                let attr = InkRenderEngine.makeAttributedString(
                    text: config.text,
                    fontScheme: config.fontScheme,
                    inkTheme: config.inkTheme,
                    foregroundColor: .clear
                )
                textView.attributedText = attr
                if savedSelection.location <= (config.text as NSString).length {
                    let clampedLength = min(savedSelection.length, (config.text as NSString).length - savedSelection.location)
                    textView.selectedRange = NSRange(location: savedSelection.location, length: clampedLength)
                }
                lastCommittedText = config.text
                isApplyingProgrammaticUpdate = false
            }

            currentInkID = config.inkTheme.id
            currentFontID = config.fontScheme.id
            currentRenderSeed = config.renderSeed

            textView.updateInkOverlay(
                inkTheme: config.inkTheme,
                fontScheme: config.fontScheme,
                renderSeed: config.renderSeed
            )

            // Swap between System Keyboard and Retro Mechanical English Keyboard cleanly.
            if currentKeyboardMode != config.keyboardMode || currentTypewriterID != config.typewriterTheme.id {
                currentKeyboardMode = config.keyboardMode
                currentTypewriterID = config.typewriterTheme.id

                switch config.keyboardMode {
                case .system:
                    textView.inputView = nil
                case .retroMechanical:
                    textView.inputView = RetroKeyboardInputView(
                        theme: config.typewriterTheme,
                        onInsertText: { [weak textView] inserted in
                            textView?.insertText(inserted)
                        },
                        onDeleteBackward: { [weak textView] in
                            guard let textView else { return }
                            if self.parent.realisticModeEnabled {
                                self.applyRealisticStrikeThroughBackspace(on: textView)
                            } else {
                                textView.deleteBackward()
                            }
                        },
                        onReturn: { [weak textView] in
                            textView?.insertText("\n")
                        },
                        onSwitchToSystemKeyboard: { [weak self] in
                            self?.parent.onRequestSystemKeyboard()
                        },
                        onDismissKeyboard: { [weak textView] in
                            textView?.resignFirstResponder()
                        }
                    )
                }

                if textView.isFirstResponder {
                    textView.reloadInputViews()
                }
            }
        }

        func textView(
            _ textView: UITextView,
            shouldChangeTextIn range: NSRange,
            replacementText text: String
        ) -> Bool {
            // Never interfere with active IME composition.
            guard textView.markedTextRange == nil else { return true }

            // Realistic Typewriter Mode: single backspace strikes through previous letter instead of erasing.
            if parent.realisticModeEnabled && text.isEmpty && range.length == 1 {
                applyRealisticStrikeThroughBackspace(on: textView, targetRange: range)
                return false
            }
            return true
        }

        func textViewDidChange(_ textView: UITextView) {
            guard !isApplyingProgrammaticUpdate else { return }
            guard let inkTextView = textView as? InkBackedTypewriterTextView else { return }

            let hasMarkedText = textView.markedTextRange != nil
            let latestText = textView.text ?? ""

            // Keep overlay synced immediately so typed glyphs appear on the very next frame.
            inkTextView.refreshInkOverlayLayoutAndRedraw()

            guard !hasMarkedText else {
                // Suppress keystrike events while Pinyin/Kana candidates are still being composed.
                return
            }

            let events = TextDiffAnalyzer.analyze(
                previousText: lastCommittedText,
                newText: latestText,
                hasMarkedText: false,
                caretUTF16Location: textView.selectedRange.location
            )

            lastCommittedText = latestText
            if parent.text != latestText {
                parent.text = latestText
            }
            if !events.isEmpty {
                parent.onInputEvents(events)
            }
        }

        func textViewDidChangeSelection(_ textView: UITextView) {
            (textView as? InkBackedTypewriterTextView)?.refreshInkOverlayLayoutAndRedraw()
        }

        func scrollViewDidScroll(_ scrollView: UIScrollView) {
            (scrollView as? InkBackedTypewriterTextView)?.refreshInkOverlayLayoutAndRedraw()
        }

        private func applyRealisticStrikeThroughBackspace(
            on textView: UITextView,
            targetRange: NSRange? = nil
        ) {
            let currentText = (textView.text ?? "") as NSString
            let range: NSRange
            if let targetRange {
                range = targetRange
            } else {
                let cursor = textView.selectedRange.location
                guard cursor > 0 else { return }
                range = currentText.rangeOfComposedCharacterSequence(at: cursor - 1)
            }

            guard range.location != NSNotFound,
                  range.location + range.length <= currentText.length else { return }

            let targetSubstring = currentText.substring(with: range)
            // Skip newlines or already struck-through characters; step cursor left cleanly.
            if targetSubstring == "\n" || targetSubstring.contains("\u{0336}") {
                textView.selectedRange = NSRange(location: range.location, length: 0)
                parent.onInputEvents([.backspace(column: TextDiffAnalyzer.currentLineColumn(in: textView.text ?? "", caretUTF16Location: range.location))])
                return
            }

            let struck = targetSubstring + "\u{0336}"
            let updated = currentText.replacingCharacters(in: range, with: struck)
            isApplyingProgrammaticUpdate = true
            let attr = InkRenderEngine.makeAttributedString(
                text: updated,
                fontScheme: parent.fontScheme,
                inkTheme: parent.inkTheme,
                foregroundColor: .clear
            )
            textView.attributedText = attr
            textView.selectedRange = NSRange(location: range.location, length: 0)
            lastCommittedText = updated
            parent.text = updated
            isApplyingProgrammaticUpdate = false

            (textView as? InkBackedTypewriterTextView)?.refreshInkOverlayLayoutAndRedraw()
            parent.onInputEvents([.keyStrike(character: "X", column: TextDiffAnalyzer.currentLineColumn(in: updated, caretUTF16Location: range.location))])
        }
    }
}

// MARK: - Ink-Backed UITextView (TextKit 1 Pixel-Locked Line Overlay)

/// Uses explicit TextKit 1 (`usingTextLayoutManager: false`) so `NSLayoutManager` line fragment
/// coordinates and baselines lock to 0.0px parity with `InkOverlayView` across iOS 17+.
final class InkBackedTypewriterTextView: UITextView {
    private let inkOverlay = InkOverlayView()

    convenience init() {
        let textStorage = NSTextStorage()
        let layoutManager = NSLayoutManager()
        let textContainer = NSTextContainer(size: CGSize(width: 0, height: CGFloat.greatestFiniteMagnitude))
        textContainer.widthTracksTextView = true
        layoutManager.addTextContainer(textContainer)
        textStorage.addLayoutManager(layoutManager)
        self.init(frame: .zero, textContainer: textContainer)
    }

    override init(frame: CGRect, textContainer: NSTextContainer?) {
        super.init(frame: frame, textContainer: textContainer)
        setupInkOverlay()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupInkOverlay() {
        inkOverlay.isUserInteractionEnabled = false
        inkOverlay.backgroundColor = .clear
        inkOverlay.contentMode = .redraw
        inkOverlay.hostTextView = self
        insertSubview(inkOverlay, at: 0)
    }

    func updateInkOverlay(
        inkTheme: InkThemeManifest,
        fontScheme: FontSchemeManifest,
        renderSeed: UInt64
    ) {
        inkOverlay.inkTheme = inkTheme
        inkOverlay.fontScheme = fontScheme
        inkOverlay.renderSeed = renderSeed
        refreshInkOverlayLayoutAndRedraw()
    }

    func refreshInkOverlayLayoutAndRedraw() {
        let targetWidth = max(bounds.width, contentSize.width)
        let targetHeight = max(bounds.height, contentSize.height + 160)
        let targetFrame = CGRect(x: 0, y: 0, width: targetWidth, height: targetHeight)
        if inkOverlay.frame != targetFrame {
            inkOverlay.frame = targetFrame
        }
        inkOverlay.setNeedsDisplay(bounds)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        refreshInkOverlayLayoutAndRedraw()
    }
}

private final class InkOverlayView: UIView {
    weak var hostTextView: InkBackedTypewriterTextView?
    var inkTheme: InkThemeManifest?
    var fontScheme: FontSchemeManifest?
    var renderSeed: UInt64 = 1

    override func draw(_ rect: CGRect) {
        guard let textView = hostTextView,
              let inkTheme,
              let fontScheme,
              let context = UIGraphicsGetCurrentContext() else {
            return
        }

        let fullText = textView.text ?? ""
        guard !fullText.isEmpty else { return }

        let nsText = fullText as NSString
        let layoutManager = textView.layoutManager
        let textContainer = textView.textContainer
        layoutManager.ensureLayout(for: textContainer)

        let originOffset = CGPoint(x: textView.textContainerInset.left, y: textView.textContainerInset.top)

        // Compute active IME marked range (if any) so overlay skips it while UITextView renders it natively.
        var markedNSRange: NSRange?
        if let marked = textView.markedTextRange {
            let start = textView.offset(from: textView.beginningOfDocument, to: marked.start)
            let length = textView.offset(from: marked.start, to: marked.end)
            if start >= 0 && length > 0 {
                markedNSRange = NSRange(location: start, length: length)
            }
        }

        // Viewport culling: only enumerate lines overlapping the visible/dirty rect (+ vertical buffer).
        let containerVisibleRect = CGRect(
            x: 0,
            y: max(0, rect.minY - originOffset.y - 60),
            width: max(1, textContainer.size.width),
            height: rect.height + 120
        )
        let visibleGlyphRange = layoutManager.glyphRange(forBoundingRect: containerVisibleRect, in: textContainer)
        guard visibleGlyphRange.length > 0 else { return }

        let font = FontSchemeResolver.resolveFont(for: fontScheme)
        let inkColor = UIColor(hex: inkTheme.hexColor)
        let paragraph = FontSchemeResolver.paragraphStyle(for: fontScheme)
        let lineAttributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: inkColor,
            .paragraphStyle: paragraph
        ]

        layoutManager.enumerateLineFragments(forGlyphRange: visibleGlyphRange) { lineRect, usedRect, _, glyphRange, _ in
            let charRange = layoutManager.characterRange(forGlyphRange: glyphRange, actualGlyphRange: nil)
            guard charRange.location != NSNotFound,
                  charRange.length > 0,
                  charRange.location + charRange.length <= nsText.length else {
                return
            }

            let lineString = nsText.substring(with: charRange)
            let attributedLine = NSAttributedString(string: lineString, attributes: lineAttributes)
            let ctLine = CTLineCreateWithAttributedString(attributedLine)

            let firstGlyphLocation = layoutManager.location(forGlyphAt: glyphRange.location)
            let baselineOrigin = CGPoint(
                x: originOffset.x + usedRect.minX,
                y: originOffset.y + lineRect.minY + firstGlyphLocation.y
            )

            InkRenderEngine.drawDeterministicLine(
                ctLine,
                in: context,
                baselineOrigin: baselineOrigin,
                utf16LineStart: charRange.location,
                sourceNSString: nsText,
                inkTheme: inkTheme,
                renderSeed: self.renderSeed,
                scale: 1.0,
                excludedRange: markedNSRange
            )
        }
    }
}

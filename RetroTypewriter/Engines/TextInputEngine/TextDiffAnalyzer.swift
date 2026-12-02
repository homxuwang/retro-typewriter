import Foundation

/// High-level mechanical feedback events derived from authoritative text mutations.
enum TypewriterInputEvent: Equatable, Sendable {
    case keyStrike(character: Character?, column: Int)
    case space(column: Int)
    case backspace(column: Int)
    case carriageReturn
    case marginBell
    case batchPaste(characterCount: Int)
}

/// Pure, unit-testable analyzer translating text diffs into non-blocking mechanical events.
/// Enforces IME safety (`hasMarkedText == true` emits zero events) and paste batch throttling.
enum TextDiffAnalyzer {
    /// Maximum characters in a single edit before switching to batch paste handling.
    static let batchPasteThreshold: Int = 4
    /// Default column count where vintage margin bell rings (e.g., ~36–40 chars on mobile paper).
    static let defaultMarginBellColumn: Int = 34

    static func analyze(
        previousText: String,
        newText: String,
        hasMarkedText: Bool,
        caretUTF16Location: Int? = nil,
        marginBellColumn: Int = defaultMarginBellColumn
    ) -> [TypewriterInputEvent] {
        // Critical CJK IME safety rule: never emit key strikes or sounds during Pinyin/Kana composition.
        guard !hasMarkedText else { return [] }
        guard previousText != newText else { return [] }

        let oldCount = previousText.count
        let newCount = newText.count
        let delta = newCount - oldCount
        let column = currentLineColumn(in: newText, caretUTF16Location: caretUTF16Location)

        if delta < 0 {
            if abs(delta) > batchPasteThreshold {
                return [.batchPaste(characterCount: abs(delta))]
            }
            return [.backspace(column: column)]
        }

        if delta > batchPasteThreshold {
            return [.batchPaste(characterCount: delta)]
        }

        // Handle 1..4 newly committed characters (single Latin keystroke or short CJK word commit).
        let insertedChar = recentlyInsertedCharacter(in: newText, caretUTF16Location: caretUTF16Location)
        var events: [TypewriterInputEvent] = []

        if insertedChar == "\n" || insertedChar == "\r" {
            events.append(.carriageReturn)
            return events
        }

        if insertedChar == " " || insertedChar == "\u{3000}" {
            events.append(.space(column: column))
        } else {
            events.append(.keyStrike(character: insertedChar, column: column))
        }

        // Trigger authentic margin bell once when crossing the margin column on the active line.
        let previousColumn = currentLineColumn(
            in: previousText,
            caretUTF16Location: caretUTF16Location.map { max(0, $0 - max(1, delta)) }
        )
        if previousColumn < marginBellColumn && column >= marginBellColumn {
            events.append(.marginBell)
        }

        return events
    }

    static func currentLineColumn(in text: String, caretUTF16Location: Int?) -> Int {
        let nsText = text as NSString
        let clampedLocation = min(max(0, caretUTF16Location ?? nsText.length), nsText.length)
        let prefix = nsText.substring(to: clampedLocation)
        if let lastNewline = prefix.lastIndex(of: "\n") {
            let afterNewline = prefix.index(after: lastNewline)
            return prefix[afterNewline...].count
        }
        return prefix.count
    }

    private static func recentlyInsertedCharacter(in text: String, caretUTF16Location: Int?) -> Character? {
        guard !text.isEmpty else { return nil }
        guard let utf16Loc = caretUTF16Location else { return text.last }

        let clamped = min(max(1, utf16Loc), text.utf16.count)
        let utf16Index = text.utf16.index(text.utf16.startIndex, offsetBy: clamped)
        guard let scalarEnd = utf16Index.samePosition(in: text),
              scalarEnd > text.startIndex else {
            return text.last
        }
        let prevIndex = text.index(before: scalarEnd)
        return text[prevIndex]
    }
}

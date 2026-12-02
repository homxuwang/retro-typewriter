import XCTest
@testable import RetroTypewriter

final class TextDiffAnalyzerTests: XCTestCase {
    func testMarkedTextCompositionEmitsNoEvents() {
        // Simulates Chinese Pinyin composition ("jin tian") before candidate confirmation.
        let events = TextDiffAnalyzer.analyze(
            previousText: "你好",
            newText: "你好jin tian",
            hasMarkedText: true,
            caretUTF16Location: 10
        )
        XCTAssertTrue(events.isEmpty, "Marked IME composition must never trigger strike animations or sounds.")
    }

    func testSingleKeystrokeEmitsKeyStrike() {
        let events = TextDiffAnalyzer.analyze(
            previousText: "Hell",
            newText: "Hello",
            hasMarkedText: false,
            caretUTF16Location: 5
        )
        XCTAssertEqual(events, [.keyStrike(character: "o", column: 5)])
    }

    func testChineseWordCommitCoalescesToSingleStrike() {
        let events = TextDiffAnalyzer.analyze(
            previousText: "今天",
            newText: "今天天气",
            hasMarkedText: false,
            caretUTF16Location: 4
        )
        XCTAssertEqual(events, [.keyStrike(character: "气", column: 4)])
    }

    func testLargePasteEmitsBatchPasteInsteadOfStrikeStorm() {
        let pasted = String(repeating: "Retro typewriter slow living. ", count: 20)
        let events = TextDiffAnalyzer.analyze(
            previousText: "",
            newText: pasted,
            hasMarkedText: false,
            caretUTF16Location: pasted.utf16.count
        )
        XCTAssertEqual(events, [.batchPaste(characterCount: pasted.count)])
    }

    func testSpaceAndCarriageReturnAndBackspaceEvents() {
        let spaceEvents = TextDiffAnalyzer.analyze(
            previousText: "Hi",
            newText: "Hi ",
            hasMarkedText: false,
            caretUTF16Location: 3
        )
        XCTAssertEqual(spaceEvents, [.space(column: 3)])

        let returnEvents = TextDiffAnalyzer.analyze(
            previousText: "Hi ",
            newText: "Hi \n",
            hasMarkedText: false,
            caretUTF16Location: 4
        )
        XCTAssertEqual(returnEvents, [.carriageReturn])

        let backspaceEvents = TextDiffAnalyzer.analyze(
            previousText: "Hello",
            newText: "Hell",
            hasMarkedText: false,
            caretUTF16Location: 4
        )
        XCTAssertEqual(backspaceEvents, [.backspace(column: 4)])
    }

    func testMarginBellTriggersOnceWhenCrossingThreshold() {
        let prefix = String(repeating: "a", count: 33)
        let events = TextDiffAnalyzer.analyze(
            previousText: prefix,
            newText: prefix + "b",
            hasMarkedText: false,
            caretUTF16Location: 34,
            marginBellColumn: 34
        )
        XCTAssertEqual(events, [.keyStrike(character: "b", column: 34), .marginBell])

        // Next character past margin does not keep ringing bell repeatedly.
        let afterEvents = TextDiffAnalyzer.analyze(
            previousText: prefix + "b",
            newText: prefix + "bc",
            hasMarkedText: false,
            caretUTF16Location: 35,
            marginBellColumn: 34
        )
        XCTAssertEqual(afterEvents, [.keyStrike(character: "c", column: 35)])
    }
}

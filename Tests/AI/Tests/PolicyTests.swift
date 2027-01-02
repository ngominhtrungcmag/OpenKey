import XCTest
@testable import OpenKeyAI

final class PolicyTests: XCTestCase {
    @MainActor
    func testDefaultOffAndExplicitAppOptIn() async {
        let ai = OpenKeyAI.shared
        let items = ai.menu().items
        XCTAssertEqual(items.first?.state, .on)
        let choices = items.compactMap { item -> String? in
            guard let id = item.representedObject as? String else { return nil }
            XCTAssertEqual(item.state, .off)
            return id
        }
        XCTAssertEqual(Set(choices), ["com.apple.TextEdit", "com.vng.zalo"])
        let statusItem = items.last
        XCTAssertEqual(statusItem?.title, OpenKeyAIMenuState.off.statusTitle)
        XCTAssertEqual(statusItem?.isEnabled, false)
        XCTAssertNil(statusItem?.action)
        XCTAssertFalse(ai.watchesActivity)
        XCTAssertFalse(ai.acceptsTypingTarget(ProcessInfo.processInfo.processIdentifier))
        XCTAssertFalse(ai.hasTypingSuggestion)
    }

    func testMenuExplainsBlockedActionsWithoutRequestingContent() {
        let both: Set<OpenKeyAIEditor> = [.textEdit, .zalo]
        for mode in 0...4 {
            let blocked = OpenKeyAIMenuState.resolve(mode: mode, secureInput: true,
                                                      editor: .textEdit, optedIn: both, presentationOpen: false)
            XCTAssertEqual(blocked, mode == 0 ? .off : .secureInput)
            XCTAssertNotNil(blocked.statusTitle)
        }
        XCTAssertEqual(OpenKeyAIMenuState.resolve(mode: 1, secureInput: false, editor: nil,
                                                  optedIn: both, presentationOpen: false), .unsupportedEditor)
        XCTAssertEqual(OpenKeyAIMenuState.resolve(mode: 2, secureInput: false, editor: .zalo,
                                                  optedIn: [.textEdit], presentationOpen: false), .needsOptIn(.zalo))
        XCTAssertEqual(OpenKeyAIMenuState.resolve(mode: 3, secureInput: false, editor: .textEdit,
                                                  optedIn: both, presentationOpen: true), .presenting)
        for mode in 1...4 {
            let ready = OpenKeyAIMenuState.resolve(mode: mode, secureInput: false, editor: .textEdit,
                                                   optedIn: both, presentationOpen: false)
            XCTAssertEqual(ready, .ready)
            XCTAssertNil(ready.statusTitle)
        }
    }

    func testRejectsTechnicalTextAndUnfinishedWords() {
        XCTAssertFalse(OpenKeyAI.accepts("", previousWord: false))
        for token in ["a+b@host.vn", "report.pdf", "https://example.com", "/tmp/notes",
                      "foo_bar", "C++", "a=b", "123", "👋", "a\u{200B}b", "a\u{202E}b"] {
            XCTAssertFalse(OpenKeyAI.accepts(token, previousWord: false), token)
            XCTAssertNil(OpenKeyAI.context("Tôi gõ \(token) ", truncated: false), token)
        }
        XCTAssertFalse(OpenKeyAI.accepts("dòng\nsau", previousWord: false))
        XCTAssertFalse(OpenKeyAI.accepts("Tôi dang", previousWord: true))
        XCTAssertTrue(OpenKeyAI.accepts("Tôi dang", previousWord: false))
        XCTAssertEqual(OpenKeyAI.context("ample.com Tôi gõ ", truncated: true), "Tôi gõ ")
        XCTAssertNil(OpenKeyAI.context(String(repeating: "a", count: 120), truncated: true))
    }

    @MainActor
    func testSuggestionScopeAndUTF16() async {
        let text = "To\u{302}i  abngwf deployứ! "
        let words = text.split(separator: " ")
        let lastWord = OpenKeyAI.knownEdits(words, lastOnly: true)
        let allWords = OpenKeyAI.knownEdits(words, lastOnly: false)
        XCTAssertEqual(lastWord, [2: "deploy"])
        XCTAssertEqual(allWords, [1: "bằng", 2: "deploy"])
        let narrow = await OpenKeyAI.correctedPhrase(text, edits: allWords, lastOnly: true)
        let broad = await OpenKeyAI.correctedPhrase(text, edits: allWords, lastOnly: false)
        XCTAssertTrue(narrow?.utf16.elementsEqual("To\u{302}i  abngwf deploy! ".utf16) == true)
        XCTAssertTrue(broad?.utf16.elementsEqual("To\u{302}i  bằng deploy! ".utf16) == true)
    }

    @MainActor
    func testInvalidEditsAreIgnored() async {
        for (index, replacement) in [(-1, "đang"), (0, "Tôi"), (2, "đang"), (Int.max, "đang"),
                                     (1, "dang"), (1, "đang!"), (1, "đang\n"), (1, "đang1"),
                                     (1, "\u{0301}đang"), (1, String(repeating: "á", count: 41))] {
            let output = await OpenKeyAI.correctedPhrase("Tôi dang ", edits: [index: replacement], lastOnly: true)
            XCTAssertNil(output, "Invalid edit at index \(index) with \(replacement.debugDescription)")
        }
    }
}

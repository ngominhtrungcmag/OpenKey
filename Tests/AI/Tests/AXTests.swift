import AppKit
import XCTest
@testable import OpenKeyAI

// AX handles are opaque identities. All queries go through the injected callbacks.
private final class EditorFixture {
    let pid: pid_t = 57301
    let field = AXUIElementCreateApplication(57302)
    let otherField = AXUIElementCreateApplication(57303)
    let window = AXUIElementCreateApplication(57304)
    let parent = AXUIElementCreateApplication(57305)
    let leaf = AXUIElementCreateApplication(57306)
    var text = "To\u{302}i deployứ "
    var range = CFRange(location: 0, length: 0)
    var role = kAXTextAreaRole
    var subrole: (AXError, CFTypeRef?) = (.attributeUnsupported, nil)
    var document: (AXError, CFTypeRef?) = (.success, "file:///tmp/OpenKeyFixture.txt" as CFString)
    var domIdentifier = "richInput"
    var pidMatches = true
    var timeoutWorks = true
    var current = true
    var focused = true
    var switchField = false
    var afterRange: () -> Void = {}
    var afterRead: () -> Void = {}
    var reads = 0
    var lastReadLength = 0

    init() { range.location = text.utf16.count }

    func capture(_ typing: Bool, editor: OpenKeyAIEditor = .textEdit,
                 matching: OpenKeyAIAX.Selection? = nil) -> OpenKeyAIAX.Selection? {
        var ax = OpenKeyAIAX()
        ax.pid = { _ in self.pidMatches ? self.pid : self.pid + 1 }
        ax.setTimeout = { _ in self.timeoutWorks }
        ax.attribute = attribute
        ax.parameterized = { _, name, argument in
            XCTAssertEqual(name, kAXStringForRangeParameterizedAttribute)
            self.reads += 1
            var requested = CFRange()
            guard AXValueGetValue(argument as! AXValue, .cfRange, &requested),
                  requested.location + requested.length <= self.text.utf16.count else { return nil }
            self.lastReadLength = requested.length
            let result = (self.text as NSString).substring(
                with: NSRange(location: requested.location, length: requested.length)
            )
            self.afterRead()
            return result as CFString
        }
        return ax.capture(editor: editor, pid: pid, previousWord: typing, matching: matching) { self.current }
    }

    private func attribute(_ element: AXUIElement, _ name: String) -> (AXError, CFTypeRef?) {
        switch name {
        case kAXFocusedUIElementAttribute: return (.success, switchField ? otherField : field)
        case kAXFocusedAttribute: return (.success, focused ? kCFBooleanTrue : kCFBooleanFalse)
        case "AXDOMIdentifier": return (.success, domIdentifier as CFString)
        case kAXChildrenAttribute: return (.success, [leaf] as CFArray)
        case kAXRoleAttribute:
            if CFEqual(element, leaf) { return (.success, kAXStaticTextRole as CFString) }
            if CFEqual(element, window) { return (.success, kAXWindowRole as CFString) }
            if CFEqual(element, parent) { return (.success, kAXScrollAreaRole as CFString) }
            return (.success, role as CFString)
        case kAXSubroleAttribute:
            if CFEqual(element, window) { return (.success, kAXStandardWindowSubrole as CFString) }
            return subrole
        case kAXFocusedWindowAttribute, kAXTopLevelUIElementAttribute: return (.success, window)
        case kAXDocumentAttribute: return document
        case kAXParentAttribute: return (.success, parent)
        case kAXSelectedTextRangeAttribute:
            let value = AXValueCreate(.cfRange, &range)
            afterRange()
            return (.success, value)
        default: return (.attributeUnsupported, nil)
        }
    }
}

final class AXTests: XCTestCase {
    func testRejectedContextsMakeZeroTextReads() {
        let cases: [(String, (EditorFixture) -> Void)] = [
            ("secure", { $0.subrole = (.success, kAXSecureTextFieldSubrole as CFString) }),
            ("ambiguous subrole", { $0.subrole = (.success, nil) }),
            ("failed subrole", { $0.subrole = (.cannotComplete, nil) }),
            ("generic field", { $0.role = kAXTextFieldRole }),
            ("unsaved document", { $0.document = (.noValue, nil) }),
            ("nonfile document", { $0.document = (.success, "https://example.com" as CFString) }),
            ("PID mismatch", { $0.pidMatches = false }),
            ("AX timeout setup failure", { $0.timeoutWorks = false }),
            ("request cancelled or app ineligible", { $0.current = false }),
            ("unfocused", { $0.focused = false }),
            ("invalid range", { $0.range.location = -1 })
        ]
        for typing in [false, true] {
            for (name, configure) in cases {
                let fixture = EditorFixture()
                if !typing { fixture.range = CFRange(location: 0, length: fixture.text.utf16.count) }
                configure(fixture)
                XCTAssertNil(fixture.capture(typing), name)
                XCTAssertEqual(fixture.reads, 0, name)
            }
        }
    }

    func testFocusAndCancellationRecheckedBeforeRead() {
        for typing in [false, true] {
            let fixture = EditorFixture()
            if !typing { fixture.range = CFRange(location: 0, length: fixture.text.utf16.count) }
            fixture.afterRange = { [unowned fixture] in fixture.switchField = true }
            XCTAssertNil(fixture.capture(typing))
            fixture.switchField = false
            fixture.afterRange = { [unowned fixture] in fixture.current = false }
            XCTAssertNil(fixture.capture(typing))
            XCTAssertEqual(fixture.reads, 0)
        }
    }

    func testRejectsStaleCaptureWhenTypingResumes() throws {
        let fixture = EditorFixture()
        let original = fixture.text
        let snapshot = try XCTUnwrap(fixture.capture(true))
        XCTAssertTrue(snapshot.text.utf16.elementsEqual(original.utf16))
        XCTAssertNotNil(fixture.capture(true, matching: snapshot))

        fixture.text = "To\u{302}i deployà "
        XCTAssertNil(fixture.capture(true, matching: snapshot))
        XCTAssertEqual(fixture.text, "To\u{302}i deployà ")
        XCTAssertEqual(fixture.range.location, snapshot.caretRange.location)

        let readCount = fixture.reads
        fixture.range.location -= 1
        XCTAssertNil(fixture.capture(true, matching: snapshot))
        fixture.range.location += 1
        fixture.switchField = true
        XCTAssertNil(fixture.capture(true, matching: snapshot))
        XCTAssertEqual(fixture.reads, readCount)

        fixture.switchField = false
        fixture.text = original
        fixture.afterRead = { [unowned fixture] in fixture.current = false }
        XCTAssertNil(fixture.capture(true, matching: snapshot))
        XCTAssertEqual(fixture.range.location, snapshot.caretRange.location)
        XCTAssertTrue(fixture.text.utf16.elementsEqual(original.utf16))
    }

    func testManualResultIsDiscardedWhenSelectionChanges() throws {
        let fixture = EditorFixture()
        fixture.range = CFRange(location: 0, length: fixture.text.utf16.count)
        let snapshot = try XCTUnwrap(fixture.capture(false))
        let previousReads = fixture.reads
        fixture.range.length -= 1
        XCTAssertNil(fixture.capture(false, matching: snapshot))
        XCTAssertEqual(fixture.reads, previousReads)
        XCTAssertEqual(fixture.range.length, snapshot.caretRange.length - 1)
        XCTAssertTrue(fixture.text.utf16.elementsEqual(snapshot.text.utf16))
    }

    func testManualSelectionBoundAndZaloIdentity() {
        let fixture = EditorFixture()
        fixture.text = "👋To\u{302}i " + String(repeating: "a", count: 241)
        for length in [0, 239, 240, 241] {
            fixture.range = CFRange(location: 0, length: length)
            let before = fixture.reads
            let result = fixture.capture(false)
            if (239...240).contains(length) {
                XCTAssertTrue(result?.text.utf16.elementsEqual(fixture.text.utf16.prefix(length)) == true)
                XCTAssertEqual(fixture.reads, before + 1)
            } else {
                XCTAssertNil(result)
                XCTAssertEqual(fixture.reads, before)
            }
        }
        fixture.range = CFRange(location: 0, length: 240)
        let before = fixture.reads
        XCTAssertNil(fixture.capture(true))
        fixture.role = kAXGroupRole
        fixture.domIdentifier = "login"
        XCTAssertNil(fixture.capture(false, editor: .zalo))
        XCTAssertEqual(fixture.reads, before)
        fixture.domIdentifier = "richInput"
        XCTAssertNotNil(fixture.capture(false, editor: .zalo))
    }

    func testTypingReadsAtMost120UTF16Units() throws {
        let fixture = EditorFixture()
        let suffix = fixture.text
        fixture.text = String(repeating: "a", count: 120) + "👋\n" + suffix
        fixture.range.location = fixture.text.utf16.count
        let result = try XCTUnwrap(fixture.capture(true))
        XCTAssertTrue(result.text.utf16.elementsEqual(suffix.utf16))
        XCTAssertEqual(result.textRange.location, fixture.text.utf16.count - suffix.utf16.count)
        XCTAssertEqual(fixture.reads, 1)
        XCTAssertEqual(fixture.lastReadLength, 120)
    }
}

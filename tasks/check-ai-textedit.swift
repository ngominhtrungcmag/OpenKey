// Append to OpenKeyAI.swift, then run with the path to a saved TextEdit fixture.
// The fixture must contain exactly "To\u{302}i deployứ " (decomposed ô, no newline).
// Focus it in TextEdit and put the caret at the end during the five-second window.

@MainActor
func checkTextEditFixture() async throws {
    let sample = "To\u{302}i deployứ "
    guard CommandLine.arguments.count == 2, AXIsProcessTrusted() else {
        fatalError("Cần đường dẫn tệp mẫu và quyền Accessibility")
    }
    let fixture = URL(fileURLWithPath: CommandLine.arguments[1]).standardizedFileURL
    let contents = try Data(contentsOf: fixture)
    precondition(contents == Data(sample.utf8), "Tệp không chứa đúng văn bản mẫu")
    try await Task.sleep(for: .seconds(5))
    guard let app = NSWorkspace.shared.frontmostApplication,
          app.bundleIdentifier == OpenKeyAIEditor.textEdit.rawValue else {
        fatalError("Hãy đưa TextEdit ra trước với tệp mẫu đang mở")
    }

    var ax = OpenKeyAIAX()
    let readAttribute = ax.attribute
    ax.attribute = { element, name in
        let result = readAttribute(element, name)
        if name == kAXDocumentAttribute {
            guard result.0 == .success, let document = result.1 as? String,
                  URL(string: document)?.standardizedFileURL == fixture else {
                return (.noValue, nil)
            }
        }
        return result
    }
    let selection = ax.capture(editor: .textEdit, pid: app.processIdentifier, previousWord: true) {
        app.isActive && !app.isTerminated && !IsSecureEventInputEnabled()
    }
    precondition(selection?.text.utf16.elementsEqual(sample.utf16) == true, "Không đọc được mẫu tại con trỏ")
    print("TextEdit đọc đúng mẫu UTF-16")
}

try await checkTextEditFixture()

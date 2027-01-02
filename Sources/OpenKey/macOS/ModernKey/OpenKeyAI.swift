import AppKit
import Carbon
import os

#if canImport(FoundationModels)
import FoundationModels
#endif

enum OpenKeyAIEditor: String, CaseIterable {
    case textEdit = "com.apple.TextEdit"
    case zalo = "com.vng.zalo"

    var title: String { self == .textEdit ? "TextEdit" : "Zalo" }
}

// The menu explains the existing eligibility policy without reading editor content.
// Keep the same policy gates in the request pipeline; this is presentation state only.
enum OpenKeyAIMenuState: Equatable {
    case off, secureInput, unsupportedEditor, needsOptIn(OpenKeyAIEditor), presenting, ready

    static func resolve(mode: Int, secureInput: Bool, editor: OpenKeyAIEditor?,
                        optedIn: Set<OpenKeyAIEditor>, presentationOpen: Bool) -> Self {
        guard mode != 0 else { return .off }
        guard !secureInput else { return .secureInput }
        guard let editor else { return .unsupportedEditor }
        guard optedIn.contains(editor) else { return .needsOptIn(editor) }
        guard !presentationOpen else { return .presenting }
        return .ready
    }

    var statusTitle: String? {
        switch self {
        case .off: return "Chọn chế độ để bật gợi ý AI"
        case .secureInput: return "Secure Input đang chặn kiểm tra"
        case .unsupportedEditor: return "Mở TextEdit hoặc Zalo để kiểm tra"
        case .needsOptIn(let editor): return "Bật “Cho phép trong \(editor.title)” để kiểm tra"
        case .presenting: return "Đang mở hộp gợi ý"
        case .ready: return nil
        }
    }
}

private let aiTiming = OSSignposter(subsystem: "org.openkey", category: "AIProofreading")

struct OpenKeyAIAX {
    struct Selection {
        let field: AXUIElement
        let caretRange: CFRange
        let textRange: CFRange
        let text: String
    }

    var attribute: (AXUIElement, String) -> (AXError, CFTypeRef?) = { field, name in
        var value: CFTypeRef?
        let error = AXUIElementCopyAttributeValue(field, name as CFString, &value)
        return (error, value)
    }
    var parameterized: (AXUIElement, String, CFTypeRef) -> CFTypeRef? = { field, name, parameter in
        var value: CFTypeRef?
        guard AXUIElementCopyParameterizedAttributeValue(field, name as CFString, parameter, &value) == .success else { return nil }
        return value
    }
    var pid: (AXUIElement) -> pid_t? = { field in
        var pid: pid_t = 0
        return AXUIElementGetPid(field, &pid) == .success ? pid : nil
    }
    var setTimeout: (AXUIElement) -> Bool = { AXUIElementSetMessagingTimeout($0, 0.075) == .success }

    func capture(editor: OpenKeyAIEditor, pid expectedPID: pid_t, previousWord: Bool,
                 matching expected: Selection? = nil, isCurrent: () -> Bool) -> Selection? {
        let interval = aiTiming.beginInterval("AX snapshot")
        defer { aiTiming.endInterval("AX snapshot", interval) }
        let deadline = DispatchTime.now() + .milliseconds(400)
        func current() -> Bool { DispatchTime.now() < deadline && isCurrent() }
        func checked(_ field: AXUIElement) -> Bool {
            current() && pid(field) == expectedPID && setTimeout(field)
        }
        func value(_ field: AXUIElement, _ name: String) -> CFTypeRef? {
            guard current() else { return nil }
            let (error, result) = attribute(field, name)
            return error == .success && current() ? result : nil
        }
        func element(_ raw: CFTypeRef?) -> AXUIElement? {
            guard let raw, CFGetTypeID(raw) == AXUIElementGetTypeID() else { return nil }
            let field = raw as! AXUIElement
            return checked(field) ? field : nil
        }
        func ordinarySubrole(_ field: AXUIElement) -> Bool {
            guard current() else { return false }
            let (error, result) = attribute(field, kAXSubroleAttribute)
            // These verified editor roles have an optional subrole. Reject unexpected values and transport errors.
            return current() && result == nil && (error == .attributeUnsupported || error == .noValue)
        }
        func parameter(_ field: AXUIElement, _ name: String, _ argument: CFTypeRef) -> CFTypeRef? {
            guard current() else { return nil }
            let result = parameterized(field, name, argument)
            return current() ? result : nil
        }

        let application = AXUIElementCreateApplication(expectedPID)
        guard expectedPID > 0, expectedPID != ProcessInfo.processInfo.processIdentifier,
              checked(application) else { return nil }

        func focused() -> AXUIElement? {
            guard let field = element(value(application, kAXFocusedUIElementAttribute)),
                  let focused = value(field, kAXFocusedAttribute), CFGetTypeID(focused) == CFBooleanGetTypeID(),
                  focused as? Bool == true,
                  let role = value(field, kAXRoleAttribute) as? String, ordinarySubrole(field) else { return nil }
            switch editor {
            case .textEdit:
                // shortcut: saved documents provide a file identity, add untitled editors once their AX identity is verified.
                guard role == kAXTextAreaRole,
                      let window = element(value(application, kAXFocusedWindowAttribute)),
                      let topLevel = element(value(field, kAXTopLevelUIElementAttribute)), CFEqual(window, topLevel),
                      value(window, kAXRoleAttribute) as? String == kAXWindowRole,
                      value(window, kAXSubroleAttribute) as? String == kAXStandardWindowSubrole,
                      let document = value(window, kAXDocumentAttribute) as? String,
                      URL(string: document)?.isFileURL == true,
                      let scrollArea = element(value(field, kAXParentAttribute)),
                      value(scrollArea, kAXRoleAttribute) as? String == kAXScrollAreaRole else { return nil }
                return field
            case .zalo:
                guard role == kAXGroupRole || role == kAXTextAreaRole,
                      value(field, "AXDOMIdentifier") as? String == "richInput" else { return nil }
                var leaf = field
                for _ in 0..<3 {
                    guard let children = value(leaf, kAXChildrenAttribute) as? [AXUIElement],
                          children.count == 1, let child = children.first,
                          checked(child), ordinarySubrole(child),
                          let childRole = value(child, kAXRoleAttribute) as? String else { return nil }
                    if childRole == kAXStaticTextRole { return child }
                    guard childRole == kAXGroupRole else { return nil }
                    leaf = child
                }
                return nil
            }
        }

        func selectedRange(_ field: AXUIElement) -> CFRange? {
            guard let raw = value(field, kAXSelectedTextRangeAttribute),
                  CFGetTypeID(raw) == AXValueGetTypeID() else { return nil }
            var range = CFRange()
            guard AXValueGetValue(raw as! AXValue, .cfRange, &range), range.location >= 0,
                  range.length >= 0, range.location <= Int.max - range.length else { return nil }
            if editor == .zalo && range.location == 0 && range.length == 0 {
                // Electron can report zero for a caret elsewhere in the composer.
                guard let selection = value(field, "AXSelectedTextMarkerRange"),
                      let bounds = parameter(field, "AXTextMarkerRangeForUIElement", field),
                      CFGetTypeID(selection) == AXTextMarkerRangeGetTypeID(),
                      CFGetTypeID(bounds) == AXTextMarkerRangeGetTypeID() else { return nil }
                let start = AXTextMarkerRangeCopyStartMarker(bounds as! AXTextMarkerRange)
                let caret = AXTextMarkerRangeCopyStartMarker(selection as! AXTextMarkerRange)
                guard let prefix = parameter(field, "AXTextMarkerRangeForUnorderedTextMarkers", [start, caret] as CFArray),
                      CFGetTypeID(prefix) == AXTextMarkerRangeGetTypeID(),
                      let offset = parameter(field, "AXLengthForTextMarkerRange", prefix) as? Int, offset >= 0 else { return nil }
                range.location = offset
            }
            return range
        }

        guard let field = focused(), expected.map({ CFEqual(field, $0.field) }) ?? true,
              let selection = selectedRange(field) else { return nil }
        let limit = previousWord ? 120 : 240
        var range: CFRange
        if let expected {
            guard selection.location == expected.caretRange.location,
                  selection.length == expected.caretRange.length else { return nil }
            range = expected.textRange
        } else if previousWord {
            guard selection.length == 0, selection.location > 1 else { return nil }
            let length = min(selection.location, limit)
            range = CFRange(location: selection.location - length, length: length)
        } else {
            range = selection
        }
        guard (1...limit).contains(range.length), range.location >= 0,
              range.location <= Int.max - range.length,
              let before = focused(), CFEqual(field, before),
              let beforeRange = selectedRange(before), beforeRange.location == selection.location,
              beforeRange.length == selection.length, let argument = AXValueCreate(.cfRange, &range),
              var text = parameter(before, kAXStringForRangeParameterizedAttribute, argument) as? String,
              text.utf16.count == range.length,
              let after = focused(), CFEqual(before, after),
              let afterRange = selectedRange(after), afterRange.location == selection.location,
              afterRange.length == selection.length, current() else { return nil }
        if editor == .zalo { text = text.replacingOccurrences(of: "\u{00A0}", with: " ") }
        if let expected {
            return text.utf16.elementsEqual(expected.text.utf16) ? expected : nil
        }
        if previousWord {
            guard let tail = OpenKeyAI.context(text, truncated: range.location > 0) else { return nil }
            range.location += range.length - tail.utf16.count
            range.length = tail.utf16.count
            text = tail
        }
        return Selection(field: field, caretRange: selection, textRange: range, text: text)
    }
}

@MainActor
@objcMembers
public final class OpenKeyAI: NSObject {
    public static let shared = OpenKeyAI()

    private enum Request {
        case typing(pid_t), manual(pid_t), review(Suggestion)

        var pid: pid_t {
            switch self {
            case .typing(let pid), .manual(let pid): return pid
            case .review(let suggestion): return suggestion.pid
            }
        }
    }

    private struct Suggestion {
        let pid: pid_t
        let editor: OpenKeyAIEditor
        let selection: OpenKeyAIAX.Selection
        let correction: String
    }

    private let modeKey = "AIProofreadingMode"
    private let appsKey = "AIProofreadingOptedInApps"
    private let axQueue = DispatchQueue(label: "org.openkey.ai.ax", qos: .userInitiated)
    private var mode = 0
    private var optedIn = Set<OpenKeyAIEditor>()
    private var frontPID: pid_t?
    private var mouseMonitor: Any?
    private var debounce: Task<Void, Never>?
    private var active: Task<Void, Never>?
    private var cancellation: OSAllocatedUnfairLock<Bool>?
    private var ready: Request?
    private var latest: Suggestion?
    private var presentationOpen = false

    public var watchesActivity: Bool { frontPID != nil && (mode >= 2 || active != nil) }
    public var hasTypingSuggestion: Bool { latest != nil }

    public func acceptsTypingTarget(_ pid: pid_t) -> Bool { mode >= 2 && frontPID == pid }

    private override init() {
        super.init()
        let defaults = UserDefaults.standard
        let savedMode = defaults.integer(forKey: modeKey)
        mode = (0...4).contains(savedMode) ? savedMode : 0
        optedIn = Set((defaults.stringArray(forKey: appsKey) ?? []).compactMap(OpenKeyAIEditor.init(rawValue:)))
        refreshFrontApp()
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(workspaceChanged),
            name: NSWorkspace.didActivateApplicationNotification, object: nil
        )
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(workspaceChanged),
            name: NSWorkspace.activeSpaceDidChangeNotification, object: nil
        )
    }

    private func supportedFrontApp() -> (NSRunningApplication, OpenKeyAIEditor)? {
        guard let app = NSWorkspace.shared.frontmostApplication, app.isActive, !app.isTerminated,
              let bundle = app.bundleIdentifier, let editor = OpenKeyAIEditor(rawValue: bundle) else { return nil }
        return (app, editor)
    }

    private func eligibleApp() -> (NSRunningApplication, OpenKeyAIEditor)? {
        guard let (app, editor) = supportedFrontApp(), optedIn.contains(editor) else { return nil }
        return (app, editor)
    }

    @objc nonisolated private func workspaceChanged() {
        if Thread.isMainThread {
            MainActor.assumeIsolated { refreshFrontApp() }
        } else {
            Task { @MainActor in refreshFrontApp() }
        }
    }

    private func refreshFrontApp() {
        invalidate()
        frontPID = eligibleApp()?.0.processIdentifier
        updateMouseMonitor()
    }

    private func updateMouseMonitor() {
        if mode != 0 && frontPID != nil {
            if mouseMonitor == nil {
                // The engine tap already handles left and right buttons.
                mouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.otherMouseDown, .otherMouseDragged]) { [weak self] _ in
                    self?.invalidate()
                }
            }
        } else if let mouseMonitor {
            NSEvent.removeMonitor(mouseMonitor)
            self.mouseMonitor = nil
        }
    }

    public func invalidate() {
        guard debounce != nil || active != nil || latest != nil || ready != nil else { return }
        cancelActivity()
        latest = nil
    }

    public func cancelActivity() {
        debounce?.cancel()
        debounce = nil
        if let cancellation, cancellation.withLock({ cancelled in
            guard !cancelled else { return false }
            cancelled = true
            return true
        }) {
            active?.cancel()
            aiTiming.emitEvent("Request cancelled")
        }
        ready = nil
    }

    public func menu() -> NSMenu { makeMenu(includeActions: true) }

    private func makeMenu(includeActions: Bool) -> NSMenu {
        let menu = NSMenu()
        for (index, title) in ["Tắt", "Chỉ kiểm tra khi yêu cầu", "Khi gõ: lỗi đã biết ở từ cuối",
                               "Khi gõ: chính tả và dấu ở từ cuối", "Khi gõ: nhiều từ theo ngữ cảnh"].enumerated() {
            let item = menu.addItem(withTitle: title, action: #selector(setMode(_:)), keyEquivalent: "")
            item.target = self
            item.tag = index
            item.state = index == mode ? .on : .off
        }
        menu.addItem(.separator())
        for editor in OpenKeyAIEditor.allCases {
            let item = menu.addItem(withTitle: "Cho phép trong \(editor.title)", action: #selector(toggleApp(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = editor.rawValue
            item.state = optedIn.contains(editor) ? .on : .off
        }
        guard includeActions else { return menu }
        menu.addItem(.separator())
        let state = OpenKeyAIMenuState.resolve(mode: mode, secureInput: IsSecureEventInputEnabled(),
                                               editor: supportedFrontApp()?.1,
                                               optedIn: optedIn, presentationOpen: presentationOpen)
        if let status = state.statusTitle {
            menu.addItem(withTitle: status, action: nil, keyEquivalent: "").isEnabled = false
            return menu
        }
        if latest != nil {
            menu.addItem(withTitle: "Xem gợi ý khi gõ…", action: #selector(showLatest), keyEquivalent: "").target = self
        } else if mode >= 2 {
            menu.addItem(withTitle: "Chưa có gợi ý khi gõ", action: nil, keyEquivalent: "").isEnabled = false
        }
        menu.addItem(withTitle: "Kiểm tra văn bản đã chọn…", action: #selector(checkSelection), keyEquivalent: "").target = self
        return menu
    }

    public func showSettings(_ sender: NSButton) {
        makeMenu(includeActions: false).popUp(positioning: nil, at: NSPoint(x: 0, y: sender.bounds.height), in: sender)
    }

    @objc private func setMode(_ sender: NSMenuItem) {
        guard (0...4).contains(sender.tag) else { return }
        mode = sender.tag
        UserDefaults.standard.set(mode, forKey: modeKey)
        invalidate()
        updateMouseMonitor()
    }

    @objc private func toggleApp(_ sender: NSMenuItem) {
        guard let bundle = sender.representedObject as? String, let editor = OpenKeyAIEditor(rawValue: bundle) else { return }
        if optedIn.remove(editor) == nil {
            let alert = NSAlert()
            alert.messageText = "Cho phép kiểm tra chính tả trong \(editor.title)?"
            alert.informativeText = """
                OpenKey chỉ đọc đoạn ngắn \(editor == .textEdit ? "trong tài liệu đã lưu" : "trong vùng soạn tin nhắn"). Khi kiểm tra thủ công hoặc dùng chế độ theo ngữ cảnh, văn bản có thể được xử lý bằng Apple Intelligence trên thiết bị. Mọi chế độ đều chỉ đưa ra gợi ý. OpenKey không lưu hay ghi nhật ký văn bản và chỉ sao chép đề xuất khi bạn chọn. Bạn có thể tắt quyền này trong menu OpenKey.
                """
            alert.addButton(withTitle: "Không cho phép")
            alert.addButton(withTitle: "Cho phép")
            guard alert.runModal() == .alertSecondButtonReturn else { return }
            optedIn.insert(editor)
        }
        refreshFrontApp()
        UserDefaults.standard.set(optedIn.map(\.rawValue).sorted(), forKey: appsKey)
    }

    public func keyboardActivity(wordFinished: Bool) {
        if !wordFinished {
            invalidate()
            return
        }
        guard mode >= 2, let pid = frontPID, !presentationOpen else { return }
        debounce?.cancel()
        debounce = Task {
            do { try await Task.sleep(for: .milliseconds(400)) } catch { return }
            guard !Task.isCancelled else { return }
            debounce = nil
            enqueue(.typing(pid))
        }
    }

    @objc private func checkSelection() {
        guard mode != 0, let (app, _) = eligibleApp(), !presentationOpen else { return }
        invalidate()
        enqueue(.manual(app.processIdentifier))
    }

    @objc private func showLatest() {
        guard let suggestion = latest, !presentationOpen else { return }
        invalidate()
        enqueue(.review(suggestion))
    }

    private func enqueue(_ request: Request) {
        ready = request
        guard active == nil else { return }
        startReady()
    }

    private func startReady() {
        guard let request = ready else { return }
        ready = nil
        guard mode != 0, !presentationOpen, !IsSecureEventInputEnabled(),
              let (app, editor) = eligibleApp(), app.processIdentifier == request.pid else { return }
        let flag = OSAllocatedUnfairLock(initialState: false)
        cancellation = flag
        active = Task {
            defer {
                active = nil
                cancellation = nil
                startReady()
            }
            await process(request, app: app, editor: editor, flag: flag)
        }
    }

    private func snapshot(app: NSRunningApplication, editor: OpenKeyAIEditor, previousWord: Bool,
                          matching expected: OpenKeyAIAX.Selection? = nil,
                          flag: OSAllocatedUnfairLock<Bool>) async -> OpenKeyAIAX.Selection? {
        guard isCurrent(app, editor) else { return nil }
        let pid = app.processIdentifier
        let result = await withCheckedContinuation { continuation in
            axQueue.async {
                let selection = OpenKeyAIAX().capture(editor: editor, pid: pid, previousWord: previousWord,
                                                       matching: expected) {
                    !flag.withLock { $0 } && app.isActive && !app.isTerminated && !IsSecureEventInputEnabled()
                }
                continuation.resume(returning: selection)
            }
        }
        return isCurrent(app, editor) ? result : nil
    }

    private func isCurrent(_ app: NSRunningApplication, _ editor: OpenKeyAIEditor) -> Bool {
        !Task.isCancelled && mode != 0 && !IsSecureEventInputEnabled() &&
            eligibleApp().map { $0.0 == app && $0.1 == editor } == true
    }

    private func process(_ request: Request, app: NSRunningApplication, editor: OpenKeyAIEditor,
                         flag: OSAllocatedUnfairLock<Bool>) async {
        if case .review(let suggestion) = request {
            guard suggestion.editor == editor,
                  await snapshot(app: app, editor: editor, previousWord: true,
                                 matching: suggestion.selection, flag: flag) != nil else { return }
            showSuggestion(suggestion)
            return
        }

        let previousWord: Bool
        if case .typing = request { previousWord = true } else { previousWord = false }
        guard let selection = await snapshot(app: app, editor: editor, previousWord: previousWord, flag: flag),
              Self.accepts(selection.text, previousWord: previousWord) else {
            if !previousWord && isCurrent(app, editor) { show("Hãy chọn một đoạn văn bản ngắn trong vùng soạn thảo được hỗ trợ.") }
            return
        }

        let lastOnly = previousWord && mode != 4
        let words = selection.text.split(separator: " ")
        var edits = Self.knownEdits(words, lastOnly: lastOnly)
        var modelProblem: String?
        if !(previousWord && (mode == 2 || (lastOnly && !edits.isEmpty))) {
            modelProblem = "Apple Intelligence chưa sẵn sàng hoặc chưa hỗ trợ tiếng Việt."
            #if canImport(FoundationModels)
            if #available(macOS 26.0, *), SystemLanguageModel.default.isAvailable,
               SystemLanguageModel.default.supportsLocale(Locale(identifier: "vi-VN")) {
                do {
                    edits = try await Self.spellingEdits(words, lastOnly: lastOnly)
                    modelProblem = nil
                } catch is CancellationError {
                    return
                } catch {
                    modelProblem = "Không thể sử dụng Apple Intelligence lúc này."
                }
            }
            #endif
        }
        guard isCurrent(app, editor) else { return }
        let correction = await Self.correctedPhrase(selection.text, edits: edits, lastOnly: lastOnly)
        guard await snapshot(app: app, editor: editor, previousWord: previousWord,
                             matching: selection, flag: flag) != nil else { return }
        guard let correction else {
            if !previousWord { show(modelProblem ?? "Không có gợi ý sửa lỗi phù hợp.") }
            return
        }
        let suggestion = Suggestion(pid: app.processIdentifier, editor: editor, selection: selection, correction: correction)
        aiTiming.emitEvent("Suggestion ready")
        if previousWord {
            latest = suggestion
        } else {
            showSuggestion(suggestion)
        }
    }

    private func show(_ title: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.addButton(withTitle: "Đóng")
        presentationOpen = true
        defer { presentationOpen = false }
        alert.runModal()
    }

    private func showSuggestion(_ suggestion: Suggestion) {
        let alert = NSAlert()
        alert.messageText = "Gợi ý sửa lỗi"
        alert.informativeText = "Văn bản gốc: \(suggestion.selection.text)\n\nĐề xuất: \(suggestion.correction)"
        alert.addButton(withTitle: "Bỏ qua")
        alert.addButton(withTitle: "Sao chép đề xuất")
        presentationOpen = true
        defer { presentationOpen = false }
        if alert.runModal() == .alertSecondButtonReturn, mode != 0,
           optedIn.contains(suggestion.editor), !IsSecureEventInputEnabled() {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(suggestion.correction, forType: .string)
        }
    }

    nonisolated static func context(_ text: String, truncated: Bool) -> String? {
        var tail = text[...]
        if truncated {
            guard let boundary = tail.firstIndex(where: { $0.isWhitespace }) else { return nil }
            tail = tail[tail.index(after: boundary)...]
        }
        // Drop complete earlier tokens only, never split a URL or identifier into words.
        if let boundary = tail.lastIndex(where: { $0.isWhitespace && $0 != " " }) {
            tail = tail[tail.index(after: boundary)...]
        }
        while !tail.isEmpty {
            let candidate = String(tail)
            if accepts(candidate, previousWord: true) { return candidate }
            guard let space = tail.firstIndex(of: " ") else { return nil }
            tail = tail[tail.index(after: space)...]
        }
        return nil
    }

    private static let knownSuggestions = ["deployứ": "deploy", "mtooj": "một",
                                           "abngwf": "bằng", "miroscot": "Microsoft"]

    static func knownEdits(_ words: [Substring], lastOnly: Bool) -> [Int: String] {
        var edits = [Int: String]()
        for (index, word) in words.enumerated() where !lastOnly || index == words.count - 1 {
            edits[index] = knownSuggestions[String(word.prefix { !$0.isPunctuation })]
        }
        return edits
    }

    @MainActor
    private struct SpellBudget {
        private let deadline = DispatchTime.now() + .milliseconds(100)
        private var remaining = 6

        mutating func misspelled(_ text: String, _ language: String) async -> Bool? {
            let length = text.utf16.count
            guard !Task.isCancelled, remaining > 0, DispatchTime.now() < deadline, length <= 40 else { return nil }
            remaining -= 1
            let interval = aiTiming.beginInterval("Dictionary lookup")
            defer { aiTiming.endInterval("Dictionary lookup", interval) }
            let checker = NSSpellChecker.shared
            guard checker.availableLanguages.contains(language) else { return nil }
            let orthography = NSOrthography(dominantScript: "Latn", languageMap: ["Latn": [language]])
            let result: Bool? = await withCheckedContinuation { continuation in
                _ = checker.requestChecking(of: text, range: NSRange(location: 0, length: length),
                                            types: NSTextCheckingResult.CheckingType.spelling.rawValue,
                                            options: [.orthography: orthography], inSpellDocumentWithTag: 0) {
                    _, results, checkedOrthography, _ in
                    continuation.resume(returning: checkedOrthography.dominantLanguage == language
                                        ? results.contains { $0.resultType == .spelling } : nil)
                }
            }
            return Task.isCancelled ? nil : result
        }
    }

    private static func base(_ value: String) -> String {
        value.folding(options: .diacriticInsensitive, locale: nil).replacingOccurrences(of: "đ", with: "d")
    }

    // A doubled W beside E can leave the whole Telex syllable unconverted.
    static func recoverTelex(_ source: String) -> String? {
        guard (4...10).contains(source.count),
              source.range(of: #"^(?:[bcdghklmnpstv]|ch|kh|ngh|nh|ph|th|tr)?(?:i|uy|y)(?:ww|ee)(?:ng|nh|ch|[cmnptu])?[sfrxj]\z"#,
                           options: .regularExpression) != nil,
              let key = source.last, let vowel = ["s":"ế", "f":"ề", "r":"ể", "x":"ễ", "j":"ệ"][key] else { return nil }
        let stem = String(source.dropLast())
        if let end = stem.last, "chpt".contains(end), key != "s" && key != "j" { return nil }
        return stem.replacingOccurrences(of: source.contains("ww") ? "ww" : "ee", with: vowel)
    }

    #if canImport(FoundationModels)
    @available(macOS 26.0, *)
    @MainActor
    static func spellingEdits(_ words: [Substring], lastOnly: Bool) async throws -> [Int: String] {
        try Task.checkCancellation()
        var edits = knownEdits(words, lastOnly: lastOnly)
        if lastOnly && !edits.isEmpty { return edits }
        var promptWords = words.map(String.init)
        var budget = SpellBudget()
        for (index, word) in words.enumerated() where edits[index] == nil && (!lastOnly || index == words.count - 1) {
            let source = String(word.prefix { !$0.isPunctuation })
            if let recovered = recoverTelex(source) {
                if await budget.misspelled(recovered, "vi") == false { edits[index] = recovered }
                promptWords[index] = recovered + word.dropFirst(source.count)
            }
        }
        if lastOnly && !edits.isEmpty { return edits }
        try Task.checkCancellation()
        let session = LanguageModelSession(instructions: """
            Bạn là người soát chính tả tiếng Việt. Viết lại nguyên câu, sửa tất cả lỗi chính tả và thiếu dấu rõ ràng.
            Giữ nguyên từ tiếng Anh, tên riêng, dấu câu và số từ. Không dịch. Nếu đúng, chép lại nguyên văn.
            Chỉ trả về câu sau khi sửa, không giải thích.
            """)
        let scope = lastOnly ? "Chỉ sửa từ cuối. " : ""
        #if compiler(>=6.4)
        let options = GenerationOptions(samplingMode: .greedy, maximumResponseTokens: 384)
        #else
        let options = GenerationOptions(sampling: .greedy, maximumResponseTokens: 384)
        #endif
        let interval = aiTiming.beginInterval("Model response")
        defer { aiTiming.endInterval("Model response", interval) }
        let response = try await session.respond(to: scope + promptWords.joined(separator: " "), options: options)
        try Task.checkCancellation()
        let output = response.content.split(whereSeparator: { $0.isWhitespace })
        guard output.count == words.count else { return edits }
        for index in words.indices where edits[index] == nil && (!lastOnly || index == words.count - 1) {
            let original = words[index].prefix { !$0.isPunctuation }
            var candidate = String(output[index].prefix { !$0.isPunctuation })
            if index == 0 && original.first?.isLowercase == true { candidate = candidate.lowercased() }
            if original != candidate { edits[index] = candidate }
        }
        // "ban" can also mean a committee, as in "cảm ơn ban tổ chức".
        for index in words.indices where index >= 2 && words[index].prefix(while: { !$0.isPunctuation }) == "ban" {
            let before = words[index - 2].lowercased()
            guard (before == "cảm" || before == "căm"), words[index - 1] == "ơn" else { continue }
            if index == words.count - 1 {
                edits[index] = "bạn"
            } else if words[index + 1] == "tổ" || words[index + 1] == "giám" {
                edits.removeValue(forKey: index)
            }
        }
        return edits
    }
    #endif

    static func correctedPhrase(_ text: String, edits: [Int: String], lastOnly: Bool) async -> String? {
        let words = text.split(separator: " ")
        var result = text
        var budget = SpellBudget()
        // Process the original ranges from right to left to preserve spacing and punctuation.
        for index in words.indices.reversed() {
            guard let replacement = edits[index],
                  let range = await editRange(words: words, index: index, replacement: replacement,
                                              previousWord: lastOnly, budget: &budget) else { continue }
            result.replaceSubrange(range, with: replacement)
        }
        return result == text ? nil : result
    }

    nonisolated static func accepts(_ text: String, previousWord: Bool) -> Bool {
        let prose = text.trimmingCharacters(in: .whitespaces)
        return (!previousWord || text.hasSuffix(" ")) &&
            prose.range(of: #"^[\p{L}\p{M} ]+(?:[,!?;] +[\p{L}\p{M} ]+)*[.!?]?\z"#,
                        options: .regularExpression) != nil
    }

    private static func editRange(words: [Substring], index: Int, replacement: String,
                                  previousWord: Bool, budget: inout SpellBudget) async -> Range<String.Index>? {
        guard words.indices.contains(index), !previousWord || index == words.count - 1,
              (1...40).contains(replacement.utf16.count),
              replacement.range(of: #"^\p{L}[\p{L}\p{M}]*\z"#, options: .regularExpression) != nil else { return nil }
        let word = words[index]
        let original = word.prefix { !$0.isPunctuation }
        guard !original.isEmpty, original != replacement,
              !original.dropFirst().contains(where: \.isUppercase),
              original.first?.isUppercase == false else { return nil }
        let source = String(original)
        if knownSuggestions[source] != replacement && recoverTelex(source) != replacement {
            let differences = zip(source, replacement).filter { $0 != $1 }
            let swapped = source.count == replacement.count && differences.count == 2 &&
                differences[0].0 == differences[1].1 && differences[0].1 == differences[1].0
            let finalTypo = source.count >= 3 && source.dropLast() == replacement.dropLast() &&
                ((source.last == "n" && replacement.last == "m") ||
                 (source.last == "m" && replacement.last == "n"))
            if base(source) != base(replacement) && !swapped && !finalTypo {
                // Allow nearby AI corrections for unknown words, including missing or extra letters.
                let changes = base(replacement).difference(from: base(source))
                let limit = min(source.count, replacement.count) >= 5 ? 2 : 1
                guard replacement.allSatisfy({ $0.isLowercase }),
                      changes.insertions.count <= limit, changes.removals.count <= limit,
                      await budget.misspelled(source, "vi") == true else { return nil }
                if base(replacement) == replacement, await budget.misspelled(source, "en") != true { return nil }
            }
        }
        return original.startIndex..<original.endIndex
    }
}

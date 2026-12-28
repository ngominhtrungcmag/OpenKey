// Deterministic checks for OpenKeyAI. Append this file to OpenKeyAI.swift.

func checkUTF16(_ actual: String?, _ expected: String, _ label: String) {
    precondition(actual?.utf16.elementsEqual(expected.utf16) == true, label)
}

let blocked = [
    "", "   ", "Gửi a@example.com", "Mở report.pdf", "Mở /tmp/notes",
    "Chạy git status --short", "Mã x = 42", "Mở https://example.com",
    "Dòng một\nDòng hai", "Chào 👋"
]
for input in blocked {
    precondition(!OpenKeyAI.accepts(input, previousWord: false), "accepted unsafe input: \(input)")
}
precondition(OpenKeyAI.accepts("Tôi dang ", previousWord: true))
precondition(OpenKeyAI.context("ample.com Tôi gõ ", truncated: true) == "Tôi gõ ")
precondition(OpenKeyAI.context("https://example.com ", truncated: false) == nil)
precondition(OpenKeyAI.context(String(repeating: "a", count: 120), truncated: true) == nil)

let technicalTokens = [
    "a+b@host.vn", "https://host.vn/a?q=b", "/Users/me/file", "foo_bar",
    "v1.2.3", "C++", "10:30", "#issue", "@Minh", "a=b", "git-push", "foo()",
    "config.json", "123", "👨‍👩‍👧", "a\u{200B}b", "a\u{202E}b"
]
for token in technicalTokens {
    precondition(!OpenKeyAI.accepts(token, previousWord: false), token)
    precondition(OpenKeyAI.context("Tôi gõ \(token) ", truncated: false) == nil, token)
}

precondition(OpenKeyAI.knownEdits(["Tôi", "deployứ!"], lastOnly: true) == [1: "deploy"])
precondition(OpenKeyAI.knownEdits(["abngwf", "deployứ"], lastOnly: false) == [0: "bằng", 1: "deploy"])
precondition(OpenKeyAI.recoverTelex("kiwwnj") == "kiện")
precondition(OpenKeyAI.recoverTelex("www") == nil)

let decomposed = "To\u{302}i đi la\u{300}m buổi sang. "
checkUTF16(await OpenKeyAI.correctedPhrase(decomposed, edits: [4: "sáng"], lastOnly: true),
           "To\u{302}i đi la\u{300}m buổi sáng. ", "decomposed UTF-16 correction")
let wrongTarget = await OpenKeyAI.correctedPhrase(decomposed, edits: [2: "làm"], lastOnly: true)
precondition(wrongTarget == nil)
checkUTF16(await OpenKeyAI.correctedPhrase("Tôi đã merge pull requset", edits: [4: "request"], lastOnly: false),
           "Tôi đã merge pull request", "punctuation-free correction")
checkUTF16(await OpenKeyAI.correctedPhrase("căm  ơn ban, tôi thich đọc sach! ",
                                            edits: [0: "cảm", 2: "bạn", 4: "thích", 6: "sách"],
                                            lastOnly: false),
           "cảm  ơn bạn, tôi thích đọc sách! ", "multi-edit spacing")
let invalidTargets = [
    await OpenKeyAI.correctedPhrase("Tôi dang ", edits: [1: "đang!"], lastOnly: true),
    await OpenKeyAI.correctedPhrase("Tôi dang ", edits: [1: "đang\n"], lastOnly: true),
    await OpenKeyAI.correctedPhrase("Tôi dang ", edits: [-1: "đang"], lastOnly: true)
]
precondition(invalidTargets.allSatisfy { $0 == nil })

for (source, target) in [("abngwf", "bằng"), ("deployứ", "deploy"), ("miroscot", "Microsoft")] {
    let input = "To\u{302}i \(source). "
    checkUTF16(await OpenKeyAI.correctedPhrase(input, edits: [1: target], lastOnly: false),
               "To\u{302}i \(target). ", "exact UTF-16 edit")
}
for size in [40, 41] {
    let input = String(repeating: "a", count: size)
    let target = String(repeating: "á", count: size)
    let output = await OpenKeyAI.correctedPhrase(input, edits: [0: target], lastOnly: false)
    precondition(output == (size == 40 ? target : nil), "replacement length bound")
}

print("OpenKeyAI deterministic policy and correction checks passed")

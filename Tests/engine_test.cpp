#include "Engine.h"
#include "Macro.h"
#include "Vietnamese.h"

#include <cassert>
#include <iostream>
#include <string_view>

// The app normally provides these settings.
int vLanguage;
int vInputType;
int vFreeMark;
int vCodeTable;
int vSwitchKeyStatus;
int vCheckSpelling;
int vUseModernOrthography;
int vQuickTelex;
int vRestoreIfWrongSpelling;
int vFixRecommendBrowser;
int vUseMacro;
int vUseMacroInEnglishMode;
int vAutoCapsMacro;
int vUseSmartSwitchKey;
int vUpperCaseFirstChar;
int vTempOffSpelling;
int vAllowConsonantZFWJ;
int vQuickStartConsonant;
int vQuickEndConsonant;
int vRememberCode;
int vOtherLanguage;
int vTempOffOpenKey;

extern vKeyHookState HookState;

namespace {

struct TestCase {
    vKeyInputType inputType;
    std::string_view input;
    const char* expected;
    bool checkSpelling = true;
    bool restoreIfWrong = false;
    bool useMacro = false;
};

constexpr TestCase tests[] = {
    {vTelex, "tieengs vieetj", "tiếng việt"},
    {vTelex, "dd", "đ"},
    {vTelex, "aw", "ă"},
    {vTelex, "oo", "ô"},
    {vTelex, "uw", "ư"},
    {vTelex, "ow", "ơ"},
    {vTelex, "nguowif", "người"},
    {vTelex, "as", "á"},
    {vTelex, "af", "à"},
    {vTelex, "ar", "ả"},
    {vTelex, "ax", "ã"},
    {vTelex, "aj", "ạ"},
    {vTelex, "ass", "as"},
    {vVNI, "tie6ng1 vie65t", "tiếng việt"},
    {vVNI, "d9", "đ"},
    {vVNI, "a8", "ă"},
    {vVNI, "o7", "ơ"},

    // '<' is Backspace. Keys of deleted characters must not come back when a wrong word is restored.
    {vTelex, "chuws<ajk ", "chajk ", true, true},
    {vTelex, "dduwowcj<<k ", "dduwk ", true, true},
    {vTelex, "test <am ", "testam ", true, true},
    {vTelex, "vieetj <<n ", "viện ", true, true},
    {vTelex, "thaaa<<aa", "thâ", false},

    // Every typed key comes back, also when a mark was typed twice.
    {vTelex, "sweet sweeten anagram amass ", "sweet sweeten anagram amass ", true, true},
    {vTelex, "abcdefghijklmnopqrstuvwxyzabcdaas ", "abcdefghijklmnopqrstuvwxyzabcdaas ", true, true},

    // Repeated vowels keep the mark in place.
    {vTelex, "ddufuu", "đùuu", false},
    {vTelex, "mayfy", "màyy"},
    {vTelex, "gifii", "gìii"},
    {vTelex, "xooongf", "xoòng"},

    // A VNI digit which can't be applied is a normal character.
    {vVNI, "d9ot87", "đot87"},
    {vVNI, "a8n76", "ăn76"},
    {vVNI, "a71", "a71"},

    // The screen must match the word kept by the engine.
    {vTelex, "aasa", "áa"},
    {vTelex, "isw", "iứ"},
    {vSimpleTelex1, "uowo", "uô"},

    {vTelex, "huow khuow thuowr huowng huowu", "huơ khuơ thuở hương hươu"},
    {vTelex, "THUOWR", "THUỞ"},
    {vTelex, "ngoaos", "ngoáo"},
    {vTelex, "ddawsk lawsk hawk ", "đắk lắk hawk ", true, true},
    {vVNI, "dieng961 duom975 doat95", "điếng đượm đoạt"},

    {vTelex, "tv,tv.tv ", "tiếng Việt,tiếng Việt.tiếng Việt ", true, true, true},
    {vTelex, "wd ass ", "window macro ", true, true, true},
};

Uint32 keyCode(char key) {
    if (key == '<') {
        return KEY_DELETE;
    }
    const auto found = _characterMap.find(static_cast<Uint32>(key));
    assert(found != _characterMap.end());
    return found->second;
}

wchar_t toCharacter(Uint32 data) {
    const auto character = (data & (PURE_CHARACTER_MASK | CHAR_CODE_MASK))
        ? (data & CHAR_MASK) : keyCodeToCharacter(data);
    assert(character != 0);
    return static_cast<wchar_t>(character);
}

std::string type(const TestCase& test) {
    vLanguage = 1;
    vInputType = test.inputType;
    vFreeMark = 0;
    vCodeTable = 0;
    vSwitchKeyStatus = 0;
    vCheckSpelling = test.checkSpelling;
    vUseModernOrthography = 1;
    vQuickTelex = 0;
    vRestoreIfWrongSpelling = test.restoreIfWrong;
    vFixRecommendBrowser = 0;
    vUseMacro = test.useMacro;
    vUseMacroInEnglishMode = 0;
    vAutoCapsMacro = 0;
    vUseSmartSwitchKey = 0;
    vUpperCaseFirstChar = 0;
    vTempOffSpelling = 0;
    vAllowConsonantZFWJ = 0;
    vQuickStartConsonant = 0;
    vQuickEndConsonant = 0;
    vRememberCode = 0;
    vOtherLanguage = 0;
    vTempOffOpenKey = 0;

    const auto* state = static_cast<vKeyHookState*>(vKeyInit());
    vKeyHandleEvent(vKeyEvent::Mouse, vKeyEventState::MouseDown, 0);

    std::wstring buffer;
    for (char key : test.input) {
        vKeyHandleEvent(vKeyEvent::Keyboard, vKeyEventState::KeyDown, static_cast<Uint16>(keyCode(key)),
                        keyCode(key) & CAPS_MASK ? 1 : 0);
        if (state->code == vDoNothing) {
            if (key == '<') {
                buffer.pop_back();
            } else {
                buffer.push_back(key);
            }
            continue;
        }

        assert(state->backspaceCount <= buffer.size());
        assert(state->newCharCount <= MAX_BUFF);
        buffer.resize(buffer.size() - state->backspaceCount);

        if (state->code == vReplaceMaro) {
            for (const auto data : state->macroData) {
                buffer.push_back(toCharacter(data));
            }
            buffer.push_back(key);
            continue;
        }

        // The macOS hook emits the replacement characters in reverse order.
        for (int i = state->newCharCount - 1; i >= 0; --i) {
            buffer.push_back(toCharacter(state->charData[i]));
        }
        if (state->code == vRestore || state->code == vRestoreAndStartNewSession) {
            buffer.push_back(key);
        }
        if (state->code == vRestoreAndStartNewSession) {
            startNewSession();
        }
    }
    return wideStringToUtf8(buffer);
}

void press(Uint16 key) {
    vKeyHandleEvent(vKeyEvent::Keyboard, vKeyEventState::KeyDown, key);
}

// Clicking elsewhere must drop a misspelled word, or the next tone key edits text at the new caret.
bool clickDropsMisspelledWord() {
    type({vTelex, "aask", ""});
    vRestoreIfWrongSpelling = 1;
    vKeyHandleEvent(vKeyEvent::Mouse, vKeyEventState::MouseDown, 0);
    press(KEY_A);
    press(KEY_S);
    return HookState.code == vWillProcess && HookState.backspaceCount == 1 && HookState.newCharCount == 1;
}

// The host reads extCode 2 as "a character was deleted", so Space must not inherit it.
bool spaceAfterDeleteIsNormalKey() {
    type({vTelex, "mas", ""});
    press(KEY_DELETE);
    press(KEY_SPACE);
    return HookState.code == vDoNothing && HookState.extCode == 3;
}

// Caps Lock only changes letters: a restored "3" must not become "#".
bool capsLockKeepsDigits() {
    type({vVNI, "", "", true, true});
    for (Uint16 key : {KEY_A, KEY_6, KEY_K, KEY_3}) {
        vKeyHandleEvent(vKeyEvent::Keyboard, vKeyEventState::KeyDown, key, 2);
    }
    press(KEY_SPACE);
    return HookState.code == vRestore && HookState.newCharCount == 4 &&
           keyCodeToCharacter(HookState.charData[0]) == '3' && keyCodeToCharacter(HookState.charData[3]) == 'A';
}

} // namespace

int main() {
    int passed = 0;
    int failed = 0;
    addMacro("tv", "tiếng Việt");
    addMacro("ưd", "window");
    addMacro("as", "macro");
    for (const auto& [name, check] : {std::pair{"click drops misspelled word", clickDropsMisspelledWord},
                                      std::pair{"space after delete", spaceAfterDeleteIsNormalKey},
                                      std::pair{"caps lock keeps digits", capsLockKeepsDigits}}) {
        if (check()) {
            ++passed;
        } else {
            ++failed;
            std::cerr << "FAIL " << name << "\n";
        }
    }
    for (const auto& test : tests) {
        const auto actual = type(test);
        if (actual == test.expected) {
            ++passed;
        } else {
            ++failed;
            std::cerr << "FAIL " << (test.inputType == vTelex ? "Telex" : "VNI")
                      << " input \"" << test.input << "\": expected \"" << test.expected
                      << "\", actual \"" << actual << "\"\n";
        }
    }
    std::cout << passed << " passed, " << failed << " failed\n";
    return failed == 0 ? 0 : 1;
}

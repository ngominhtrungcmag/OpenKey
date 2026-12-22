#include "Engine.h"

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
};

Uint16 keyCode(char key) {
    constexpr Uint16 letters[] = {
        KEY_A, KEY_B, KEY_C, KEY_D, KEY_E, KEY_F, KEY_G, KEY_H, KEY_I,
        KEY_J, KEY_K, KEY_L, KEY_M, KEY_N, KEY_O, KEY_P, KEY_Q, KEY_R,
        KEY_S, KEY_T, KEY_U, KEY_V, KEY_W, KEY_X, KEY_Y, KEY_Z,
    };
    constexpr Uint16 digits[] = {
        KEY_0, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9,
    };
    if (key >= 'a' && key <= 'z') {
        return letters[key - 'a'];
    }
    if (key >= '0' && key <= '9') {
        return digits[key - '0'];
    }
    assert(key == ' ');
    return KEY_SPACE;
}

std::string type(const TestCase& test) {
    vLanguage = 1;
    vInputType = test.inputType;
    vFreeMark = 0;
    vCodeTable = 0;
    vSwitchKeyStatus = 0;
    vCheckSpelling = 1;
    vUseModernOrthography = 1;
    vQuickTelex = 0;
    vRestoreIfWrongSpelling = 0;
    vFixRecommendBrowser = 0;
    vUseMacro = 0;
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
        vKeyHandleEvent(vKeyEvent::Keyboard, vKeyEventState::KeyDown, keyCode(key));
        if (state->code == vDoNothing) {
            buffer.push_back(key);
            continue;
        }

        assert(state->code == vWillProcess || state->code == vRestore ||
               state->code == vRestoreAndStartNewSession);
        assert(state->backspaceCount <= buffer.size());
        assert(state->newCharCount <= MAX_BUFF);
        buffer.resize(buffer.size() - state->backspaceCount);

        // The macOS hook emits the replacement characters in reverse order.
        for (int i = state->newCharCount - 1; i >= 0; --i) {
            const auto data = state->charData[i];
            const auto character = (data & (PURE_CHARACTER_MASK | CHAR_CODE_MASK))
                ? (data & CHAR_MASK) : keyCodeToCharacter(data);
            assert(character != 0);
            buffer.push_back(static_cast<wchar_t>(character));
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

} // namespace

int main() {
    int passed = 0;
    int failed = 0;
    for (const auto& [name, check] : {std::pair{"click drops misspelled word", clickDropsMisspelledWord},
                                      std::pair{"space after delete", spaceAfterDeleteIsNormalKey}}) {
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

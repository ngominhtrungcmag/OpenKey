# Native UI/UX review — evon:ui-ux

Base: `c0665a5f498545dd320938c4839c4b5b40509801` (fork master). Review reference: [evondevKit UI/UX skill](https://github.com/evondev/evondevKit/tree/d805b303fe8d93a925d58766b18fd0648b95d511/skills/ui-ux), mode V (review existing UI, targeted fixes authorized). Ran the read-only audit script with menu, alert and button: no DESIGN.md or web stack. Preserve OpenKey's existing native AppKit menu, alert, VI terminology and privacy/permission policy, not web component styling.

Native macOS can't run in the Linux review environment. Findings below are source-level behavior/copy evidence (not screenshots or measured UI interactions); actual AppKit interaction acceptance remains separate.

| Finding | Before (source evidence) | Targeted fix | Rule |
| --- | --- | --- | --- |
| AI action availability was not explained | `OpenKeyAI.swift:makeMenu` hid actions for disabled/unsupported/unapproved apps and could show the selection action while Secure Input would reject the request | Keep configuration controls; show a disabled explanatory row, no action on any blocked state, and a clear empty typing-suggestion state when enabled but none exists. The underlying input, opt-in and Secure Input checks stay in the request pipeline | V1 / state feedback / T33 |
| AI settings copy promised a stronger operation than exists | `ViewController.m` called the settings button “Sửa lỗi bằng AI…” while this implementation cannot automatically edit content | “Gợi ý AI…” with a concise tooltip explaining suggestion-only behavior; do not add any editing operation | T24/T33 / accurate action label |
| Relaunch confirmation defaulted to the risky action | `AppDelegate.m:onRelaunchSecureInputApp` placed “Thoát & mở lại” first and proceeded on `NSAlertFirstButtonReturn`. Its warning acknowledges unsaved content may be lost | Native alert builder puts “Huỷ” first with Return key equivalent, no shortcut equivalent assigned to explicit relaunch, and only the second-button result permits the existing normal quit/relaunch flow | V1 / confirm risky action with safe default |

## Regression checks

- `Tests/AI/Tests/PolicyTests.swift`: synthetic mode/eligibility matrix (off, Secure Input, unsupported app, unapproved app, presentation in progress, ready), and native menu disabled default-status row. Run existing macOS AI tests: `bash Tests/run-ai.sh`.
- `Tests/secure_input_relaunch_test.mm`: constructs native alert (does not present it or act on a real editor); asserts safe/default button, warning, explicit response mapping and abort handling. Existing `bash Tests/run.sh` runs the new test on Darwin.
- Syntax and source mutation checks can run on Linux; the native Swift/AppKit tests, Xcode universal build, keyboard interaction, VoiceOver, visual menu layout and real secure-input behavior require macOS. Run in a disposable account with synthetic unsaved notes only. For each blocked AI state, menu describes why, action is unavailable and no content is requested. For the ready state, verify selection review still works and no edit happens automatically. Open relaunch confirmation and press Return: the app must stay open. Explicitly click relaunch only after saving the test note; no forced termination.
- No new editor mutation API, network call, content log, permission request, telemetry, or platform dependency was added. No screenshot/contrast/target-size or native verification claim is made from source alone.

## Linux review evidence

- `git diff --check`, `bash -n Tests/run.sh`, `bash -n Tests/run-ai.sh`: passed.
- Existing AI mutation grep (`AXUIElementSetAttributeValue|AXUIElementPerformAction|CGEvent|postToPid`): no matches in the AI implementation.
- Portable C++ engine fixtures: **44 passed, 0 failed**, compiled with GNU g++/ASan+UBSan rather than the unavailable clang++. This baseline needs `-include algorithm` for a missing transitive include under GCC; LeakSanitizer cannot operate under this sandbox, so only leak detection was disabled (`ASAN_OPTIONS=detect_leaks=0`). No engine changes or native UI claims.
- Xcode, Swift and AppKit runtime are not present; macOS test additions above are not executed here.

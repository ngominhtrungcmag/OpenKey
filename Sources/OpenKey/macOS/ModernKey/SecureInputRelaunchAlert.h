#ifndef OpenKeySecureInputRelaunchAlert_h
#define OpenKeySecureInputRelaunchAlert_h

#import <AppKit/AppKit.h>

// Closing another editor may discard unsaved work. Return must select the safe
// default, and only the specifically confirmed action may terminate the app.
static inline NSAlert *OpenKeySecureInputRelaunchAlert(NSString *appName) {
    NSAlert *alert = [[NSAlert alloc] init];
    alert.alertStyle = NSAlertStyleWarning;
    alert.messageText = [NSString stringWithFormat:@"Thoát và mở lại %@?", appName];
    alert.informativeText = @"Ứng dụng sẽ được thoát bình thường (như ⌘Q) rồi mở lại để nhả Secure Input. Nội dung chưa lưu (ví dụ form đang điền) có thể bị mất.";
    NSButton *cancel = [alert addButtonWithTitle:@"Huỷ"];
    cancel.keyEquivalent = @"\r";
    NSButton *relaunch = [alert addButtonWithTitle:@"Thoát & mở lại"];
    relaunch.keyEquivalent = @"";
    return alert;
}

static inline BOOL OpenKeyDidConfirmSecureInputRelaunch(NSModalResponse response) {
    return response == NSAlertSecondButtonReturn;
}

#endif

#import <AppKit/AppKit.h>
#import "SecureInputRelaunchAlert.h"
#include <cassert>

int main() {
    @autoreleasepool {
        // No modal or real application is opened. Exercise the native alert
        // configuration with a synthetic application name only.
        NSAlert *alert = OpenKeySecureInputRelaunchAlert(@"Fixture Editor");
        assert(alert.buttons.count == 2);
        NSButton *cancel = alert.buttons[0];
        NSButton *relaunch = alert.buttons[1];
        assert([cancel.title isEqualToString:@"Huỷ"]);
        assert([cancel.keyEquivalent isEqualToString:@"\r"]);
        assert([relaunch.title isEqualToString:@"Thoát & mở lại"]);
        assert(relaunch.keyEquivalent.length == 0);
        assert(alert.alertStyle == NSAlertStyleWarning);
        assert([alert.messageText containsString:@"Fixture Editor"]);
        assert([alert.informativeText containsString:@"Nội dung chưa lưu"]);
        assert(!OpenKeyDidConfirmSecureInputRelaunch(NSAlertFirstButtonReturn));
        assert(!OpenKeyDidConfirmSecureInputRelaunch(NSModalResponseAbort));
        assert(OpenKeyDidConfirmSecureInputRelaunch(NSAlertSecondButtonReturn));
    }
    return 0;
}

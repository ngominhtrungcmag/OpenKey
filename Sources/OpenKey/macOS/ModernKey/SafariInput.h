#pragma once

#import <Foundation/Foundation.h>
#import <ApplicationServices/ApplicationServices.h>

static inline bool isSafari(NSString *bundleID) {
    return [bundleID isEqualToString:@"com.apple.Safari"] ||
           [bundleID isEqualToString:@"com.apple.SafariTechnologyPreview"];
}

// Safari can route typing on the start page to the address bar before
// Accessibility reports a focused text field.
static inline bool safariNeedsPrefix(NSString *role, CFRange selection, int deleteCount) {
    if (deleteCount == 0) return false;
    if (selection.location != kCFNotFound) return selection.length > 0;
    return [role isEqualToString:@"AXWindow"] || [role isEqualToString:@"AXList"] ||
           [role isEqualToString:@"AXCollectionList"];
}

static inline bool safariHasCompletion(pid_t pid, int deleteCount) {
    if (pid <= 0 || deleteCount == 0) return false;
    // Bound each query on the event tap. Never fetch the field's text.
    auto attribute = [](AXUIElementRef element, CFStringRef name) -> id {
        CFTypeRef value = nullptr;
        if (AXUIElementSetMessagingTimeout(element, 0.005f) != kAXErrorSuccess ||
            AXUIElementCopyAttributeValue(element, name, &value) != kAXErrorSuccess) return nil;
        return CFBridgingRelease(value);
    };
    AXUIElementRef app = AXUIElementCreateApplication(pid);
    if (!app) return false;
    __attribute__((objc_precise_lifetime)) id focused = attribute(app, kAXFocusedUIElementAttribute);
    CFRelease(app);
    if (!focused || CFGetTypeID((__bridge CFTypeRef)focused) != AXUIElementGetTypeID()) return false;
    AXUIElementRef field = (__bridge AXUIElementRef)focused;
    id raw = attribute(field, kAXSelectedTextRangeAttribute);
    CFRange selection = CFRangeMake(kCFNotFound, 0);
    if (raw && CFGetTypeID((__bridge CFTypeRef)raw) == AXValueGetTypeID() &&
        AXValueGetValue((__bridge AXValueRef)raw, kAXValueTypeCFRange, &selection)) {
        return safariNeedsPrefix(nil, selection, deleteCount);
    }
    id role = attribute(field, kAXRoleAttribute);
    return safariNeedsPrefix([role isKindOfClass:NSString.class] ? role : nil, selection, deleteCount);
}

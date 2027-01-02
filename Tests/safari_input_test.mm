#import "SafariInput.h"
#include <cassert>

int main() {
    @autoreleasepool {
        assert(isSafari(@"com.apple.Safari"));
        assert(isSafari(@"com.apple.SafariTechnologyPreview"));
        assert(!isSafari(@"com.apple.SafariServices"));
        assert(!isSafari(nil));

        // An editor that filters U+202F would lose the 'i' in 'tiêng'
        // if an extra Backspace were sent before replacing 'êng' with 'ếng'.
        auto replace = [](NSString *role, CFRange range, bool filtersSpace) {
            NSMutableString *text = [@"từ trước tiêng" mutableCopy];
            int deletes = 3;
            if (safariNeedsPrefix(role, range, deletes)) {
                if (!filtersSpace) [text appendString:@"\u202f"];
                ++deletes;
            } else if (range.length > 0) {
                --deletes; // first Backspace dismisses the highlighted suffix
            }
            [text deleteCharactersInRange:NSMakeRange(text.length - deletes, deletes)];
            [text appendString:@"ếng"];
            assert([text isEqualToString:@"từ trước tiếng"]);
        };
        replace(@"AXTextArea", CFRangeMake(14, 0), true);
        replace(@"AXTextField", CFRangeMake(14, 6), false);
        CFRange unknown = CFRangeMake(kCFNotFound, 0);
        replace(@"AXWebArea", unknown, true);
        assert(safariNeedsPrefix(@"AXWindow", unknown, 1));
        assert(!safariNeedsPrefix(@"AXWindow", unknown, 0));
        assert(!safariNeedsPrefix(nil, unknown, 1));
    }
}

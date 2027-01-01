#import "rk_insert_parts.h"

static const float ANSWER_SECONDS = 0.5f;
static const CGFloat NEAR_POINTS = 40;

@interface RkClipboardLoan : NSObject
@property(strong) NSPasteboard *board;
@property(strong) NSArray<NSPasteboardItem *> *saved;
@property NSInteger lentAt;
@property BOOL complete;
@end

@implementation RkClipboardLoan
@end

NSString *rk_string_of(const uint8_t *text, size_t len) {
    return [[NSString alloc] initWithBytes:text length:len encoding:NSUTF8StringEncoding];
}

static AXError ask(AXUIElementRef of, CFStringRef what, id *answer) {
    CFTypeRef value = NULL;
    AXError err = AXUIElementCopyAttributeValue(of, what, &value);
    *answer = err == kAXErrorSuccess ? CFBridgingRelease(value) : nil;
    return err;
}

static id focused_in(AXUIElementRef of) {
    id field;
    AXUIElementSetMessagingTimeout(of, ANSWER_SECONDS);
    ask(of, kAXFocusedUIElementAttribute, &field);
    return field;
}

AXUIElementRef rk_focused_when(pid_t front) {
    if (front == getpid()) return NULL;
    @autoreleasepool {
        AXUIElementRef system = AXUIElementCreateSystemWide();
        id field = focused_in(system);
        CFRelease(system);
        if (!field && front > 0) {
            AXUIElementRef app = AXUIElementCreateApplication(front);
            field = focused_in(app);
            CFRelease(app);
        }
        if (!field) return NULL;
        AXUIElementSetMessagingTimeout((__bridge AXUIElementRef)field, ANSWER_SECONDS);
        return (AXUIElementRef)CFBridgingRetain(field);
    }
}

AXUIElementRef rk_insert_focused(void) {
    @autoreleasepool {
        return rk_focused_when(NSWorkspace.sharedWorkspace.frontmostApplication.processIdentifier);
    }
}

static void copy_name(NSString *from, uint8_t *to, size_t len) {
    if (![from getCString:(char *)to maxLength:len encoding:NSUTF8StringEncoding]) to[0] = 0;
}

void rk_insert_front(uint8_t *id, size_t id_len, uint8_t *name, size_t name_len) {
    @autoreleasepool {
        NSRunningApplication *front = NSWorkspace.sharedWorkspace.frontmostApplication;
        copy_name(front.bundleIdentifier ?: @"", id, id_len);
        copy_name(front.localizedName ?: @"", name, name_len);
    }
}

void rk_insert_release(AXUIElementRef field) {
    CFRelease(field);
}

bool rk_insert_is_secure(AXUIElementRef field) {
    @autoreleasepool {
        id subrole;
        AXError err = ask(field, kAXSubroleAttribute, &subrole);
        if (err == kAXErrorSuccess) return [subrole isEqual:(__bridge id)kAXSecureTextFieldSubrole];
        return err != kAXErrorNoValue && err != kAXErrorAttributeUnsupported;
    }
}

bool rk_insert_writable(AXUIElementRef field) {
    Boolean settable = false;
    return AXUIElementIsAttributeSettable(field, kAXSelectedTextAttribute, &settable) == kAXErrorSuccess && settable;
}

bool rk_insert_read(AXUIElementRef field, int64_t *count, int64_t *start, int64_t *selected) {
    @autoreleasepool {
        id characters, range;
        ask(field, kAXNumberOfCharactersAttribute, &characters);
        ask(field, kAXSelectedTextRangeAttribute, &range);
        if (![characters isKindOfClass:NSNumber.class]) return false;
        if (!range || CFGetTypeID((__bridge CFTypeRef)range) != AXValueGetTypeID()) return false;
        CFRange at;
        if (!AXValueGetValue((__bridge AXValueRef)range, kAXValueTypeCFRange, &at)) return false;
        *count = [characters longLongValue];
        *start = at.location;
        *selected = at.length;
        return true;
    }
}

static bool bounds_of(AXUIElementRef field, CFRange range, CGRect *bounds) {
    AXValueRef at = AXValueCreate(kAXValueTypeCFRange, &range);
    CFTypeRef value = NULL;
    AXError err = AXUIElementCopyParameterizedAttributeValue(field, kAXBoundsForRangeParameterizedAttribute, at, &value);
    CFRelease(at);
    if (err != kAXErrorSuccess) return false;
    id answer = CFBridgingRelease(value);
    if (CFGetTypeID((__bridge CFTypeRef)answer) != AXValueGetTypeID()) return false;
    return AXValueGetValue((__bridge AXValueRef)answer, kAXValueTypeCGRect, bounds) && bounds->size.height > 0;
}

static bool frame_of(AXUIElementRef field, CGRect *frame) {
    id position, size;
    ask(field, kAXPositionAttribute, &position);
    ask(field, kAXSizeAttribute, &size);
    if (!position || CFGetTypeID((__bridge CFTypeRef)position) != AXValueGetTypeID()) return false;
    if (!size || CFGetTypeID((__bridge CFTypeRef)size) != AXValueGetTypeID()) return false;
    return AXValueGetValue((__bridge AXValueRef)position, kAXValueTypeCGPoint, &frame->origin) &&
           AXValueGetValue((__bridge AXValueRef)size, kAXValueTypeCGSize, &frame->size) && frame->size.height > 0;
}

bool rk_insert_caret(AXUIElementRef field, double *x, double *y) {
    @autoreleasepool {
        int64_t count = 0, start = 0, selected = 0;
        CGRect found, frame;
        CGPoint at;
        bool framed = frame_of(field, &frame);
        bool known = false;
        if (rk_insert_read(field, &count, &start, &selected)) {
            CFIndex end = (CFIndex)(start + selected);
            if (bounds_of(field, CFRangeMake(end, 0), &found)) {
                at = CGPointMake(CGRectGetMinX(found), CGRectGetMidY(found));
                known = true;
            } else if (end > 0 && bounds_of(field, CFRangeMake(end - 1, 1), &found)) {
                at = CGPointMake(CGRectGetMaxX(found), CGRectGetMidY(found));
                known = true;
            }
        }
        if (known && framed) {
            known = CGRectContainsPoint(CGRectInset(frame, -NEAR_POINTS, -NEAR_POINTS), at);
            at.x = MIN(MAX(at.x, CGRectGetMinX(frame)), CGRectGetMaxX(frame));
            at.y = MIN(MAX(at.y, CGRectGetMinY(frame)), CGRectGetMaxY(frame));
        }
        if (!known) {
            if (!framed) return false;
            at = CGPointMake(CGRectGetMidX(frame), CGRectGetMidY(frame));
        }
        *x = at.x;
        *y = CGDisplayBounds(CGMainDisplayID()).size.height - at.y;
        return true;
    }
}

static id ask_about(AXUIElementRef field, CFStringRef what, CFTypeRef about) {
    CFTypeRef value = NULL;
    AXError err = AXUIElementCopyParameterizedAttributeValue(field, what, about, &value);
    return err == kAXErrorSuccess ? CFBridgingRelease(value) : nil;
}

static NSString *string_in(AXUIElementRef field, CFRange range) {
    id at = CFBridgingRelease(AXValueCreate(kAXValueTypeCFRange, &range));
    id there = ask_about(field, kAXStringForRangeParameterizedAttribute, (__bridge CFTypeRef)at);
    return [there isKindOfClass:NSString.class] ? there : nil;
}

bool rk_insert_has_text(AXUIElementRef field, int64_t start, const uint8_t *text, size_t len) {
    @autoreleasepool {
        NSString *wanted = rk_string_of(text, len);
        return wanted && [string_in(field, CFRangeMake(start, (CFIndex)wanted.length)) isEqualToString:wanted];
    }
}

bool rk_insert_text(AXUIElementRef field, int64_t start, int64_t length, uint8_t *text, size_t len) {
    @autoreleasepool {
        NSString *there = string_in(field, CFRangeMake(start, length));
        if (there.length != (NSUInteger)length) return false;
        NSUInteger used = 0;
        NSRange left;
        bool copied = [there getBytes:text maxLength:len - 1 usedLength:&used encoding:NSUTF8StringEncoding options:NSStringEncodingConversionAllowLossy range:NSMakeRange(0, there.length) remainingRange:&left];
        text[used] = 0;
        return copied && !left.length;
    }
}

static id start_of(id range) {
    if (!range || CFGetTypeID((__bridge CFTypeRef)range) != AXTextMarkerRangeGetTypeID()) return nil;
    return CFBridgingRelease(AXTextMarkerRangeCopyStartMarker((__bridge AXTextMarkerRangeRef)range));
}

bool rk_insert_starts_line(AXUIElementRef field) {
    @autoreleasepool {
        id selection;
        ask(field, CFSTR("AXSelectedTextMarkerRange"), &selection);
        id cursor = start_of(selection);
        if (!cursor) return false;
        id paragraph = start_of(ask_about(field, CFSTR("AXParagraphTextMarkerRangeForTextMarker"), (__bridge CFTypeRef)cursor));
        if (!paragraph) return false;
        id between = CFBridgingRelease(AXTextMarkerRangeCreate(NULL, (__bridge AXTextMarkerRef)paragraph, (__bridge AXTextMarkerRef)cursor));
        id length = ask_about(field, CFSTR("AXLengthForTextMarkerRange"), (__bridge CFTypeRef)between);
        return [length isKindOfClass:NSNumber.class] && [length longLongValue] == 0;
    }
}

bool rk_insert_editable(AXUIElementRef field) {
    Boolean settable = false;
    return AXUIElementIsAttributeSettable(field, kAXValueAttribute, &settable) == kAXErrorSuccess && settable;
}

void rk_insert_select(AXUIElementRef field, int64_t start, int64_t length) {
    CFRange range = CFRangeMake((CFIndex)start, (CFIndex)length);
    AXValueRef at = AXValueCreate(kAXValueTypeCFRange, &range);
    AXUIElementSetAttributeValue(field, kAXSelectedTextRangeAttribute, at);
    CFRelease(at);
}

bool rk_insert_replace(AXUIElementRef field, const uint8_t *text, size_t len) {
    @autoreleasepool {
        CFStringRef value = (__bridge CFStringRef)rk_string_of(text, len);
        return AXUIElementSetAttributeValue(field, kAXSelectedTextAttribute, value) != kAXErrorCannotComplete;
    }
}

static void save(RkClipboardLoan *loan) {
    NSMutableArray<NSPasteboardItem *> *saved = [NSMutableArray array];
    loan.complete = YES;
    for (NSPasteboardItem *item in loan.board.pasteboardItems) {
        NSPasteboardItem *copy = [NSPasteboardItem new];
        for (NSPasteboardType type in item.types) {
            NSData *data = [item dataForType:type];
            if (!data || ![copy setData:data forType:type]) loan.complete = NO;
        }
        if (copy.types.count) [saved addObject:copy];
    }
    loan.saved = saved;
}

RkLoan *rk_clipboard_lend(NSPasteboard *board, NSString *text, bool *lent) {
    RkClipboardLoan *loan = [RkClipboardLoan new];
    loan.board = board;
    save(loan);
    NSPasteboardItem *item = [NSPasteboardItem new];
    [item setString:text forType:NSPasteboardTypeString];
    [item setData:NSData.data forType:@"org.nspasteboard.TransientType"];
    [item setData:NSData.data forType:@"org.nspasteboard.ConcealedType"];
    [board clearContents];
    *lent = [board writeObjects:@[ item ]];
    loan.lentAt = board.changeCount;
    return (RkLoan *)CFBridgingRetain(loan);
}

RkLoan *rk_insert_lend(const uint8_t *text, size_t len, bool *lent) {
    @autoreleasepool {
        return rk_clipboard_lend(NSPasteboard.generalPasteboard, rk_string_of(text, len), lent);
    }
}

bool rk_insert_give_back(RkLoan *handle) {
    @autoreleasepool {
        RkClipboardLoan *loan = CFBridgingRelease(handle);
        if (loan.board.changeCount != loan.lentAt) return loan.complete;
        [loan.board clearContents];
        return (!loan.saved.count || [loan.board writeObjects:loan.saved]) && loan.complete;
    }
}

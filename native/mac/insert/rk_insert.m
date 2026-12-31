#import <Carbon/Carbon.h>

#include <unistd.h>

#import "rk_insert_parts.h"

static const float ANSWER_SECONDS = 0.5f; // How long an app may take to answer one question.
static const int CHECK_EVERY_MS = 20;
static const int WRITE_WAIT_MS = 300;
// Apps read the clipboard some time after the key press. Restoring it too soon
// would paste the old contents.
static const int PASTE_WAIT_MS = 600;

// ---- Asking a field

static AXError ask(AXUIElementRef of, CFStringRef what, id *answer) {
    CFTypeRef value = NULL;
    AXError err = AXUIElementCopyAttributeValue(of, what, &value);
    *answer = err == kAXErrorSuccess ? CFBridgingRelease(value) : nil;
    return err;
}

// What a field says about its text. ok is false if it does not say enough to
// confirm an insertion.
typedef struct {
    bool ok;
    CFIndex count;
    CFRange selected;
} Reading;

static Reading read_field(AXUIElementRef field) {
    Reading r = { 0 };
    id count, range;
    ask(field, kAXNumberOfCharactersAttribute, &count);
    ask(field, kAXSelectedTextRangeAttribute, &range);
    if (![count isKindOfClass:NSNumber.class]) return r;
    if (!range || CFGetTypeID((__bridge CFTypeRef)range) != AXValueGetTypeID()) return r;
    r.ok = AXValueGetValue((__bridge AXValueRef)range, kAXValueTypeCFRange, &r.selected);
    r.count = [count longValue];
    return r;
}

static bool same(Reading a, Reading b) {
    return a.ok && b.ok && a.count == b.count && a.selected.location == b.selected.location && a.selected.length == b.selected.length;
}

// True if text now stands where the selection was, and the length agrees.
static bool holds(AXUIElementRef field, Reading before, NSString *text) {
    CFIndex len = (CFIndex)text.length;
    Reading now = read_field(field);
    if (!now.ok || now.count != before.count - before.selected.length + len) return false;
    CFRange range = CFRangeMake(before.selected.location, len);
    AXValueRef at = AXValueCreate(kAXValueTypeCFRange, &range);
    CFTypeRef value = NULL;
    AXError err = AXUIElementCopyParameterizedAttributeValue(field, kAXStringForRangeParameterizedAttribute, at, &value);
    CFRelease(at);
    id there = err == kAXErrorSuccess ? CFBridgingRelease(value) : nil;
    return [there isKindOfClass:NSString.class] && [there isEqualToString:text];
}

static bool wait_until_holds(AXUIElementRef field, Reading before, NSString *text, int ms) {
    for (int waited = 0;; waited += CHECK_EVERY_MS) {
        if (holds(field, before, text)) return true;
        if (waited >= ms) return false;
        usleep(CHECK_EVERY_MS * 1000);
    }
}

bool rk_field_is_secure(AXUIElementRef field) {
    id subrole;
    AXError err = ask(field, kAXSubroleAttribute, &subrole);
    if (err == kAXErrorSuccess) return [subrole isEqual:(__bridge id)kAXSecureTextFieldSubrole];
    // Most fields have no subrole. Any other error means the field did not say.
    return err != kAXErrorNoValue && err != kAXErrorAttributeUnsupported;
}

// ---- Finding the field

static id focused_in(AXUIElementRef of) {
    id field;
    AXUIElementSetMessagingTimeout(of, ANSWER_SECONDS);
    ask(of, kAXFocusedUIElementAttribute, &field);
    return field;
}

static id focused_field(void) {
    AXUIElementRef system = AXUIElementCreateSystemWide();
    id field = focused_in(system);
    CFRelease(system);
    if (field) return field;
    NSRunningApplication *front = NSWorkspace.sharedWorkspace.frontmostApplication;
    if (!front) return nil;
    AXUIElementRef app = AXUIElementCreateApplication(front.processIdentifier);
    field = focused_in(app);
    CFRelease(app);
    return field;
}

// Finds the focused field and says whether text may go into it. Returns DONE
// if it may. The field stays nil if the app does not describe one: Chrome does
// this until a screen reader asks. Secure input is then the only sign of a
// password field.
static RkInsertStep find_field(id *field) {
    *field = nil;
    if (!AXIsProcessTrusted()) return RK_INSERT_NOT_ALLOWED;
    if (IsSecureEventInputEnabled()) return RK_INSERT_REFUSED;
    *field = focused_field();
    if (!*field) return RK_INSERT_DONE;
    AXUIElementSetMessagingTimeout((__bridge AXUIElementRef)*field, ANSWER_SECONDS);
    return rk_field_is_secure((__bridge AXUIElementRef)*field) ? RK_INSERT_REFUSED : RK_INSERT_DONE;
}

static NSString *string_of(const uint8_t *text, size_t len) {
    return [[NSString alloc] initWithBytes:text length:len encoding:NSUTF8StringEncoding];
}

bool rk_insert_allowed(bool ask_for_it) {
    @autoreleasepool {
        return AXIsProcessTrustedWithOptions((__bridge CFDictionaryRef) @{ (__bridge id)kAXTrustedCheckOptionPrompt : @(ask_for_it) });
    }
}

// ---- Accessibility

RkInsertStep rk_field_write(AXUIElementRef field, NSString *text) {
    Boolean settable = false;
    if (AXUIElementIsAttributeSettable(field, kAXSelectedTextAttribute, &settable) != kAXErrorSuccess || !settable) return RK_INSERT_NOTHING;
    Reading before = read_field(field);
    if (!before.ok) return RK_INSERT_NOTHING;
    AXError err = AXUIElementSetAttributeValue(field, kAXSelectedTextAttribute, (__bridge CFStringRef)text);
    // Some apps say yes and do nothing, so only the text itself counts.
    if (wait_until_holds(field, before, text, WRITE_WAIT_MS)) return RK_INSERT_DONE;
    // An app that was too slow to answer may still insert it later.
    if (err == kAXErrorCannotComplete) return RK_INSERT_UNCLEAR;
    return same(before, read_field(field)) ? RK_INSERT_NOTHING : RK_INSERT_UNCLEAR;
}

RkInsertStep rk_insert_write(const uint8_t *text, size_t len) {
    @autoreleasepool {
        id field;
        RkInsertStep found = find_field(&field);
        if (found != RK_INSERT_DONE) return found;
        NSString *s = string_of(text, len);
        if (!field || !s.length) return RK_INSERT_NOTHING;
        return rk_field_write((__bridge AXUIElementRef)field, s);
    }
}

// ---- Clipboard

NSArray<NSPasteboardItem *> *rk_clipboard_save(NSPasteboard *board, bool *complete) {
    NSMutableArray<NSPasteboardItem *> *saved = [NSMutableArray array];
    *complete = true;
    for (NSPasteboardItem *item in board.pasteboardItems) {
        NSPasteboardItem *copy = [NSPasteboardItem new];
        for (NSPasteboardType type in item.types) {
            NSData *data = [item dataForType:type];
            if (!data || ![copy setData:data forType:type]) *complete = false;
        }
        if (copy.types.count) [saved addObject:copy];
    }
    return saved;
}

bool rk_clipboard_lend(NSPasteboard *board, NSString *text) {
    NSPasteboardItem *item = [NSPasteboardItem new];
    [item setString:text forType:NSPasteboardTypeString];
    // See nspasteboard.org.
    [item setData:NSData.data forType:@"org.nspasteboard.TransientType"];
    [item setData:NSData.data forType:@"org.nspasteboard.ConcealedType"];
    [board clearContents];
    return [board writeObjects:@[ item ]];
}

bool rk_clipboard_restore(NSPasteboard *board, NSArray<NSPasteboardItem *> *saved, NSInteger lent) {
    if (board.changeCount != lent) return true;
    [board clearContents];
    return !saved.count || [board writeObjects:saved];
}

// ---- Paste

// V by its place on a QWERTY keyboard. Other layouts are for task 1.5.
static bool press_paste(void) {
    CGEventSourceRef source = CGEventSourceCreate(kCGEventSourceStatePrivate);
    CGEventRef down = CGEventCreateKeyboardEvent(source, kVK_ANSI_V, true);
    CGEventRef up = CGEventCreateKeyboardEvent(source, kVK_ANSI_V, false);
    bool ok = down && up;
    if (ok) {
        // Command alone, whatever else is held down.
        CGEventSetFlags(down, kCGEventFlagMaskCommand);
        CGEventSetFlags(up, kCGEventFlagMaskCommand);
        CGEventPost(kCGSessionEventTap, down);
        CGEventPost(kCGSessionEventTap, up);
    }
    if (down) CFRelease(down);
    if (up) CFRelease(up);
    if (source) CFRelease(source);
    return ok;
}

RkInsertStep rk_insert_paste(const uint8_t *text, size_t len, bool *clipboard_kept) {
    *clipboard_kept = true;
    @autoreleasepool {
        id field;
        RkInsertStep found = find_field(&field);
        if (found != RK_INSERT_DONE) return found;
        NSString *s = string_of(text, len);
        if (!s.length) return RK_INSERT_NOTHING;
        Reading before = field ? read_field((__bridge AXUIElementRef)field) : (Reading){ 0 };

        NSPasteboard *board = NSPasteboard.generalPasteboard;
        bool complete;
        NSArray<NSPasteboardItem *> *saved = rk_clipboard_save(board, &complete);
        RkInsertStep step = RK_INSERT_NOTHING;
        bool lent = rk_clipboard_lend(board, s);
        NSInteger count = board.changeCount;
        if (lent) {
            // Reading the clipboard can take a while, so look again.
            id still;
            step = find_field(&still);
            if (step == RK_INSERT_DONE) step = press_paste() ? RK_INSERT_UNCLEAR : RK_INSERT_NOTHING;
        }
        if (step == RK_INSERT_UNCLEAR) {
            if (!before.ok) usleep(PASTE_WAIT_MS * 1000);
            else if (wait_until_holds((__bridge AXUIElementRef)field, before, s, PASTE_WAIT_MS)) step = RK_INSERT_DONE;
        }
        *clipboard_kept = rk_clipboard_restore(board, saved, count) && complete;
        return step;
    }
}

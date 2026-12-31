#include "rk_insert_fixture.h"

#include <unistd.h>

#import "rk_insert_parts.h"

@interface RkFixtureView : NSTextView
@property RkFixtureField kind;
@end

@implementation RkFixtureView
- (void)setAccessibilitySelectedText:(NSString *)text {
    if (self.kind == RK_FIXTURE_IGNORES) return;
    [super setAccessibilitySelectedText:self.kind == RK_FIXTURE_CHANGES ? [text stringByAppendingString:@"!"] : text];
}
@end

static NSString *string_of(const uint8_t *text, size_t len) {
    return [[NSString alloc] initWithBytes:text length:len encoding:NSUTF8StringEncoding];
}

static NSWindow *window_with(NSView *view) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:NSApplicationActivationPolicyProhibited];
        [NSApp finishLaunching]; // Accessibility does not answer before this.
    });
    // Accessibility lists only windows that are on screen.
    NSWindow *window = [[NSWindow alloc] initWithContentRect:NSMakeRect(-9000, -9000, 300, 200) styleMask:NSWindowStyleMaskBorderless backing:NSBackingStoreBuffered defer:NO];
    window.releasedWhenClosed = NO;
    window.alphaValue = 0;
    [window.contentView addSubview:view];
    [window orderBack:nil];
    return window;
}

// By role, as only the app in front has a focused field.
static id find(AXUIElementRef from, NSString *role, int depth) {
    CFTypeRef value = NULL;
    if (AXUIElementCopyAttributeValue(from, kAXRoleAttribute, &value) == kAXErrorSuccess && [CFBridgingRelease(value) isEqual:role]) return (__bridge id)from;
    value = NULL;
    if (!depth || AXUIElementCopyAttributeValue(from, kAXChildrenAttribute, &value) != kAXErrorSuccess) return nil;
    for (id child in (NSArray *)CFBridgingRelease(value)) {
        id found = find((__bridge AXUIElementRef)child, role, depth - 1);
        if (found) return found;
    }
    return nil;
}

static id our_field(CFStringRef role) {
    AXUIElementRef app = AXUIElementCreateApplication(getpid());
    id field = find(app, (__bridge NSString *)role, 4);
    CFRelease(app);
    NSCAssert(field, @"the fixture's field was not found");
    return field;
}

RkInsertStep rk_insert_fixture_write(RkFixtureField kind, const uint8_t *before, size_t before_len, size_t from, size_t selected,
                                     const uint8_t *text, size_t len, const uint8_t *after, size_t after_len, bool *right) {
    @autoreleasepool {
        RkFixtureView *view = [[RkFixtureView alloc] initWithFrame:NSMakeRect(0, 0, 300, 200)];
        view.kind = kind;
        view.string = string_of(before, before_len);
        view.selectedRange = NSMakeRange(from, selected);
        view.editable = kind != RK_FIXTURE_LOCKED;
        NSWindow *window = window_with(view);
        RkInsertStep step = rk_field_write((__bridge AXUIElementRef)our_field(kAXTextAreaRole), string_of(text, len));
        *right = [view.string isEqualToString:string_of(after, after_len)];
        [window close];
        return step;
    }
}

bool rk_insert_fixture_is_secure(bool password) {
    @autoreleasepool {
        NSRect frame = NSMakeRect(0, 0, 200, 30);
        NSWindow *window = window_with(password ? [[NSSecureTextField alloc] initWithFrame:frame] : [[NSTextField alloc] initWithFrame:frame]);
        bool secure = rk_field_is_secure((__bridge AXUIElementRef)our_field(kAXTextFieldRole));
        [window close];
        return secure;
    }
}

static NSArray *contents(NSPasteboard *board) {
    NSMutableArray *all = [NSMutableArray array];
    for (NSPasteboardItem *item in board.pasteboardItems) {
        NSMutableDictionary *formats = [NSMutableDictionary dictionary];
        for (NSPasteboardType type in item.types) formats[type] = [item dataForType:type];
        [all addObject:formats];
    }
    return all;
}

bool rk_insert_fixture_clipboard_returns(size_t count) {
    @autoreleasepool {
        NSPasteboard *board = [NSPasteboard pasteboardWithUniqueName];
        NSMutableArray *items = [NSMutableArray array];
        for (size_t i = 0; i < count; i++) {
            NSPasteboardItem *item = [NSPasteboardItem new];
            [item setString:[NSString stringWithFormat:@"item %zu", i] forType:NSPasteboardTypeString];
            [item setData:[NSData dataWithBytes:&i length:sizeof i] forType:NSPasteboardTypePNG];
            [items addObject:item];
        }
        [board clearContents];
        if (count) [board writeObjects:items];
        NSArray *before = contents(board);

        bool complete;
        NSArray *saved = rk_clipboard_save(board, &complete);
        bool lent = rk_clipboard_lend(board, @"नमस्ते") && [[board stringForType:NSPasteboardTypeString] isEqualToString:@"नमस्ते"];
        bool restored = rk_clipboard_restore(board, saved, board.changeCount);
        bool same = before.count == count && [contents(board) isEqual:before];
        [board releaseGlobally];
        return complete && lent && restored && same;
    }
}

bool rk_insert_fixture_newer_copy_stays(void) {
    @autoreleasepool {
        NSPasteboard *board = [NSPasteboard pasteboardWithUniqueName];
        [board clearContents];
        [board setString:@"old" forType:NSPasteboardTypeString];
        bool complete;
        NSArray *saved = rk_clipboard_save(board, &complete);
        rk_clipboard_lend(board, @"lent");
        NSInteger lent = board.changeCount;
        [board clearContents];
        [board setString:@"newer" forType:NSPasteboardTypeString];
        bool stays = rk_clipboard_restore(board, saved, lent) && [[board stringForType:NSPasteboardTypeString] isEqualToString:@"newer"];
        [board releaseGlobally];
        return stays;
    }
}

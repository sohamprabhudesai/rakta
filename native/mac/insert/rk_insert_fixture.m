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

static NSWindow *window_with(NSView *view) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:NSApplicationActivationPolicyProhibited];
        [NSApp finishLaunching];
    });
    NSWindow *window = [[NSWindow alloc] initWithContentRect:NSMakeRect(-9000, -9000, 300, 200) styleMask:NSWindowStyleMaskBorderless backing:NSBackingStoreBuffered defer:NO];
    window.releasedWhenClosed = NO;
    window.alphaValue = 0;
    [window.contentView addSubview:view];
    [window orderBack:nil];
    return window;
}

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

RkFixture *rk_insert_fixture_open(RkFixtureField kind, const uint8_t *before, size_t len, size_t from, size_t selected) {
    @autoreleasepool {
        RkFixtureView *view = [[RkFixtureView alloc] initWithFrame:NSMakeRect(0, 0, 300, 200)];
        view.kind = kind;
        view.string = rk_string_of(before, len);
        view.selectedRange = NSMakeRange(from, selected);
        view.editable = kind != RK_FIXTURE_LOCKED;
        return (RkFixture *)CFBridgingRetain(window_with(view));
    }
}

RkFixture *rk_insert_fixture_open_line(bool password) {
    @autoreleasepool {
        NSRect frame = NSMakeRect(0, 0, 200, 30);
        return (RkFixture *)CFBridgingRetain(window_with(password ? [[NSSecureTextField alloc] initWithFrame:frame] : [[NSTextField alloc] initWithFrame:frame]));
    }
}

AXUIElementRef rk_insert_fixture_field(bool line) {
    @autoreleasepool {
        return (AXUIElementRef)CFBridgingRetain(our_field(line ? kAXTextFieldRole : kAXTextAreaRole));
    }
}

bool rk_insert_fixture_holds(RkFixture *fixture, const uint8_t *text, size_t len) {
    @autoreleasepool {
        NSTextView *view = ((__bridge NSWindow *)(void *)fixture).contentView.subviews.firstObject;
        return [view.string isEqualToString:rk_string_of(text, len)];
    }
}

void rk_insert_fixture_close(RkFixture *fixture) {
    @autoreleasepool {
        NSWindow *window = CFBridgingRelease(fixture);
        [window close];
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

        bool lent;
        RkLoan *loan = rk_clipboard_lend(board, @"नमस्ते", &lent);
        lent = lent && [[board stringForType:NSPasteboardTypeString] isEqualToString:@"नमस्ते"];
        bool restored = rk_insert_give_back(loan);
        bool same = before.count == count && [contents(board) isEqual:before];
        [board releaseGlobally];
        return lent && restored && same;
    }
}

bool rk_insert_fixture_newer_copy_stays(void) {
    @autoreleasepool {
        NSPasteboard *board = [NSPasteboard pasteboardWithUniqueName];
        [board clearContents];
        [board setString:@"old" forType:NSPasteboardTypeString];
        bool lent;
        RkLoan *loan = rk_clipboard_lend(board, @"lent", &lent);
        [board clearContents];
        [board setString:@"newer" forType:NSPasteboardTypeString];
        bool stays = rk_insert_give_back(loan) && lent && [[board stringForType:NSPasteboardTypeString] isEqualToString:@"newer"];
        [board releaseGlobally];
        return stays;
    }
}

bool rk_insert_fixture_asks_itself(void) {
    AXUIElementRef field = rk_focused_when(getpid());
    if (field) CFRelease(field);
    return field != NULL;
}

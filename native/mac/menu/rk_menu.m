#include "rk_menu.h"

#import <AppKit/AppKit.h>
#import <ServiceManagement/ServiceManagement.h>

static const CGFloat ICON_PT = 18;
static bool open_asked;
static bool login_offered;
static const double FROM_RIGHT_PT = 300;
static NSString *const ICON_NAME = @"Rakta";
static int32_t picked[RK_MENU_GROUPS] = {-1, -1};
static int32_t acted = -1;

static NSString *string_of(const uint8_t *text, size_t len) {
    NSString *string = [[NSString alloc] initWithBytes:text length:len encoding:NSUTF8StringEncoding];
    return string ? string : @"";
}

@interface RkNote : NSObject
@property(nonatomic) NSAlert *box;
@end

static RkNote *note;

@implementation RkNote
- (void)close:(id)sender {
    (void)sender;
    [self.box.window orderOut:nil];
    if (note == self) note = nil;
}
@end

static void alert(NSString *title, NSString *text) {
    [NSApplication sharedApplication];
    if (NSApp.activationPolicy == NSApplicationActivationPolicyProhibited) {
        [NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
    }
    [note close:nil];
    RkNote *next = [[RkNote alloc] init];
    next.box = [[NSAlert alloc] init];
    next.box.messageText = title;
    next.box.informativeText = text;
    NSButton *button = [next.box addButtonWithTitle:@"OK"];
    button.target = next;
    button.action = @selector(close:);
    [next.box layout];
    note = next;
    NSWindow *window = next.box.window;
    window.level = NSModalPanelWindowLevel;
    [window center];
    [NSApp activateIgnoringOtherApps:YES];
    [window makeKeyAndOrderFront:nil];
}

int32_t rk_menu_login(void) {
    @autoreleasepool {
        if (!login_offered) return RK_MENU_LOGIN_NONE;
        switch (SMAppService.mainAppService.status) {
            case SMAppServiceStatusEnabled:
                return RK_MENU_LOGIN_ON;
            case SMAppServiceStatusRequiresApproval:
                return RK_MENU_LOGIN_BLOCKED;
            default:
                return RK_MENU_LOGIN_OFF;
        }
    }
}

void rk_menu_set_login(bool on) {
    @autoreleasepool {
        if (!login_offered) return;
        SMAppService *service = SMAppService.mainAppService;
        if (service.status == SMAppServiceStatusRequiresApproval) {
            [SMAppService openSystemSettingsLoginItems];
            return;
        }
        if (on == (service.status == SMAppServiceStatusEnabled)) return;
        NSError *error = nil;
        bool done = on ? [service registerAndReturnError:&error] : [service unregisterAndReturnError:&error];
        if (service.status == SMAppServiceStatusRequiresApproval) {
            [SMAppService openSystemSettingsLoginItems];
        } else if (!done) {
            alert(@"Open at Login could not be changed", error.localizedDescription);
        }
    }
}

void rk_menu_open_settings(uint32_t pane) {
    @autoreleasepool {
        if (pane == RK_MENU_NO_PANE) return;
        NSString *name = pane == RK_MENU_MICROPHONE ? @"Privacy_Microphone" : @"Privacy_Accessibility";
        NSString *link = [@"x-apple.systempreferences:com.apple.preference.security?" stringByAppendingString:name];
        [NSWorkspace.sharedWorkspace openURL:[NSURL URLWithString:link]];
    }
}

@interface RkMenu : NSObject <NSMenuDelegate>
@property(nonatomic) NSStatusItem *item;
@property(nonatomic) NSMenuItem *status;
@property(nonatomic) NSMenuItem *settings;
@property(nonatomic) NSMenuItem *login;
@property(nonatomic) NSMenuItem *tail;
@property(nonatomic) NSMutableArray<NSMenu *> *groups;
@property(nonatomic) NSMutableArray<NSMenuItem *> *actions;
@property(nonatomic) uint32_t pane;
@end

@implementation RkMenu
- (void)menuNeedsUpdate:(NSMenu *)menu {
    (void)menu;
    int32_t login = rk_menu_login();
    self.login.state = login == RK_MENU_LOGIN_ON       ? NSControlStateValueOn
                       : login == RK_MENU_LOGIN_BLOCKED ? NSControlStateValueMixed
                                                        : NSControlStateValueOff;
}

- (void)openWindow:(id)sender {
    (void)sender;
    open_asked = true;
}

- (void)reopen:(NSAppleEventDescriptor *)event reply:(NSAppleEventDescriptor *)reply {
    (void)event;
    (void)reply;
    open_asked = true;
}

- (void)openSettings:(id)sender {
    (void)sender;
    rk_menu_open_settings(self.pane);
}

- (void)pick:(NSMenuItem *)sender {
    NSUInteger group = [self.groups indexOfObject:sender.menu];
    if (group < RK_MENU_GROUPS) picked[group] = (int32_t)[sender.menu indexOfItem:sender];
}

- (void)act:(NSMenuItem *)sender {
    acted = (int32_t)[self.actions indexOfObject:sender];
}

- (void)toggleLogin:(id)sender {
    (void)sender;
    rk_menu_set_login(rk_menu_login() != RK_MENU_LOGIN_ON);
}
@end

static RkMenu *shown;

static void ask_for_place(void) {
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    NSString *key = [@"NSStatusItem Preferred Position " stringByAppendingString:ICON_NAME];
    if (![defaults objectForKey:key]) [defaults setDouble:FROM_RIGHT_PT forKey:key];
}

bool rk_menu_open(const uint8_t *icon, size_t icon_len, bool can_open_at_login) {
    @autoreleasepool {
        if (shown) return true;
        login_offered = can_open_at_login;
        RkMenu *owner = [[RkMenu alloc] init];
        ask_for_place();
        owner.item = [NSStatusBar.systemStatusBar statusItemWithLength:NSVariableStatusItemLength];
        owner.item.autosaveName = ICON_NAME;
        NSStatusBarButton *button = owner.item.button;
        if (!button) return false;
        NSImage *image = [[NSImage alloc] initWithContentsOfFile:string_of(icon, icon_len)];
        if (image.valid) {
            image.size = NSMakeSize(ICON_PT, ICON_PT);
            image.template = YES;
            image.accessibilityDescription = @"Rakta";
            button.image = image;
        } else {
            button.title = @"Rakta";
        }
        button.toolTip = @"Rakta";

        NSMenu *menu = [[NSMenu alloc] init];
        menu.delegate = owner;
        owner.status = [menu addItemWithTitle:@"Starting" action:nil keyEquivalent:@""];
        owner.settings = [menu addItemWithTitle:@"Open System Settings…"
                                         action:@selector(openSettings:)
                                  keyEquivalent:@""];
        owner.settings.target = owner;
        owner.settings.hidden = YES;
        [menu addItem:NSMenuItem.separatorItem];
        NSMenuItem *open = [menu addItemWithTitle:@"Open Rakta" action:@selector(openWindow:) keyEquivalent:@""];
        open.target = owner;
        owner.groups = [NSMutableArray array];
        owner.actions = [NSMutableArray array];
        owner.tail = NSMenuItem.separatorItem;
        [menu addItem:owner.tail];
        if (can_open_at_login) {
            owner.login = [menu addItemWithTitle:@"Open at Login" action:@selector(toggleLogin:) keyEquivalent:@""];
            owner.login.target = owner;
        }
        NSMenuItem *quit = [menu addItemWithTitle:@"Quit Rakta" action:@selector(terminate:) keyEquivalent:@"q"];
        quit.target = NSApp;
        owner.item.menu = menu;
        shown = owner;
        [NSAppleEventManager.sharedAppleEventManager setEventHandler:owner
                                                         andSelector:@selector(reopen:reply:)
                                                       forEventClass:kCoreEventClass
                                                          andEventID:kAEReopenApplication];
        return true;
    }
}

void rk_menu_show(const uint8_t *text, size_t len, bool problem, uint32_t pane) {
    @autoreleasepool {
        if (!shown) return;
        NSString *line = string_of(text, len);
        shown.status.title = line;
        shown.pane = pane;
        shown.settings.hidden = pane == RK_MENU_NO_PANE;
        NSStatusBarButton *button = shown.item.button;
        button.toolTip = [@"Rakta: " stringByAppendingString:line];
        button.imagePosition = NSImageLeading;
        if (button.image) button.title = problem ? @"!" : @"";
    }
}

void rk_menu_offer(uint32_t group, const uint8_t *title, size_t len) {
    @autoreleasepool {
        if (!shown || group != shown.groups.count || group >= RK_MENU_GROUPS) return;
        NSString *name = string_of(title, len);
        NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:name action:nil keyEquivalent:@""];
        item.submenu = [[NSMenu alloc] initWithTitle:name];
        [shown.groups addObject:item.submenu];
        NSMenu *menu = shown.item.menu;
        [menu insertItem:item atIndex:[menu indexOfItem:shown.tail]];
    }
}

void rk_menu_choice(uint32_t group, const uint8_t *name, size_t len) {
    @autoreleasepool {
        if (!shown || group >= shown.groups.count) return;
        NSMenuItem *item = [shown.groups[group] addItemWithTitle:string_of(name, len)
                                                         action:@selector(pick:)
                                                  keyEquivalent:@""];
        item.target = shown;
    }
}

void rk_menu_tick(uint32_t group, uint32_t choice, bool on) {
    @autoreleasepool {
        if (!shown || group >= shown.groups.count) return;
        NSMenuItem *item = [shown.groups[group] itemAtIndex:choice];
        item.state = on ? NSControlStateValueOn : NSControlStateValueOff;
    }
}

bool rk_menu_opened(void) {
    bool asked = open_asked;
    open_asked = false;
    return asked;
}

void rk_menu_step_back(void) {
    @autoreleasepool {
        [NSApp hide:nil];
    }
}

int32_t rk_menu_chosen(uint32_t group) {
    if (group >= RK_MENU_GROUPS) return -1;
    int32_t choice = picked[group];
    picked[group] = -1;
    return choice;
}

void rk_menu_action(const uint8_t *name, size_t len) {
    @autoreleasepool {
        if (!shown) return;
        NSMenu *menu = shown.item.menu;
        NSMenuItem *item = [menu insertItemWithTitle:string_of(name, len)
                                              action:@selector(act:)
                                       keyEquivalent:@""
                                             atIndex:[menu indexOfItem:shown.tail]];
        item.target = shown;
        [shown.actions addObject:item];
    }
}

int32_t rk_menu_acted(void) {
    int32_t action = acted;
    acted = -1;
    return action;
}

void rk_menu_alert(const uint8_t *title, size_t title_len, const uint8_t *text, size_t text_len, bool wait) {
    @autoreleasepool {
        alert(string_of(title, title_len), string_of(text, text_len));
        while (wait && note) {
            @autoreleasepool {
                NSEvent *event = [NSApp nextEventMatchingMask:NSEventMaskAny
                                                    untilDate:NSDate.distantFuture
                                                       inMode:NSDefaultRunLoopMode
                                                      dequeue:YES];
                if (event) [NSApp sendEvent:event];
            }
        }
    }
}

void rk_menu_dismiss(void) {
    @autoreleasepool {
        [note close:nil];
    }
}

void rk_menu_close(void) {
    @autoreleasepool {
        if (!shown) return;
        [NSStatusBar.systemStatusBar removeStatusItem:shown.item];
        shown = nil;
    }
}

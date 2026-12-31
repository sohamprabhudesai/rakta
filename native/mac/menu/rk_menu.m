#include "rk_menu.h"

#import <AppKit/AppKit.h>
#import <ServiceManagement/ServiceManagement.h>

static const CGFloat ICON_PT = 18;

static NSString *string_of(const uint8_t *text, size_t len) {
    NSString *string = [[NSString alloc] initWithBytes:text length:len encoding:NSUTF8StringEncoding];
    return string ? string : @"";
}

static void alert(NSString *title, NSString *text) {
    [NSApplication sharedApplication];
    if (NSApp.activationPolicy == NSApplicationActivationPolicyProhibited) {
        [NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
    }
    [NSApp activateIgnoringOtherApps:YES];
    NSAlert *box = [[NSAlert alloc] init];
    box.messageText = title;
    box.informativeText = text;
    [box runModal];
}

@interface RkMenu : NSObject <NSMenuDelegate>
@property(nonatomic) NSStatusItem *item;
@property(nonatomic) NSMenuItem *status;
@property(nonatomic) NSMenuItem *settings;
@property(nonatomic) NSMenuItem *login;
@property(nonatomic) uint32_t pane;
@end

@implementation RkMenu
- (void)menuNeedsUpdate:(NSMenu *)menu {
    (void)menu;
    switch (SMAppService.mainAppService.status) {
        case SMAppServiceStatusEnabled:
            self.login.state = NSControlStateValueOn;
            break;
        case SMAppServiceStatusRequiresApproval:
            self.login.state = NSControlStateValueMixed;
            break;
        default:
            self.login.state = NSControlStateValueOff;
    }
}

- (void)openSettings:(id)sender {
    (void)sender;
    NSString *name = self.pane == RK_MENU_MICROPHONE ? @"Privacy_Microphone" : @"Privacy_Accessibility";
    NSString *link = [@"x-apple.systempreferences:com.apple.preference.security?" stringByAppendingString:name];
    [NSWorkspace.sharedWorkspace openURL:[NSURL URLWithString:link]];
}

- (void)toggleLogin:(id)sender {
    (void)sender;
    SMAppService *service = SMAppService.mainAppService;
    if (service.status == SMAppServiceStatusRequiresApproval) {
        [SMAppService openSystemSettingsLoginItems];
        return;
    }
    NSError *error = nil;
    bool on = service.status == SMAppServiceStatusEnabled;
    bool done = on ? [service unregisterAndReturnError:&error] : [service registerAndReturnError:&error];
    if (service.status == SMAppServiceStatusRequiresApproval) {
        [SMAppService openSystemSettingsLoginItems];
    } else if (!done) {
        alert(@"Open at Login could not be changed", error.localizedDescription);
    }
}
@end

static RkMenu *shown;

bool rk_menu_open(const uint8_t *icon, size_t icon_len, bool can_open_at_login) {
    @autoreleasepool {
        if (shown) return true;
        RkMenu *owner = [[RkMenu alloc] init];
        owner.item = [NSStatusBar.systemStatusBar statusItemWithLength:NSVariableStatusItemLength];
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
        if (can_open_at_login) {
            owner.login = [menu addItemWithTitle:@"Open at Login" action:@selector(toggleLogin:) keyEquivalent:@""];
            owner.login.target = owner;
        }
        NSMenuItem *quit = [menu addItemWithTitle:@"Quit Rakta" action:@selector(terminate:) keyEquivalent:@"q"];
        quit.target = NSApp;
        owner.item.menu = menu;
        shown = owner;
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

void rk_menu_alert(const uint8_t *title, size_t title_len, const uint8_t *text, size_t text_len) {
    @autoreleasepool {
        alert(string_of(title, title_len), string_of(text, text_len));
    }
}

void rk_menu_close(void) {
    @autoreleasepool {
        if (!shown) return;
        [NSStatusBar.systemStatusBar removeStatusItem:shown.item];
        shown = nil;
    }
}

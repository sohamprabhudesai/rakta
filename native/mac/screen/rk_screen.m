#include "rk_screen.h"

#import <AppKit/AppKit.h>

bool rk_screen_reduce_motion(void) {
    @autoreleasepool {
        return NSWorkspace.sharedWorkspace.accessibilityDisplayShouldReduceMotion;
    }
}

bool rk_screen_mouse_down(void) {
    @autoreleasepool {
        return NSApp.isActive && NSEvent.pressedMouseButtons != 0;
    }
}

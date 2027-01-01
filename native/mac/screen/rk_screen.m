#include "rk_screen.h"

#import <AppKit/AppKit.h>

static const float VOLUME = 0.5f;
static NSSound *start_sound;
static NSSound *stop_sound;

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

static NSSound *sound_named(NSString *name) {
    NSSound *sound = [NSSound soundNamed:name];
    sound.volume = VOLUME;
    return sound;
}

bool rk_screen_load_sounds(void) {
    @autoreleasepool {
        if (!start_sound) start_sound = sound_named(@"Tink");
        if (!stop_sound) stop_sound = sound_named(@"Pop");
        return start_sound && stop_sound;
    }
}

void rk_screen_play_sound(bool start) {
    @autoreleasepool {
        rk_screen_load_sounds();
        NSSound *sound = start ? start_sound : stop_sound;
        if (sound.playing) [sound stop];
        [sound play];
    }
}

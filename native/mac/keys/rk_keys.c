#include "rk_keys.h"

#include <ApplicationServices/ApplicationServices.h>
#include <dispatch/dispatch.h>
#include <pthread.h>
#include <stdlib.h>
#include <time.h>

enum { FN_KEY = 63, GLOBE_KEY = 179, QUEUE_SIZE = 64 };

static const CGEventFlags MODIFIERS = kCGEventFlagMaskAlphaShift | kCGEventFlagMaskShift | kCGEventFlagMaskControl |
                                      kCGEventFlagMaskAlternate | kCGEventFlagMaskCommand;

typedef struct {
    int32_t kind;
    uint64_t at_ns;
} Event;

struct RkKeys {
    // Used only by the thread that feeds events.
    bool fn_held;
    bool other_reported;
    CGEventFlags modifiers;

    // Set by rk_keys_start.
    CFMachPortRef tap;
    CFRunLoopRef loop;
    pthread_t thread;
    dispatch_semaphore_t ready;

    // Guarded by lock.
    pthread_mutex_t lock;
    pthread_cond_t arrived;
    Event queue[QUEUE_SIZE];
    size_t first, count;
};

static uint64_t now_ns(void) {
    return clock_gettime_nsec_np(CLOCK_UPTIME_RAW);
}

// Drops the oldest event when full, so the latest release always gets through.
static void report(RkKeys *keys, int32_t kind, uint64_t at_ns) {
    pthread_mutex_lock(&keys->lock);
    if (keys->count == QUEUE_SIZE) {
        keys->first = (keys->first + 1) % QUEUE_SIZE;
        keys->count--;
    }
    keys->queue[(keys->first + keys->count++) % QUEUE_SIZE] = (Event){kind, at_ns};
    pthread_cond_signal(&keys->arrived);
    pthread_mutex_unlock(&keys->lock);
}

static void set_fn(RkKeys *keys, bool held, uint64_t at_ns) {
    if (held == keys->fn_held) return;
    keys->fn_held = held;
    keys->other_reported = false;
    report(keys, held ? RK_KEYS_DOWN : RK_KEYS_UP, at_ns);
}

void rk_keys_feed(RkKeys *keys, uint32_t type, int64_t code, uint64_t flags, uint64_t at_ns) {
    bool pressed = false;
    if (type == kCGEventFlagsChanged) {
        CGEventFlags modifiers = flags & MODIFIERS;
        pressed = (modifiers & ~keys->modifiers) != 0;
        keys->modifiers = modifiers;
        // Only Fn's own events say whether it is held. Arrow and function keys
        // carry the same flag without it.
        if (code == FN_KEY) {
            set_fn(keys, (flags & kCGEventFlagMaskSecondaryFn) != 0, at_ns);
            return;
        }
    } else if (type == kCGEventKeyDown) {
        // macOS can send this extra key code for the Fn key itself.
        pressed = code != GLOBE_KEY;
    }
    if (pressed && keys->fn_held && !keys->other_reported) {
        keys->other_reported = true;
        report(keys, RK_KEYS_OTHER, at_ns);
    }
}

void rk_keys_resume(RkKeys *keys, bool fn_held, uint64_t at_ns) {
    // A press that began in the gap is left alone: its start was missed.
    if (!fn_held) set_fn(keys, false, at_ns);
}

static CGEventRef on_event(CGEventTapProxy proxy, CGEventType type, CGEventRef event, void *context) {
    (void)proxy;
    RkKeys *keys = context;
    if (type == kCGEventTapDisabledByTimeout || type == kCGEventTapDisabledByUserInput) {
        bool allowed = AXIsProcessTrusted();
        if (allowed) CGEventTapEnable(keys->tap, true);
        // Without permission no release can arrive, so end any hold now.
        CGEventFlags flags = CGEventSourceFlagsState(kCGEventSourceStateCombinedSessionState);
        rk_keys_resume(keys, allowed && (flags & kCGEventFlagMaskSecondaryFn) != 0, now_ns());
        return event;
    }
    rk_keys_feed(keys, type, CGEventGetIntegerValueField(event, kCGKeyboardEventKeycode), CGEventGetFlags(event),
                 now_ns());
    return event;
}

static void *watch(void *context) {
    RkKeys *keys = context;
    pthread_setname_np("rakta.keys");
    keys->loop = (CFRunLoopRef)CFRetain(CFRunLoopGetCurrent());
    CFRunLoopSourceRef source = CFMachPortCreateRunLoopSource(NULL, keys->tap, 0);
    CFRunLoopAddSource(keys->loop, source, kCFRunLoopCommonModes);
    CFRelease(source);
    dispatch_semaphore_signal(keys->ready);
    // Returns once rk_keys_close invalidates the tap.
    CFRunLoopRun();
    return NULL;
}

bool rk_keys_allowed(bool ask) {
    const void *names[] = {kAXTrustedCheckOptionPrompt};
    const void *values[] = {ask ? kCFBooleanTrue : kCFBooleanFalse};
    CFDictionaryRef options = CFDictionaryCreate(NULL, names, values, 1, &kCFTypeDictionaryKeyCallBacks,
                                                 &kCFTypeDictionaryValueCallBacks);
    bool allowed = AXIsProcessTrustedWithOptions(options);
    CFRelease(options);
    return allowed;
}

RkKeys *rk_keys_open(void) {
    RkKeys *keys = calloc(1, sizeof *keys);
    if (!keys) return NULL;
    pthread_mutex_init(&keys->lock, NULL);
    pthread_cond_init(&keys->arrived, NULL);
    return keys;
}

int32_t rk_keys_start(RkKeys *keys) {
    // Without the permission macOS may still make a tap, but one that never
    // sees other keys.
    if (!AXIsProcessTrusted()) return -1;
    CGEventMask mask = CGEventMaskBit(kCGEventFlagsChanged) | CGEventMaskBit(kCGEventKeyDown);
    keys->tap = CGEventTapCreate(kCGSessionEventTap, kCGHeadInsertEventTap, kCGEventTapOptionListenOnly, mask,
                                 on_event, keys);
    if (!keys->tap) return -2;
    keys->ready = dispatch_semaphore_create(0);
    if (pthread_create(&keys->thread, NULL, watch, keys) != 0) {
        CFMachPortInvalidate(keys->tap);
        CFRelease(keys->tap);
        keys->tap = NULL;
        dispatch_release(keys->ready);
        return -2;
    }
    dispatch_semaphore_wait(keys->ready, DISPATCH_TIME_FOREVER);
    dispatch_release(keys->ready);
    return 0;
}

int32_t rk_keys_next(RkKeys *keys, uint32_t timeout_ms, uint64_t *at_ns) {
    int32_t kind = RK_KEYS_NONE;
    uint64_t deadline = now_ns() + (uint64_t)timeout_ms * 1000000;
    pthread_mutex_lock(&keys->lock);
    while (keys->count == 0) {
        uint64_t now = now_ns();
        if (now >= deadline) break;
        uint64_t left = deadline - now;
        struct timespec wait = {(time_t)(left / 1000000000), (long)(left % 1000000000)};
        pthread_cond_timedwait_relative_np(&keys->arrived, &keys->lock, &wait);
    }
    if (keys->count > 0) {
        Event event = keys->queue[keys->first];
        keys->first = (keys->first + 1) % QUEUE_SIZE;
        keys->count--;
        kind = event.kind;
        *at_ns = event.at_ns;
    }
    pthread_mutex_unlock(&keys->lock);
    return kind;
}

void rk_keys_close(RkKeys *keys) {
    if (keys->tap) {
        CFMachPortInvalidate(keys->tap);
        CFRunLoopStop(keys->loop);
        pthread_join(keys->thread, NULL);
        CFRelease(keys->loop);
        CFRelease(keys->tap);
    }
    pthread_cond_destroy(&keys->arrived);
    pthread_mutex_destroy(&keys->lock);
    free(keys);
}

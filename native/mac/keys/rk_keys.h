// Watches the Fn key from any app, using a listen-only event tap. It reports
// that Fn went down or up, or that some other key was pressed while Fn was
// held. It never reports or stores which key that was.
#pragma once
#include <stdbool.h>
#include <stdint.h>

typedef struct RkKeys RkKeys;

enum { RK_KEYS_NONE = 0, RK_KEYS_DOWN = 1, RK_KEYS_UP = 2, RK_KEYS_OTHER = 3 };

// Whether this process has the Accessibility permission. With ask, macOS shows
// its own prompt if not. The answer does not wait for the prompt.
bool rk_keys_allowed(bool ask);

// Returns NULL if out of memory. Nothing is watched until rk_keys_start.
RkKeys *rk_keys_open(void);

// Starts watching on a thread of its own. Call it at most once per handle.
// Returns 0, -1 without the Accessibility permission, or -2 if macOS refused.
int32_t rk_keys_start(RkKeys *keys);

// Waits up to timeout_ms for the next event and returns its RK_KEYS_ kind.
// at_ns is when it happened, in nanoseconds of uptime.
int32_t rk_keys_next(RkKeys *keys, uint32_t timeout_ms, uint64_t *at_ns);

// Stops watching and frees the handle.
void rk_keys_close(RkKeys *keys);

// The two steps behind the tap, separate so tests can run them without one.
// feed takes one keyboard event: its CGEventType, key code and CGEventFlags.
// resume runs after a gap in the events, with whether Fn is held now.
void rk_keys_feed(RkKeys *keys, uint32_t type, int64_t code, uint64_t flags, uint64_t at_ns);
void rk_keys_resume(RkKeys *keys, bool fn_held, uint64_t at_ns);

// Puts text into the app in front. Text is UTF-8. Nothing here logs.
// Both ways in block for up to about a second, and both check for a password
// field themselves, so neither can be used without the check.
#pragma once
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

// Matches `Step` in insert.blood.
typedef enum : int32_t {
    RK_INSERT_DONE = 0,        // Read back from the field and found there.
    RK_INSERT_NOTHING = 1,     // Nothing went in. Safe to try another way.
    RK_INSERT_UNCLEAR = 2,     // Sent, but could not be read back. Trying again could insert it twice.
    RK_INSERT_REFUSED = 3,     // Secure input, a password field, or a field that would not say.
    RK_INSERT_NOT_ALLOWED = 4, // No Accessibility permission.
} RkInsertStep;

// Whether this process has Accessibility permission. With ask, macOS shows its
// own prompt if it does not.
bool rk_insert_allowed(bool ask);

// Replaces the selection through Accessibility, then reads it back.
RkInsertStep rk_insert_write(const uint8_t *text, size_t len);

// Puts the text on the clipboard, presses Command-V and restores the clipboard.
// clipboard_kept is false if anything on the clipboard could not be put back.
RkInsertStep rk_insert_paste(const uint8_t *text, size_t len, bool *clipboard_kept);

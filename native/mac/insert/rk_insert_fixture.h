// For the tests only. macOS lets a process ask about its own fields without
// Accessibility permission, so these use real AppKit fields in a clear window
// off the edge of the screen, and private clipboards. The user's clipboard and
// the app in front are not touched. Call these from the main thread.
#pragma once
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#include "rk_insert.h"

// Matches `Field` in insert_tests.blood.
typedef enum : int32_t {
    RK_FIXTURE_PLAIN = 0,
    RK_FIXTURE_IGNORES = 1, // Says yes and inserts nothing.
    RK_FIXTURE_CHANGES = 2, // Inserts something else.
    RK_FIXTURE_LOCKED = 3,  // Cannot be edited.
} RkFixtureField;

// Puts text over a selection in a field that holds `before`. `right` is true
// if the field then holds exactly `after`.
RkInsertStep rk_insert_fixture_write(RkFixtureField kind, const uint8_t *before, size_t before_len, size_t from, size_t selected,
                                     const uint8_t *text, size_t len, const uint8_t *after, size_t after_len, bool *right);

// Whether an ordinary text field, or a password field, is refused.
bool rk_insert_fixture_is_secure(bool password);

// Whether a clipboard with this many items, each in two formats, is the same
// after being lent and restored.
bool rk_insert_fixture_clipboard_returns(size_t items);

// Whether something copied while the clipboard is lent is left alone.
bool rk_insert_fixture_newer_copy_stays(void);

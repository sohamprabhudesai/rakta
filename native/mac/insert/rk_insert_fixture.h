#pragma once
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#include "rk_insert.h"

typedef enum : int32_t {
    RK_FIXTURE_PLAIN = 0,
    RK_FIXTURE_IGNORES = 1,
    RK_FIXTURE_CHANGES = 2,
    RK_FIXTURE_LOCKED = 3,
} RkFixtureField;

RkInsertStep rk_insert_fixture_write(RkFixtureField kind, const uint8_t *before, size_t before_len, size_t from, size_t selected,
                                     const uint8_t *text, size_t len, const uint8_t *after, size_t after_len, bool *right);

bool rk_insert_fixture_is_secure(bool password);

bool rk_insert_fixture_clipboard_returns(size_t items);

bool rk_insert_fixture_newer_copy_stays(void);

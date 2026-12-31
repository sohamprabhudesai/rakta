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

typedef struct RkFixture RkFixture;

RkFixture *rk_insert_fixture_open(RkFixtureField kind, const uint8_t *before, size_t len, size_t from, size_t selected);

RkFixture *rk_insert_fixture_open_line(bool password);

AXUIElementRef rk_insert_fixture_field(bool line);

bool rk_insert_fixture_holds(RkFixture *fixture, const uint8_t *text, size_t len);

void rk_insert_fixture_close(RkFixture *fixture);

bool rk_insert_fixture_clipboard_returns(size_t items);

bool rk_insert_fixture_newer_copy_stays(void);

bool rk_insert_fixture_asks_itself(void);

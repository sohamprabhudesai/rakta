#pragma once
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

typedef enum : int32_t {
    RK_INSERT_DONE = 0,
    RK_INSERT_NOTHING = 1,
    RK_INSERT_UNCLEAR = 2,
    RK_INSERT_REFUSED = 3,
    RK_INSERT_NOT_ALLOWED = 4,
} RkInsertStep;

bool rk_insert_allowed(bool ask);

RkInsertStep rk_insert_write(const uint8_t *text, size_t len);

RkInsertStep rk_insert_paste(const uint8_t *text, size_t len, bool *clipboard_kept);

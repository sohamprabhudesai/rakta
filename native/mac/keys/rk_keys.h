#pragma once
#include <stdbool.h>
#include <stdint.h>

typedef struct RkKeys RkKeys;

enum { RK_KEYS_NONE = 0, RK_KEYS_DOWN = 1, RK_KEYS_UP = 2, RK_KEYS_OTHER = 3, RK_KEYS_ESCAPE = 4 };

bool rk_keys_allowed(bool ask);

RkKeys *rk_keys_open(void);

int32_t rk_keys_start(RkKeys *keys);

int32_t rk_keys_next(RkKeys *keys, uint32_t timeout_ms, uint64_t *at_ns);

void rk_keys_watch_right_option(RkKeys *keys, bool on);

void rk_keys_close(RkKeys *keys);

void rk_keys_feed(RkKeys *keys, uint32_t type, int64_t code, uint64_t flags, uint64_t at_ns);
void rk_keys_resume(RkKeys *keys, bool held, uint64_t at_ns);

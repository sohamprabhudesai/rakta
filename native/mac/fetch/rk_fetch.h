#pragma once
#include <stddef.h>
#include <stdint.h>

enum {
    RK_FETCH_GOING = 0,
    RK_FETCH_DONE = 1,
    RK_FETCH_LOST = 2,
    RK_FETCH_REFUSED = 3,
    RK_FETCH_FULL = 4,
    RK_FETCH_UNWRITABLE = 5,
};

void *rk_fetch_start(const char *address, const char *path, uint64_t total);
int32_t rk_fetch_state(void *fetch, uint64_t *have, uint32_t *status);
void rk_fetch_stop(void *fetch);
uint64_t rk_fetch_room(const char *folder);

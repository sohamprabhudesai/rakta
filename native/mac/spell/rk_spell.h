#pragma once

#include <stddef.h>
#include <stdint.h>

int32_t rk_spell_check(const uint8_t *word, size_t length, uint32_t wait_ms);
void rk_spell_warm(void);

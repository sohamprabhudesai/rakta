#pragma once
#include <stddef.h>
#include <stdint.h>

typedef struct RkMic RkMic;

int32_t rk_mic_permission(void);

void rk_mic_ask(void);

void rk_mic_prepare(void);

RkMic *rk_mic_start(uint8_t *err, size_t err_len);

size_t rk_mic_read(RkMic *mic, float *out, size_t capacity);

int32_t rk_mic_running(RkMic *mic);

uint64_t rk_mic_lost(RkMic *mic);

void rk_mic_stop(RkMic *mic);

void rk_mic_free(RkMic *mic);

#pragma once
#include <stddef.h>
#include <stdint.h>

typedef struct RkAsr RkAsr;

RkAsr *rk_asr_load(const char *model, const char *vad, uint8_t *err, size_t err_len);

int32_t rk_asr_start(RkAsr *asr, const char *lang, const char *vocabulary, uint8_t *err, size_t err_len);

const char *rk_asr_push(RkAsr *asr, const float *samples, size_t count);

const char *rk_asr_finish(RkAsr *asr);

void rk_asr_unload(RkAsr *asr);

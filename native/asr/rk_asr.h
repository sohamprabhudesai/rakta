// A small wrapper around TinyASR for Blood. One handle holds the models and
// at most one live session. Use a handle from one thread at a time.
#pragma once
#include <stddef.h>
#include <stdint.h>

typedef struct RkAsr RkAsr;

// Returns NULL on failure, with the reason in err.
RkAsr *rk_asr_load(const char *model, const char *vad, uint8_t *err, size_t err_len);

// Starts a session in one language, replacing any session already open.
// vocabulary is raw text whose words should be favoured; it may be empty.
// Returns 0, or -1 with the reason in err.
int32_t rk_asr_start(RkAsr *asr, const char *lang, const char *vocabulary, uint8_t *err, size_t err_len);

// Takes 16 kHz mono samples from -1 to 1. Returns TinyASR's JSON events, valid
// until the next call on this handle, or NULL if no session is open.
const char *rk_asr_push(RkAsr *asr, const float *samples, size_t count);

// Ends the audio and returns the last events. The session stays open, so the
// events stay valid, until the next start or unload.
const char *rk_asr_finish(RkAsr *asr);

// Closes the session and frees the models.
void rk_asr_unload(RkAsr *asr);

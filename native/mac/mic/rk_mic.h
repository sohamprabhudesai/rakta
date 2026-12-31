// The Mac microphone as 16 kHz mono samples. Use a handle from one thread at a time.
#pragma once
#include <stddef.h>
#include <stdint.h>

typedef struct RkMic RkMic;

// 0: not asked yet, 1: allowed, 2: refused.
int32_t rk_mic_permission(void);

// Shows the system's permission prompt if it has not been answered, and returns
// at once. Watch rk_mic_permission for the answer.
void rk_mic_ask(void);

// Starts the default microphone. Returns NULL on failure, with the reason in err.
RkMic *rk_mic_start(uint8_t *err, size_t err_len);

// Fills out with the next samples and returns how many, or 0 if there are none
// yet. Read at least twice a second, or audio is lost.
size_t rk_mic_read(RkMic *mic, float *out, size_t capacity);

// False once the system has stopped the microphone, such as when it is unplugged.
int32_t rk_mic_running(RkMic *mic);

// Samples dropped because reading fell behind.
uint64_t rk_mic_lost(RkMic *mic);

// Stops the microphone. Keep reading until 0 to get the last samples.
void rk_mic_stop(RkMic *mic);

// Stops the microphone if needed and frees everything.
void rk_mic_free(RkMic *mic);
